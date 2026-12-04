-- OFFIMO 004 : règles du plan (activation, 3 générations, retraits, tournois, duels, amis, chat, admin)
-- À exécuter UNE fois dans Supabase > SQL Editor (après 001, 002, 003).

alter table public.profiles
  add column if not exists activated boolean not null default false,
  add column if not exists has_played boolean not null default false,
  add column if not exists is_admin boolean not null default false,
  add column if not exists last_seen timestamptz;
alter table public.withdrawals add column if not exists source text not null default 'jeu';

insert into public.app_settings(key, value) values
  ('fc_per_usd', 2800), ('house_rate', 0.12), ('min_aff_withdrawal', 15),
  ('activation_fee', 15), ('activation_bonus', 3),
  ('gen1_amount', 7), ('gen2_amount', 2), ('gen3_amount', 1)
on conflict (key) do update set value = excluded.value;

create or replace function public._setting(k text) returns numeric
language sql security definer set search_path = public stable as $$
  select value from public.app_settings where key = k;
$$;
revoke all on function public._setting(text) from public, anon, authenticated;
grant execute on function public._setting(text) to service_role;

-- Mise : prélève d'abord les gains, puis le dépôt (jamais le bonus d'affiliation).
create or replace function public._spend(p_uid uuid, p_amt numeric, p_label text) returns void
language plpgsql security definer set search_path = public as $$
declare w public.wallets; from_win numeric;
begin
  select * into w from public.wallets where user_id = p_uid for update;
  if w.user_id is null or w.winnings_balance + w.deposit_balance < p_amt then
    raise exception 'Solde insuffisant (% $ disponibles pour jouer).', coalesce(w.winnings_balance + w.deposit_balance, 0);
  end if;
  from_win := least(w.winnings_balance, p_amt);
  update public.wallets set winnings_balance = winnings_balance - from_win,
    deposit_balance = deposit_balance - (p_amt - from_win) where user_id = p_uid;
  insert into public.transactions(user_id, kind, label, amount) values (p_uid, 'Mise', p_label, -p_amt);
end $$;
revoke all on function public._spend(uuid, numeric, text) from public, anon, authenticated;
grant execute on function public._spend(uuid, numeric, text) to service_role;

-- ───────── Dépôt : crédite seulement (les commissions viennent de l'activation) ─────────
create or replace function public.credit_deposit(p_id uuid, p_tnx text, p_amount numeric)
returns boolean language plpgsql security definer set search_path = public as $$
declare v_user uuid;
begin
  update public.payments set status = 'success', tnx = p_tnx, paid_at = now()
    where id = p_id and status = 'pending' and amount = p_amount returning user_id into v_user;
  if v_user is null then return false; end if;
  update public.wallets set deposit_balance = deposit_balance + p_amount where user_id = v_user;
  insert into public.transactions (user_id, kind, label, amount) values (v_user, 'Dépôt', 'Dépôt Afrisend', p_amount);
  insert into public.notifications (user_id, body) values (v_user, 'Dépôt de ' || p_amount || ' $ confirmé.');
  return true;
end $$;
revoke all on function public.credit_deposit(uuid, text, numeric) from public, anon, authenticated;
grant execute on function public.credit_deposit(uuid, text, numeric) to service_role;

-- ───────── Activation du profil : 15 $, bonus 3 $, 7 / 2 / 1 $ pour les 3 parrains ─────────
create or replace function public.activate_profile() returns void
language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); fee numeric; bon numeric; r uuid; g int; amt numeric; prof public.profiles;
begin
  if uid is null then raise exception 'Non authentifié'; end if;
  select * into prof from public.profiles where id = uid for update;
  if prof.activated then raise exception 'Votre profil est déjà activé.'; end if;
  fee := public._setting('activation_fee'); bon := public._setting('activation_bonus');
  update public.wallets set deposit_balance = deposit_balance - fee, bonus_balance = bonus_balance + bon
    where user_id = uid and deposit_balance >= fee;
  if not found then raise exception 'Déposez d''abord % $ pour activer votre profil.', fee; end if;
  update public.profiles set activated = true where id = uid;
  insert into public.transactions(user_id, kind, label, amount) values
    (uid, 'Mise', 'Activation du profil', -fee), (uid, 'Bonus', 'Bonus d''activation', bon);
  r := prof.referred_by;
  for g in 1..3 loop
    exit when r is null;
    amt := public._setting('gen' || g || '_amount');
    if (select activated from public.profiles where id = r) then
      update public.wallets set bonus_balance = bonus_balance + amt where user_id = r;
      insert into public.transactions(user_id, kind, label, amount) values (r, 'Bonus', 'Commission génération ' || g, amt);
      insert into public.notifications(user_id, body) values (r, '+' || amt || ' $ : ' || prof.username || ' a activé son profil (génération ' || g || ').');
    end if;
    select referred_by into r from public.profiles where id = r;
  end loop;
