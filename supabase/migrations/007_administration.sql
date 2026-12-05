-- OFFIMO 007 : panneau d'administration (rôles, statistiques, utilisateurs, blocage, ajustements, tournois, réglages, support, journal)
-- À exécuter UNE fois (après 006).

alter table public.profiles
  add column if not exists admin_role text check (admin_role in ('super', 'finance', 'support')),
  add column if not exists blocked boolean not null default false;

create table if not exists public.admin_log (
  id bigint generated always as identity primary key,
  admin_id uuid, admin_name text, action text not null, detail jsonb, created_at timestamptz not null default now()
);
create table if not exists public.support_messages (
  id bigint generated always as identity primary key,
  user_id uuid not null references public.profiles(id) on delete cascade,
  from_admin boolean not null default false,
  body text not null, read_by_admin boolean not null default false,
  created_at timestamptz not null default now()
);
alter table public.admin_log enable row level security;
alter table public.support_messages enable row level security;
revoke all on public.admin_log, public.support_messages from anon, authenticated;
grant all on public.admin_log, public.support_messages to service_role;
grant usage, select on all sequences in schema public to service_role;

-- Rôle effectif : « super » pour les anciens administrateurs (is_admin)
create or replace function public._role() returns text language sql security definer set search_path = public stable as $$
  select coalesce(admin_role, case when is_admin then 'super' end) from public.profiles where id = auth.uid(); $$;
create or replace function public._need(roles text[]) returns void language plpgsql security definer set search_path = public as $$
begin
  if public._role() is null or not (public._role() = any(roles) or public._role() = 'super') then
    raise exception 'Accès refusé.'; end if;
end $$;
create or replace function public._log(p_action text, p_detail jsonb) returns void language sql security definer set search_path = public as $$
  insert into public.admin_log(admin_id, admin_name, action, detail)
  values (auth.uid(), (select username from public.profiles where id = auth.uid()), p_action, p_detail); $$;
revoke all on function public._role(), public._need(text[]), public._log(text, jsonb) from public, anon, authenticated;
grant execute on function public._role(), public._need(text[]), public._log(text, jsonb) to service_role;

create or replace function public.admin_me() returns jsonb language sql security definer set search_path = public stable as $$
  select jsonb_build_object('role', public._role(), 'username', (select username from public.profiles where id = auth.uid())); $$;

-- Un compte bloqué ne peut plus rien débiter (mise, retrait, inscription)
create or replace function public._block_debit() returns trigger language plpgsql security definer set search_path = public as $$
begin
  if coalesce(current_setting('app.admin', true), '') <> '1'
     and (new.deposit_balance < old.deposit_balance or new.winnings_balance < old.winnings_balance or new.bonus_balance < old.bonus_balance)
     and (select blocked from public.profiles where id = new.user_id) then
    raise exception 'Votre compte est suspendu. Contactez le service client.';
  end if;
  return new;
end $$;
drop trigger if exists wallets_block on public.wallets;
create trigger wallets_block before update on public.wallets for each row execute function public._block_debit();

