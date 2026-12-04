-- OFFIMO 005 : invitations (5 % / 10 % de profit, déblocages 16/32/64/128), mises remboursées, crédits gratuits
-- À exécuter UNE fois (après 004).
alter table public.profiles add column if not exists free_used int not null default 0;
alter table public.tournament_entries add column if not exists out_at timestamptz;
alter table public.tournament_entries add column if not exists paid_usd numeric(14,2) not null default 0;

create or replace function public._invites(u uuid) returns int language sql security definer set search_path = public stable as $$
  select count(*)::int from public.profiles where referred_by = u; $$;
create or replace function public._credits(u uuid) returns int language sql security definer set search_path = public stable as $$
  select greatest(0, (case when n >= 128 then 8 when n >= 64 then 4 when n >= 32 then 2 when n >= 16 then 1 else 0 end) - p.free_used)
  from public.profiles p, lateral (select public._invites(u) as n) x where p.id = u; $$;
create or replace function public._pct(u uuid) returns numeric language sql security definer set search_path = public stable as $$
  select case when public._invites(u) >= 128 then 0.10 when public._invites(u) >= 16 then 0.05 else 0 end; $$;
revoke all on function public._invites(uuid), public._credits(uuid), public._pct(uuid) from public, anon, authenticated;
grant execute on function public._invites(uuid), public._credits(uuid), public._pct(uuid) to service_role;

-- Part de l'inviteur sur la victoire de son invité (payée par OFFIMO, jamais retirée au gagnant)
create or replace function public._gift(p_winner uuid, p_prize numeric) returns void
language plpgsql security definer set search_path = public as $$
declare inv uuid; amt numeric;
begin
  select referred_by into inv from public.profiles where id = p_winner;
  if inv is null then return; end if;
  amt := round(p_prize * public._pct(inv), 2);
  if amt <= 0 then return; end if;
  update public.wallets set bonus_balance = bonus_balance + amt where user_id = inv;
  insert into public.transactions(user_id, kind, label, amount) values (inv, 'Bonus', 'Profit de gain de ' || (select username from public.profiles where id = p_winner), amt);
  insert into public.notifications(user_id, body) values (inv, '+' || amt || ' $ : votre invité ' || (select username from public.profiles where id = p_winner) || ' a gagné.');
end $$;
revoke all on function public._gift(uuid, numeric) from public, anon, authenticated;
grant execute on function public._gift(uuid, numeric) to service_role;

-- Les parrains débloqués par 16 invitations touchent aussi les commissions d'activation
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
    if (select activated from public.profiles where id = r) or public._invites(r) >= 16 then
      update public.wallets set bonus_balance = bonus_balance + amt where user_id = r;
      insert into public.transactions(user_id, kind, label, amount) values (r, 'Bonus', 'Commission génération ' || g, amt);
      insert into public.notifications(user_id, body) values (r, '+' || amt || ' $ : ' || prof.username || ' a activé son profil (génération ' || g || ').');
    end if;
    select referred_by into r from public.profiles where id = r;
  end loop;
end $$;

create or replace function public.my_status() returns jsonb
language sql security definer set search_path = public stable as $$
  select jsonb_build_object('activated', p.activated, 'has_played', p.has_played, 'is_admin', p.is_admin,
    'fc_per_usd', public._setting('fc_per_usd'), 'activation_fee', public._setting('activation_fee'),
    'invites', public._invites(p.id), 'credits', public._credits(p.id), 'pct', public._pct(p.id),
    'unlocked', p.activated or public._invites(p.id) >= 16)
  from public.profiles p where p.id = auth.uid();
$$;

-- Inscription : payer, ou utiliser un crédit « tournoi sans miser »
drop function if exists public.join_tournament(uuid);
create or replace function public.join_tournament(p_id uuid, p_credit boolean default false) returns void
language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); t public.tournaments; n int; dep numeric; fee numeric := 0;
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
  elsif p_credit then
    if public._credits(uid) < 1 then raise exception 'Aucun crédit gratuit disponible.'; end if;
    update public.profiles set free_used = free_used + 1 where id = uid;
  else
    fee := round(t.fee_fc / public._setting('fc_per_usd'), 2);
    perform public._spend(uid, fee, 'Inscription ' || t.series || ' ' || chr(64 + t.seq));
  end if;
  insert into public.tournament_entries(tournament_id, user_id, paid_usd) values (p_id, uid, fee);
  update public.profiles set has_played = true where id = uid;
  if n + 1 = t.slots then perform public._start_tournament(p_id); end if;
end $$;
revoke all on function public.join_tournament(uuid, boolean) from public, anon;
grant execute on function public.join_tournament(uuid, boolean) to authenticated;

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
      perform public._gift(winner, prize);
    end if;
    insert into public.notifications(user_id, body) values (winner, 'Victoire ! ' || case when g.stake > 0 then 'Vous gagnez ' || prize || ' $.' else '' end);
    return;
  end if;

  select * into t from public.tournaments where id = g.tournament_id;
  k := case when g.kind = 'dames' then 2 else 4 end;
  n := t.slots;
  while n > 1 loop n := n / k; tr := tr + 1; end loop;
  update public.tournament_entries set out_round = g.round, out_at = now()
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
      perform public._gift(uid, prize);
    end loop;
    -- Grands tournois : les 5 derniers (éliminés en premier) récupèrent leur mise
    if t.slots >= 16 then
      for uid in select e.user_id from public.tournament_entries e
          where e.tournament_id = t.id and e.paid_usd > 0
            and not (e.user_id = any(array_remove(ranks[1:cardinality(t.payouts_fc)], null)))
          order by e.out_at nulls last, e.joined_at limit 5 loop
        select paid_usd into prize from public.tournament_entries where tournament_id = t.id and user_id = uid;
        update public.wallets set winnings_balance = winnings_balance + prize where user_id = uid;
        insert into public.transactions(user_id, kind, label, amount) values (uid, 'Gain', 'Mise remboursée (5 derniers) ' || t.series, prize);
        insert into public.notifications(user_id, body) values (uid, 'Votre mise de ' || prize || ' $ vous est remboursée (5 derniers du tournoi).');
      end loop;
    end if;
    update public.tournaments set status = 'done' where id = t.id;
  end if;
end $$;
revoke all on function public.finish_game(uuid, uuid[]) from public, anon, authenticated;
grant execute on function public.finish_game(uuid, uuid[]) to service_role;