end $$;
revoke all on function public.activate_profile() from public, anon;
grant execute on function public.activate_profile() to authenticated;

-- ───────── Réseau : 3 générations ─────────
drop function if exists public.my_network();
create or replace function public.my_network() returns table (gen int, username text, joined timestamptz)
language sql security definer set search_path = public stable as $$
  select 1, p.username, p.created_at from public.profiles p where p.referred_by = auth.uid()
  union all
  select 2, p2.username, p2.created_at from public.profiles p1
    join public.profiles p2 on p2.referred_by = p1.id where p1.referred_by = auth.uid()
  union all
  select 3, p3.username, p3.created_at from public.profiles p1
    join public.profiles p2 on p2.referred_by = p1.id
    join public.profiles p3 on p3.referred_by = p2.id where p1.referred_by = auth.uid()
  order by 1, 3 desc;
$$;
revoke all on function public.my_network() from public, anon;
grant execute on function public.my_network() to authenticated;

-- ───────── Retraits : affiliation (min 15 $) ou jeu (après participation) ─────────
drop function if exists public.request_withdrawal(numeric, text, text);
create or replace function public.request_withdrawal(p_amount numeric, p_method text, p_account text, p_source text default 'jeu')
returns void language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); w public.wallets; pr public.profiles; mn numeric; from_win numeric;
begin
  if uid is null then raise exception 'Non authentifié'; end if;
  if p_amount is null or p_amount <= 0 then raise exception 'Montant invalide.'; end if;
  if length(trim(coalesce(p_account, ''))) < 8 then raise exception 'Numéro de réception invalide.'; end if;
  select * into pr from public.profiles where id = uid;
  select * into w from public.wallets where user_id = uid for update;
  if p_source = 'affiliation' then
    mn := public._setting('min_aff_withdrawal');
    if p_amount < mn then raise exception 'Le retrait minimum d''affiliation est de % $.', mn; end if;
    if w.bonus_balance < p_amount then raise exception 'Solde d''affiliation insuffisant (% $).', w.bonus_balance; end if;
    update public.wallets set bonus_balance = bonus_balance - p_amount where user_id = uid;
  else
    mn := public._setting('min_withdrawal');
    if p_amount < mn then raise exception 'Le retrait minimum est de % $.', mn; end if;
    if not pr.has_played then raise exception 'Participez d''abord à un duel ou à un tournoi pour pouvoir retirer votre argent de jeu.'; end if;
    if w.winnings_balance + w.deposit_balance < p_amount then
      raise exception 'Solde de jeu insuffisant (% $).', w.winnings_balance + w.deposit_balance; end if;
    from_win := least(w.winnings_balance, p_amount);
    update public.wallets set winnings_balance = winnings_balance - from_win,
      deposit_balance = deposit_balance - (p_amount - from_win) where user_id = uid;
  end if;
  insert into public.withdrawals(user_id, amount, method, account, source) values (uid, p_amount, p_method, trim(p_account), p_source);
  insert into public.transactions(user_id, kind, label, amount) values (uid, 'Retrait', 'Retrait ' || p_method, -p_amount);
  insert into public.notifications(user_id, body) values (uid, 'Demande de retrait de ' || p_amount || ' $ en cours de vérification.');