-- ───────── Tableau de bord ─────────
create or replace function public.admin_stats() returns jsonb language plpgsql security definer set search_path = public stable as $$
declare fee numeric := public._setting('activation_fee'); bon numeric := public._setting('activation_bonus'); r jsonb;
begin
  perform public._need(array['finance', 'support']);
  select jsonb_build_object(
    'users', (select count(*) from public.profiles),
    'users_today', (select count(*) from public.profiles where created_at >= date_trunc('day', now())),
    'activated', (select count(*) from public.profiles where activated),
    'blocked', (select count(*) from public.profiles where blocked),
    'deposits_total', coalesce((select sum(amount) from public.payments where status = 'success'), 0),
    'deposits_today', coalesce((select sum(amount) from public.payments where status = 'success' and paid_at >= date_trunc('day', now())), 0),
    'withdrawn_total', coalesce((select sum(amount) from public.withdrawals where status = 'success'), 0),
    'withdrawals_pending', (select count(*) from public.withdrawals where status in ('pending', 'processing')),
    'withdrawals_pending_amount', coalesce((select sum(amount) from public.withdrawals where status in ('pending', 'processing')), 0),
    'owed_deposit', coalesce((select sum(deposit_balance) from public.wallets), 0),
    'owed_winnings', coalesce((select sum(winnings_balance) from public.wallets), 0),
    'owed_bonus', coalesce((select sum(bonus_balance) from public.wallets), 0),
    'activation_income', (select count(*) from public.profiles where activated) * fee
        - (select count(*) from public.profiles where activated) * bon
        - coalesce((select sum(amount) from public.transactions where label like 'Commission génération%'), 0),
    'duel_income', coalesce((select sum(stake * 2 * public._setting('house_rate')) from public.games where mode = 'duel' and status = 'finished' and stake > 0), 0),
    'tournament_in', coalesce((select sum(paid_usd) from public.tournament_entries), 0),
    'tournament_out', coalesce((select sum(amount) from public.transactions where kind = 'Gain' and (label like 'Gain %(rang%' or label like 'Mise remboursée%')), 0),
    'games_playing', (select count(*) from public.games where status = 'playing'),
    'support_unread', (select count(*) from public.support_messages where not from_admin and not read_by_admin)
  ) into r;
  return r;
end $$;

-- ───────── Retraits (mise à jour avec rôles + journal) ─────────
create or replace function public.admin_withdrawals() returns table (id uuid, username text, amount numeric, method text, account text, source text, status text, created_at timestamptz)
language plpgsql security definer set search_path = public stable as $$
begin
  perform public._need(array['finance']);
  return query select w.id, p.username, w.amount, w.method, w.account, w.source, w.status, w.created_at
    from public.withdrawals w join public.profiles p on p.id = w.user_id order by (w.status = 'pending') desc, w.created_at desc limit 200;
end $$;

create or replace function public.admin_set_withdrawal(p_id uuid, p_status text) returns void
language plpgsql security definer set search_path = public as $$
declare w public.withdrawals;
begin
  perform public._need(array['finance']);
  if p_status not in ('success', 'rejected') then raise exception 'Statut invalide.'; end if;
  select * into w from public.withdrawals where id = p_id for update;
  if w.id is null or w.status not in ('pending', 'processing') then raise exception 'Demande déjà traitée.'; end if;
  update public.withdrawals set status = p_status where id = p_id;
  if p_status = 'rejected' then
    perform set_config('app.admin', '1', true);
    if w.source = 'affiliation' then update public.wallets set bonus_balance = bonus_balance + w.amount where user_id = w.user_id;
    else update public.wallets set winnings_balance = winnings_balance + w.amount where user_id = w.user_id; end if;
    insert into public.transactions(user_id, kind, label, amount) values (w.user_id, 'Gain', 'Retrait refusé : remboursement', w.amount);
  end if;
  insert into public.notifications(user_id, body) values (w.user_id,
    case when p_status = 'success' then 'Votre retrait de ' || w.amount || ' $ a été envoyé.' else 'Votre retrait de ' || w.amount || ' $ a été refusé et remboursé.' end);
  perform public._log('retrait_' || p_status, jsonb_build_object('withdrawal', p_id, 'user', w.user_id, 'amount', w.amount));
end $$;

-- ───────── Utilisateurs ─────────
create or replace function public.admin_users(p_q text default '', p_limit int default 50)
returns table (id uuid, username text, email text, phone text, activated boolean, blocked boolean,
  deposit numeric, winnings numeric, bonus numeric, referrer text, invites int, created_at timestamptz)
language plpgsql security definer set search_path = public stable as $$
begin
  perform public._need(array['finance', 'support']);
  return query select p.id, p.username, p.email, p.phone, p.activated, p.blocked,
      w.deposit_balance, w.winnings_balance, w.bonus_balance,
      (select r.username from public.profiles r where r.id = p.referred_by), public._invites(p.id), p.created_at
    from public.profiles p join public.wallets w on w.user_id = p.id
    where coalesce(trim(p_q), '') = '' or p.username ilike '%' || trim(p_q) || '%' or p.email ilike '%' || trim(p_q) || '%' or p.phone ilike '%' || trim(p_q) || '%'
    order by p.created_at desc limit least(greatest(p_limit, 1), 200);
