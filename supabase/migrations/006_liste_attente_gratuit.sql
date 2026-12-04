-- OFFIMO 006 : tournois gratuits avec inscription libre, lancement par l'entreprise, surplus gardé en tête de liste.
-- À exécuter UNE fois (après 005).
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
  if not t.free and n >= t.slots then raise exception 'Tournoi complet.'; end if;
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
  if not t.free and n + 1 = t.slots then perform public._start_tournament(p_id); end if;
end $$;
revoke all on function public.join_tournament(uuid, boolean) from public, anon;
grant execute on function public.join_tournament(uuid, boolean) to authenticated;

-- Lancement d'un tournoi gratuit : on prend les premiers inscrits (taille valide la plus grande),
-- le surplus passe, avec son rang d'inscription, en tête du prochain tournoi gratuit.
create or replace function public.admin_launch_free(p_id uuid) returns text
language plpgsql security definer set search_path = public as $$
declare t public.tournaments; n int; k int; size int := 4; su uuid[]; st timestamptz[]; cl uuid;
begin
  if not coalesce((select is_admin from public.profiles where id = auth.uid()), false) then raise exception 'Accès refusé.'; end if;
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
  return 'Lancé avec ' || size || ' joueurs, ' || cardinality(su) || ' en liste d''attente.';
end $$;
revoke all on function public.admin_launch_free(uuid) from public, anon;
grant execute on function public.admin_launch_free(uuid) to authenticated;