end $$;
revoke all on function public.request_withdrawal(numeric, text, text, text) from public, anon;
grant execute on function public.request_withdrawal(numeric, text, text, text) to authenticated;

-- ───────── Administration des retraits ─────────
create or replace function public.admin_withdrawals() returns table (id uuid, username text, amount numeric, method text, account text, source text, status text, created_at timestamptz)
language plpgsql security definer set search_path = public stable as $$
begin
  if not coalesce((select is_admin from public.profiles where id = auth.uid()), false) then raise exception 'Accès refusé.'; end if;
  return query select w.id, p.username, w.amount, w.method, w.account, w.source, w.status, w.created_at
    from public.withdrawals w join public.profiles p on p.id = w.user_id order by (w.status = 'pending') desc, w.created_at desc limit 100;
end $$;
revoke all on function public.admin_withdrawals() from public, anon;
grant execute on function public.admin_withdrawals() to authenticated;

create or replace function public.admin_set_withdrawal(p_id uuid, p_status text) returns void
language plpgsql security definer set search_path = public as $$
declare w public.withdrawals;
begin
  if not coalesce((select is_admin from public.profiles where id = auth.uid()), false) then raise exception 'Accès refusé.'; end if;
  if p_status not in ('success', 'rejected') then raise exception 'Statut invalide.'; end if;
  select * into w from public.withdrawals where id = p_id for update;
  if w.id is null or w.status not in ('pending', 'processing') then raise exception 'Demande déjà traitée.'; end if;
  update public.withdrawals set status = p_status where id = p_id;
  if p_status = 'rejected' then
    if w.source = 'affiliation' then update public.wallets set bonus_balance = bonus_balance + w.amount where user_id = w.user_id;
    else update public.wallets set winnings_balance = winnings_balance + w.amount where user_id = w.user_id; end if;
    insert into public.transactions(user_id, kind, label, amount) values (w.user_id, 'Gain', 'Retrait refusé : remboursement', w.amount);
  end if;
  insert into public.notifications(user_id, body) values (w.user_id,
    case when p_status = 'success' then 'Votre retrait de ' || w.amount || ' $ a été envoyé.' else 'Votre retrait de ' || w.amount || ' $ a été refusé et remboursé.' end);
end $$;
revoke all on function public.admin_set_withdrawal(uuid, text) from public, anon;
grant execute on function public.admin_set_withdrawal(uuid, text) to authenticated;

-- ───────── Statut du compte + présence ─────────
create or replace function public.my_status() returns jsonb
language sql security definer set search_path = public stable as $$
  select jsonb_build_object('activated', p.activated, 'has_played', p.has_played, 'is_admin', p.is_admin,
    'fc_per_usd', public._setting('fc_per_usd'), 'activation_fee', public._setting('activation_fee'))
  from public.profiles p where p.id = auth.uid();
$$;
revoke all on function public.my_status() from public, anon;
grant execute on function public.my_status() to authenticated;

create or replace function public.touch() returns void
language sql security definer set search_path = public as $$
  update public.profiles set last_seen = now() where id = auth.uid();
$$;
revoke all on function public.touch() from public, anon;
grant execute on function public.touch() to authenticated;

-- ───────── Amis ─────────
create table if not exists public.friendships (
  a uuid not null references public.profiles(id) on delete cascade,   -- demandeur
  b uuid not null references public.profiles(id) on delete cascade,
  status text not null default 'pending' check (status in ('pending', 'accepted')),
  created_at timestamptz not null default now(),
  primary key (a, b)
);
alter table public.friendships enable row level security;
revoke all on public.friendships from anon, authenticated;

create or replace function public.add_friend(p_username text) returns void
language plpgsql security definer set search_path = public as $$
declare o uuid;
begin
  select id into o from public.profiles where lower(username) = lower(trim(p_username));
  if o is null then raise exception 'Aucun joueur nommé « % ».', trim(p_username); end if;
  if o = auth.uid() then raise exception 'Vous ne pouvez pas vous ajouter vous-même.'; end if;
  if exists (select 1 from public.friendships where (a = auth.uid() and b = o) or (a = o and b = auth.uid())) then
    raise exception 'Demande déjà envoyée ou déjà amis.'; end if;
  insert into public.friendships(a, b) values (auth.uid(), o);
  insert into public.notifications(user_id, body) values (o, (select username from public.profiles where id = auth.uid()) || ' souhaite devenir votre ami.');