end $$;

create or replace function public.admin_user_detail(p_id uuid) returns jsonb
language plpgsql security definer set search_path = public stable as $$
begin
  perform public._need(array['finance', 'support']);
  return jsonb_build_object(
    'tx', coalesce((select jsonb_agg(t order by t.created_at desc) from (select kind, label, amount, created_at from public.transactions where user_id = p_id order by created_at desc limit 40) t), '[]'),
    'network', coalesce((select jsonb_agg(jsonb_build_object('username', username, 'activated', activated)) from public.profiles where referred_by = p_id), '[]'),
    'withdrawals', coalesce((select jsonb_agg(w) from (select amount, method, status, source, created_at from public.withdrawals where user_id = p_id order by created_at desc limit 10) w), '[]'));
end $$;

create or replace function public.admin_set_blocked(p_id uuid, p_blocked boolean, p_reason text) returns void
language plpgsql security definer set search_path = public as $$
begin
  perform public._need(array['support']);
  if length(trim(coalesce(p_reason, ''))) < 3 then raise exception 'Indiquez un motif.'; end if;
  update public.profiles set blocked = p_blocked where id = p_id and admin_role is null;
  perform public._log(case when p_blocked then 'blocage' else 'deblocage' end, jsonb_build_object('user', p_id, 'reason', p_reason));
end $$;

create or replace function public.admin_adjust(p_id uuid, p_wallet text, p_amount numeric, p_reason text) returns void
language plpgsql security definer set search_path = public as $$
begin
  perform public._need(array[]::text[]);          -- super uniquement
  if length(trim(coalesce(p_reason, ''))) < 5 then raise exception 'Indiquez un motif détaillé.'; end if;
  if p_amount is null or p_amount = 0 or abs(p_amount) > 1000 then raise exception 'Montant invalide (max 1000 $).'; end if;
  perform set_config('app.admin', '1', true);
  if p_wallet = 'deposit' then update public.wallets set deposit_balance = deposit_balance + p_amount where user_id = p_id;
  elsif p_wallet = 'winnings' then update public.wallets set winnings_balance = winnings_balance + p_amount where user_id = p_id;
  elsif p_wallet = 'bonus' then update public.wallets set bonus_balance = bonus_balance + p_amount where user_id = p_id;
  else raise exception 'Portefeuille inconnu.'; end if;
  insert into public.transactions(user_id, kind, label, amount)
    values (p_id, case p_wallet when 'bonus' then 'Bonus' when 'winnings' then 'Gain' else 'Dépôt' end, 'Ajustement : ' || trim(p_reason), p_amount);
  perform public._log('ajustement', jsonb_build_object('user', p_id, 'wallet', p_wallet, 'amount', p_amount, 'reason', p_reason));
end $$;

-- ───────── Tournois ─────────
create or replace function public.admin_tournaments() returns table (
  id uuid, kind text, name text, slots int, fee_fc int, payouts_fc int[], free boolean, round_hours int, status text, entered int, starts_at timestamptz)
language plpgsql security definer set search_path = public stable as $$
begin
  perform public._need(array['finance', 'support']);
  return query select t.id, t.kind, t.series || ' ' || chr(64 + t.seq), t.slots, t.fee_fc, t.payouts_fc, t.free, t.round_hours, t.status,
    (select count(*)::int from public.tournament_entries e where e.tournament_id = t.id), t.starts_at
  from public.tournaments t where t.status <> 'done' order by t.free, t.kind, t.slots, t.seq;
end $$;