end $$;

create or replace function public.respond_friend(p_username text, p_accept boolean) returns void
language plpgsql security definer set search_path = public as $$
declare o uuid;
begin
  select id into o from public.profiles where lower(username) = lower(trim(p_username));
  if p_accept then update public.friendships set status = 'accepted' where a = o and b = auth.uid();
  else delete from public.friendships where a = o and b = auth.uid(); end if;
end $$;

create or replace function public.list_friends() returns table (username text, relation text, online boolean)
language sql security definer set search_path = public stable as $$
  select p.username,
    case when f.status = 'accepted' then 'friend' when f.b = auth.uid() then 'incoming' else 'outgoing' end,
    coalesce(p.last_seen > now() - interval '2 minutes', false)
  from public.friendships f
  join public.profiles p on p.id = case when f.a = auth.uid() then f.b else f.a end
  where auth.uid() in (f.a, f.b) order by 3 desc, 1;
$$;
revoke all on function public.add_friend(text), public.respond_friend(text, boolean), public.list_friends() from public, anon;
grant execute on function public.add_friend(text), public.respond_friend(text, boolean), public.list_friends() to authenticated;

-- ───────── Tournois ─────────
create table if not exists public.tournaments (
  id uuid primary key default gen_random_uuid(),
  kind text not null check (kind in ('dames', 'ludo')),
  series text not null,
  seq int not null default 1,
  slots int not null,
  fee_fc int not null default 0,
  payouts_fc int[] not null default '{}',
  free boolean not null default false,
  round_hours int not null default 6,
  status text not null default 'open' check (status in ('open', 'running', 'done')),
  starts_at timestamptz,
  created_at timestamptz not null default now()
);
create table if not exists public.tournament_entries (
  tournament_id uuid not null references public.tournaments(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  out_round int,
  joined_at timestamptz not null default now(),
  primary key (tournament_id, user_id)
);
create table if not exists public.games (
  id uuid primary key default gen_random_uuid(),
  kind text not null check (kind in ('dames', 'ludo')),
  mode text not null check (mode in ('duel', 'tournament')),
  tournament_id uuid references public.tournaments(id) on delete cascade,
  round int, slot int,
  players uuid[] not null default '{}',
  joined uuid[] not null default '{}',
  status text not null default 'waiting' check (status in ('pending', 'invited', 'waiting', 'playing', 'finished', 'cancelled')),
  stake numeric(14,2) not null default 0,
  state jsonb,
  turn_deadline timestamptz,
  scheduled_at timestamptz not null default now(),
  ranking uuid[],
  created_by uuid,
  created_at timestamptz not null default now(),
  unique (tournament_id, round, slot)
);
create index if not exists games_players on public.games using gin (players);
create table if not exists public.game_messages (
  id bigint generated always as identity primary key,
  game_id uuid not null references public.games(id) on delete cascade,
  sender uuid not null,
  username text not null,
  body text not null,
  created_at timestamptz not null default now()
);

alter table public.tournaments enable row level security;
alter table public.tournament_entries enable row level security;
alter table public.games enable row level security;
alter table public.game_messages enable row level security;
drop policy if exists t_read on public.tournaments;
create policy t_read on public.tournaments for select to authenticated using (true);
drop policy if exists g_read on public.games;
create policy g_read on public.games for select to authenticated using (auth.uid() = any(players));
drop policy if exists gm_read on public.game_messages;
create policy gm_read on public.game_messages for select to authenticated
  using (exists (select 1 from public.games g where g.id = game_id and auth.uid() = any(g.players)));
revoke all on public.tournaments, public.tournament_entries, public.games, public.game_messages from anon, authenticated;
grant select on public.tournaments, public.games, public.game_messages to authenticated;
grant all on public.tournaments, public.tournament_entries, public.games, public.game_messages, public.friendships to service_role;
grant usage, select on all sequences in schema public to service_role;

do $$ begin
  alter publication supabase_realtime add table public.games;
exception when others then null; end $$;
do $$ begin
  alter publication supabase_realtime add table public.game_messages;
exception when others then null; end $$;

-- Tournois du plan (montants en FC ; conversion en $ via app_settings.fc_per_usd).
-- ATTENTION : Dames T1 (4×2 500 = 10 000 FC encaissés pour 14 000 versés) et Dames T4
-- (32×2 000 = 64 000 encaissés pour 73 000 versés) perdent de l'argent tels que décrits dans le plan.
insert into public.tournaments (kind, series, slots, fee_fc, payouts_fc, round_hours)
select * from (values
  ('dames', 'Dames – Tournoi 1', 4, 2500, '{10000}'::int[], 6),
  ('dames', 'Dames – Tournoi 2', 8, 3500, '{19000}'::int[], 6),
  ('dames', 'Dames – Tournoi 3', 16, 2500, '{30000}'::int[], 6),
  ('dames', 'Dames – Tournoi 4', 32, 2000, '{50000,8000}'::int[], 6),
  ('dames', 'Dames – Tournoi 5', 64, 1500, '{60000,10000,6000}'::int[], 6),
  ('dames', 'Dames – Tournoi 6', 128, 1000, '{80000,20000,8000,5000}'::int[], 6),
  ('ludo', 'Ludo – Tournoi 1', 4, 4000, '{12000}'::int[], 6),
  ('ludo', 'Ludo – Tournoi 2', 16, 3000, '{30000,8000}'::int[], 6),
  ('ludo', 'Ludo – Tournoi 3', 64, 2000, '{70000,20000,10000,5000}'::int[], 6)
) v(kind, series, slots, fee_fc, payouts_fc, round_hours)
where not exists (select 1 from public.tournaments);
insert into public.tournaments (kind, series, slots, fee_fc, payouts_fc, free, round_hours)
select 'dames', 'Dames – Gratuit OFFIMO', 8, 0, '{2800}', true, 3
where not exists (select 1 from public.tournaments where free and kind = 'dames');
insert into public.tournaments (kind, series, slots, fee_fc, payouts_fc, free, round_hours)
select 'ludo', 'Ludo – Gratuit OFFIMO', 4, 0, '{2800}', true, 3
where not exists (select 1 from public.tournaments where free and kind = 'ludo');

create or replace function public.list_tournaments() returns table (
  id uuid, kind text, name text, slots int, fee_fc int, fee_usd numeric, payouts_fc int[], free boolean,
  status text, starts_at timestamptz, round_hours int, entered int, joined boolean)
language sql security definer set search_path = public stable as $$
  select t.id, t.kind, t.series || ' ' || chr(64 + t.seq), t.slots, t.fee_fc,
    round(t.fee_fc / public._setting('fc_per_usd'), 2), t.payouts_fc, t.free, t.status, t.starts_at, t.round_hours,
    (select count(*)::int from public.tournament_entries e where e.tournament_id = t.id),
    exists (select 1 from public.tournament_entries e where e.tournament_id = t.id and e.user_id = auth.uid())
  from public.tournaments t where t.status <> 'done' or t.created_at > now() - interval '3 days'
  order by t.free, t.kind, t.slots, t.seq;
$$;
revoke all on function public.list_tournaments() from public, anon;
grant execute on function public.list_tournaments() to authenticated;

create or replace function public.tournament_bracket(p_id uuid) returns table (
  game_id uuid, round int, slot int, status text, scheduled_at timestamptz, players text[], winner text, mine boolean)
language sql security definer set search_path = public stable as $$
  select g.id, g.round, g.slot, g.status, g.scheduled_at,
    (select coalesce(array_agg(p.username order by array_position(g.players, p.id)), '{}') from public.profiles p where p.id = any(g.players)),
    (select p.username from public.profiles p where p.id = g.ranking[1]),
    auth.uid() = any(g.players)
  from public.games g where g.tournament_id = p_id order by g.round, g.slot;
$$;
revoke all on function public.tournament_bracket(uuid) from public, anon;
grant execute on function public.tournament_bracket(uuid) to authenticated;

create or replace function public._start_tournament(p_id uuid) returns void
language plpgsql security definer set search_path = public as $$
declare t public.tournaments; k int; s int;
begin
  select * into t from public.tournaments where id = p_id for update;
  k := case when t.kind = 'dames' then 2 else 4 end;
  update public.tournaments set status = 'running', starts_at = now() + interval '10 minutes' where id = p_id returning * into t;
  for s in 0 .. (t.slots / k) - 1 loop
    insert into public.games (kind, mode, tournament_id, round, slot, players, status, scheduled_at)
    select t.kind, 'tournament', p_id, 1, s,
      (select array_agg(x.user_id) from (
          select user_id, row_number() over (order by random()) - 1 as rn from public.tournament_entries where tournament_id = p_id
        ) x where x.rn / k = s),
      'waiting', t.starts_at;
  end loop;
  insert into public.notifications (user_id, body)
    select user_id, 'Le tournoi ' || t.series || ' ' || chr(64 + t.seq) || ' est complet : premier match à ' ||
      to_char(t.starts_at at time zone 'Africa/Kinshasa', 'DD/MM HH24:MI') || '.'
    from public.tournament_entries where tournament_id = p_id;
  -- Tournoi suivant (B, C, ...) ouvert aussitôt
  insert into public.tournaments (kind, series, seq, slots, fee_fc, payouts_fc, free, round_hours)
    values (t.kind, t.series, t.seq + 1, t.slots, t.fee_fc, t.payouts_fc, t.free, t.round_hours);
end $$;
revoke all on function public._start_tournament(uuid) from public, anon, authenticated;
grant execute on function public._start_tournament(uuid) to service_role;

create or replace function public.join_tournament(p_id uuid) returns void
language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); t public.tournaments; n int; dep numeric;
begin
  if uid is null then raise exception 'Non authentifié'; end if;
  select * into t from public.tournaments where id = p_id for update;
  if t.id is null or t.status <> 'open' then raise exception 'Les inscriptions sont closes.'; end if;
  if exists (select 1 from public.tournament_entries where tournament_id = p_id and user_id = uid) then
    raise exception 'Vous êtes déjà inscrit.'; end if;
  select count(*) into n from public.tournament_entries where tournament_id = p_id;
  if n >= t.slots then raise exception 'Tournoi complet.'; end if;
  if t.free then
    select coalesce(sum(amount), 0) into dep from public.payments where user_id = uid and status = 'success';
    if dep < 2 then raise exception 'Déposez au moins 2 $ pour participer aux tournois gratuits.'; end if;
  else
    perform public._spend(uid, round(t.fee_fc / public._setting('fc_per_usd'), 2), 'Inscription ' || t.series || ' ' || chr(64 + t.seq));
  end if;
  insert into public.tournament_entries(tournament_id, user_id) values (p_id, uid);
  update public.profiles set has_played = true where id = uid;
  if n + 1 = t.slots then perform public._start_tournament(p_id); end if;
end $$;
revoke all on function public.join_tournament(uuid) from public, anon;
grant execute on function public.join_tournament(uuid) to authenticated;

-- ───────── Duels entre amis (avec pari) ─────────
create or replace function public.create_duel(p_kind text, p_opp text, p_stake numeric) returns uuid
language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); o uuid; gid uuid; bal numeric;
begin
  if p_kind not in ('dames', 'ludo') then raise exception 'Jeu inconnu.'; end if;
  if p_stake is null or p_stake < 0 or p_stake > 500 then raise exception 'Mise invalide (0 à 500 $).'; end if;
  select id into o from public.profiles where lower(username) = lower(trim(p_opp));
  if o is null or not exists (select 1 from public.friendships where status = 'accepted'
      and ((a = uid and b = o) or (a = o and b = uid))) then
    raise exception 'Vous ne pouvez défier que vos amis.'; end if;
  select winnings_balance + deposit_balance into bal from public.wallets where user_id = uid;
  if bal < p_stake then raise exception 'Solde insuffisant pour cette mise.'; end if;
  insert into public.games(kind, mode, players, status, stake, created_by)
    values (p_kind, 'duel', array[uid, o], 'invited', p_stake, uid) returning id into gid;
  insert into public.notifications(user_id, body) values (o,
    (select username from public.profiles where id = uid) || ' vous défie aux ' || p_kind || ' (mise ' || p_stake || ' $).');
  return gid;