create or replace function public.admin_save_tournament(p_id uuid, p_kind text, p_series text, p_slots int, p_fee_fc int, p_payouts int[], p_free boolean, p_round_hours int)
returns void language plpgsql security definer set search_path = public as $$
declare k int;
begin
  perform public._need(array[]::text[]);
  if p_kind not in ('dames', 'ludo') then raise exception 'Jeu inconnu.'; end if;
  k := case when p_kind = 'dames' then 2 else 4 end;
  if p_slots < 4 or (select count(*) from generate_series(0, 10) e where power(k, e) = p_slots) = 0 and p_slots <> 4 then
    raise exception 'Nombre de places invalide (dames : 4, 8, 16, 32… ; ludo : 4, 16, 64…).'; end if;
  if p_payouts is null or cardinality(p_payouts) < 1 or cardinality(p_payouts) > 4 then raise exception 'De 1 à 4 prix.'; end if;
  if p_id is null then
    insert into public.tournaments(kind, series, slots, fee_fc, payouts_fc, free, round_hours)
      values (p_kind, trim(p_series), p_slots, p_fee_fc, p_payouts, p_free, p_round_hours);
  else
    if exists (select 1 from public.tournament_entries where tournament_id = p_id) then
      raise exception 'Des joueurs sont déjà inscrits : modification impossible.'; end if;
    update public.tournaments set kind = p_kind, series = trim(p_series), slots = p_slots, fee_fc = p_fee_fc,
      payouts_fc = p_payouts, free = p_free, round_hours = p_round_hours where id = p_id and status = 'open';
  end if;
  perform public._log('tournoi_enregistre', jsonb_build_object('id', p_id, 'series', p_series, 'slots', p_slots, 'fee_fc', p_fee_fc, 'payouts', p_payouts));
end $$;

-- Lancement du tournoi gratuit : journalisé et réservé aux rôles autorisés
create or replace function public.admin_launch_free(p_id uuid) returns text
language plpgsql security definer set search_path = public as $$
declare t public.tournaments; n int; k int; size int := 4; su uuid[]; st timestamptz[]; cl uuid;
begin
  perform public._need(array['finance', 'support']);
  select * into t from public.tournaments where id = p_id for update;
  if t.id is null or not t.free or t.status <> 'open' then raise exception 'Tournoi gratuit introuvable ou déjà lancé.'; end if;
  k := case when t.kind = 'dames' then 2 else 4 end;
  select count(*) into n from public.tournament_entries where tournament_id = p_id;
  if n < 4 then raise exception 'Il faut au moins 4 inscrits (actuellement %).', n; end if;
  while size * k <= n loop size := size * k; end loop;
  su := array(select user_id from public.tournament_entries where tournament_id = p_id order by joined_at offset size);
  st := array(select joined_at from public.tournament_entries where tournament_id = p_id order by joined_at offset size);
  delete from public.tournament_entries where tournament_id = p_id and user_id = any(su);
  update public.tournaments set slots = size where id = p_id;
  perform public._start_tournament(p_id);
  select id into cl from public.tournaments where series = t.series and seq = t.seq + 1;
  update public.tournaments set slots = t.slots where id = cl;
  if cardinality(su) > 0 then
    insert into public.tournament_entries(tournament_id, user_id, joined_at) select cl, x.u, x.d from unnest(su, st) as x(u, d);
    insert into public.notifications(user_id, body) select unnest(su), 'Vous êtes en tête de liste pour le prochain tournoi gratuit.';
  end if;
  perform public._log('lancement_gratuit', jsonb_build_object('id', p_id, 'joueurs', size, 'attente', cardinality(su)));
  return 'Lancé avec ' || size || ' joueurs, ' || cardinality(su) || ' en liste d''attente.';
end $$;

-- ───────── Réglages ─────────
create or replace function public.admin_settings() returns table (key text, value numeric)
language plpgsql security definer set search_path = public stable as $$
begin perform public._need(array[]::text[]); return query select s.key, s.value from public.app_settings s order by s.key; end $$;