end $$;

create or replace function public.respond_duel(p_id uuid, p_accept boolean) returns void
language plpgsql security definer set search_path = public as $$
declare g public.games;
begin
  select * into g from public.games where id = p_id for update;
  if g.id is null or g.status <> 'invited' or g.players[2] <> auth.uid() then raise exception 'Défi introuvable.'; end if;
  if not p_accept then update public.games set status = 'cancelled' where id = p_id; return; end if;
  if g.stake > 0 then
    perform public._spend(g.players[1], g.stake, 'Mise duel');
    perform public._spend(g.players[2], g.stake, 'Mise duel');
  end if;
  update public.games set status = 'waiting', scheduled_at = now() where id = p_id;
  insert into public.notifications(user_id, body) values (g.players[1], 'Votre défi a été accepté : entrez dans la partie !');
end $$;
revoke all on function public.create_duel(text, text, numeric), public.respond_duel(uuid, boolean) from public, anon;
grant execute on function public.create_duel(text, text, numeric), public.respond_duel(uuid, boolean) to authenticated;

create or replace function public.send_game_message(p_game uuid, p_body text) returns void
language plpgsql security definer set search_path = public as $$
begin
  if length(trim(coalesce(p_body, ''))) = 0 or length(p_body) > 300 then raise exception 'Message invalide.'; end if;
  if not exists (select 1 from public.games where id = p_game and auth.uid() = any(players)) then
    raise exception 'Accès refusé.'; end if;
  insert into public.game_messages(game_id, sender, username, body)
    values (p_game, auth.uid(), (select username from public.profiles where id = auth.uid()), trim(p_body));
end $$;
revoke all on function public.send_game_message(uuid, text) from public, anon;
grant execute on function public.send_game_message(uuid, text) to authenticated;

-- ───────── Fin de partie (appelée uniquement par la fonction serveur « game ») ─────────
create or replace function public.finish_game(p_game uuid, p_ranking uuid[]) returns void
language plpgsql security definer set search_path = public as $$
declare
  g public.games; t public.tournaments; k int; tr int := 0; n int; rate numeric; prize numeric;
  winner uuid := p_ranking[1]; ns int; pl uuid[]; ranks uuid[]; i int; uid uuid;
begin
  select * into g from public.games where id = p_game for update;
  if g.id is null or g.status in ('finished', 'cancelled') then return; end if;
  update public.games set status = 'finished', ranking = p_ranking, turn_deadline = null where id = p_game;
  update public.profiles set has_played = true where id = any(g.players);
  rate := public._setting('fc_per_usd');

  if g.mode = 'duel' then
    if g.stake > 0 then
      prize := round(g.stake * 2 * (1 - public._setting('house_rate')), 2);
      update public.wallets set winnings_balance = winnings_balance + prize where user_id = winner;
      insert into public.transactions(user_id, kind, label, amount) values (winner, 'Gain', 'Gain duel', prize);
    end if;
    insert into public.notifications(user_id, body) values (winner, 'Victoire ! ' || case when g.stake > 0 then 'Vous gagnez ' || prize || ' $.' else '' end);
    return;
  end if;

  select * into t from public.tournaments where id = g.tournament_id;
  k := case when g.kind = 'dames' then 2 else 4 end;
  n := t.slots;
  while n > 1 loop n := n / k; tr := tr + 1; end loop;
  update public.tournament_entries set out_round = g.round
    where tournament_id = t.id and user_id = any(g.players) and user_id <> winner;

  if g.round < tr then
    ns := g.slot / k;
    insert into public.games(kind, mode, tournament_id, round, slot, status)
      values (g.kind, 'tournament', t.id, g.round + 1, ns, 'pending') on conflict (tournament_id, round, slot) do nothing;
    update public.games set players = array_append(players, winner)
      where tournament_id = t.id and round = g.round + 1 and slot = ns returning players into pl;
    if cardinality(pl) = k then
      update public.games set status = 'waiting', scheduled_at = t.starts_at + g.round * make_interval(hours => t.round_hours)
        where tournament_id = t.id and round = g.round + 1 and slot = ns;
    end if;
    insert into public.notifications(user_id, body) values (winner, 'Bravo ! Vous passez au tour suivant du tournoi ' || t.series || '.');
  else
    ranks := p_ranking;
    if g.kind = 'dames' then
      ranks := p_ranking || coalesce(array(select user_id from public.tournament_entries
        where tournament_id = t.id and out_round = tr - 1 order by joined_at), '{}');
    end if;
    for i in 1 .. cardinality(t.payouts_fc) loop
      uid := ranks[i];
      continue when uid is null;
      prize := round(t.payouts_fc[i] / rate, 2);
      update public.wallets set winnings_balance = winnings_balance + prize where user_id = uid;
      insert into public.transactions(user_id, kind, label, amount) values (uid, 'Gain', 'Gain ' || t.series || ' (rang ' || i || ')', prize);
      insert into public.notifications(user_id, body) values (uid, 'Félicitations ! Rang ' || i || ' : vous gagnez ' || prize || ' $.');
    end loop;
    update public.tournaments set status = 'done' where id = t.id;
  end if;