create or replace function public.admin_set_setting(p_key text, p_value numeric) returns void
language plpgsql security definer set search_path = public as $$
begin
  perform public._need(array[]::text[]);
  if p_key not in ('fc_per_usd', 'house_rate', 'min_withdrawal', 'min_aff_withdrawal', 'activation_fee', 'activation_bonus', 'gen1_amount', 'gen2_amount', 'gen3_amount') then
    raise exception 'Réglage inconnu.'; end if;
  if p_value < 0 or (p_key = 'house_rate' and p_value > 0.5) or (p_key = 'fc_per_usd' and p_value < 100) then raise exception 'Valeur invalide.'; end if;
  update public.app_settings set value = p_value where key = p_key;
  perform public._log('reglage', jsonb_build_object('key', p_key, 'value', p_value));
end $$;

-- ───────── Support ─────────
create or replace function public.send_support(p_body text) returns void language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is null then raise exception 'Non authentifié'; end if;
  if length(trim(coalesce(p_body, ''))) < 5 or length(p_body) > 1000 then raise exception 'Message trop court ou trop long.'; end if;
  insert into public.support_messages(user_id, body) values (auth.uid(), trim(p_body));
end $$;
create or replace function public.my_support() returns table (from_admin boolean, body text, created_at timestamptz)
language sql security definer set search_path = public stable as $$
  select from_admin, body, created_at from public.support_messages where user_id = auth.uid() order by created_at desc limit 50; $$;

create or replace function public.admin_support_threads() returns table (user_id uuid, username text, last_body text, last_at timestamptz, unread int)
language plpgsql security definer set search_path = public stable as $$
begin
  perform public._need(array['support']);
  return query select p.id, p.username,
    (select m.body from public.support_messages m where m.user_id = p.id order by m.created_at desc limit 1),
    (select max(m.created_at) from public.support_messages m where m.user_id = p.id),
    (select count(*)::int from public.support_messages m where m.user_id = p.id and not m.from_admin and not m.read_by_admin)
  from public.profiles p where exists (select 1 from public.support_messages m where m.user_id = p.id)
  order by 5 desc, 4 desc limit 100;
end $$;
create or replace function public.admin_support_thread(p_user uuid) returns table (from_admin boolean, body text, created_at timestamptz)
language plpgsql security definer set search_path = public as $$
begin
  perform public._need(array['support']);
  update public.support_messages set read_by_admin = true where user_id = p_user and not from_admin;
  return query select m.from_admin, m.body, m.created_at from public.support_messages m where m.user_id = p_user order by m.created_at;
end $$;
create or replace function public.admin_support_reply(p_user uuid, p_body text) returns void
language plpgsql security definer set search_path = public as $$
begin
  perform public._need(array['support']);
  if length(trim(coalesce(p_body, ''))) < 2 then raise exception 'Message vide.'; end if;
  insert into public.support_messages(user_id, from_admin, body, read_by_admin) values (p_user, true, trim(p_body), true);
  insert into public.notifications(user_id, body) values (p_user, 'Le service client a répondu à votre message.');
end $$;

-- ───────── Journal ─────────
create or replace function public.admin_logs() returns table (admin_name text, action text, detail jsonb, created_at timestamptz)
language plpgsql security definer set search_path = public stable as $$
begin perform public._need(array[]::text[]); return query select l.admin_name, l.action, l.detail, l.created_at from public.admin_log l order by l.created_at desc limit 200; end $$;

do $$ declare f text; begin
  foreach f in array array['admin_me()', 'admin_stats()', 'admin_withdrawals()', 'admin_set_withdrawal(uuid,text)', 'admin_users(text,int)',
    'admin_user_detail(uuid)', 'admin_set_blocked(uuid,boolean,text)', 'admin_adjust(uuid,text,numeric,text)', 'admin_tournaments()',
    'admin_save_tournament(uuid,text,text,int,int,int[],boolean,int)', 'admin_launch_free(uuid)', 'admin_settings()', 'admin_set_setting(text,numeric)',
    'send_support(text)', 'my_support()', 'admin_support_threads()', 'admin_support_thread(uuid)', 'admin_support_reply(uuid,text)', 'admin_logs()']
  loop
    execute format('revoke all on function public.%s from public, anon', f);
    execute format('grant execute on function public.%s to authenticated', f);
  end loop;
end $$;