end $$;
revoke all on function public.finish_game(uuid, uuid[]) from public, anon, authenticated;
grant execute on function public.finish_game(uuid, uuid[]) to service_role;

-- Duel jamais commencé : annulation et remboursement des mises
create or replace function public.cancel_game(p_game uuid) returns void
language plpgsql security definer set search_path = public as $$
declare g public.games; uid uuid;
begin
  select * into g from public.games where id = p_game for update;
  if g.id is null or g.status not in ('waiting', 'invited') or g.mode <> 'duel' then return; end if;
  update public.games set status = 'cancelled' where id = p_game;
  if g.status = 'waiting' and g.stake > 0 then
    foreach uid in array g.players loop
      update public.wallets set winnings_balance = winnings_balance + g.stake where user_id = uid;
      insert into public.transactions(user_id, kind, label, amount) values (uid, 'Gain', 'Duel annulé : mise remboursée', g.stake);
    end loop;
  end if;
end $$;
revoke all on function public.cancel_game(uuid) from public, anon, authenticated;
grant execute on function public.cancel_game(uuid) to service_role;

-- ───────── Aides pour l'application ─────────
create or replace function public.game_players(p_game uuid) returns table (id uuid, username text)
language sql security definer set search_path = public stable as $$
  select p.id, p.username from public.games g join public.profiles p on p.id = any(g.players)
  where g.id = p_game and auth.uid() = any(g.players);
$$;
revoke all on function public.game_players(uuid) from public, anon;
grant execute on function public.game_players(uuid) to authenticated;

create or replace function public.my_games() returns table (
  id uuid, kind text, mode text, status text, stake numeric, scheduled_at timestamptz, opponent text, incoming boolean)
language sql security definer set search_path = public stable as $$
  select g.id, g.kind, g.mode, g.status, g.stake, g.scheduled_at,
    (select string_agg(p.username, ', ') from public.profiles p where p.id = any(g.players) and p.id <> auth.uid()),
    (g.status = 'invited' and g.players[2] = auth.uid())
  from public.games g
  where auth.uid() = any(g.players) and g.status in ('invited', 'waiting', 'playing')
    and g.scheduled_at < now() + interval '1 day'
  order by g.created_at desc limit 30;
$$;
revoke all on function public.my_games() from public, anon;
grant execute on function public.my_games() to authenticated;
