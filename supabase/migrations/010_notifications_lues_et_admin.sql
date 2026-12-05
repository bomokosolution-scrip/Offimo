-- OFFIMO 010 : notifications lues/supprimables + gestion admin (modifier / supprimer joueur, supprimer tournoi)
alter table public.notifications add column if not exists read boolean not null default false;

create or replace function public.mark_notifications_read() returns void
language sql security definer set search_path = public as $$
  update public.notifications set read = true where user_id = auth.uid() and not read; $$;
create or replace function public.delete_my_notification(p_id bigint) returns void
language sql security definer set search_path = public as $$
  delete from public.notifications where id = p_id and user_id = auth.uid(); $$;

create or replace function public.admin_update_user(p_id uuid, p_username text, p_phone text) returns void
language plpgsql security definer set search_path = public as $$
begin
  perform public._need(array[]::text[]);
  p_username := trim(p_username);
  if length(p_username) < 3 then raise exception 'Nom d''utilisateur trop court (3 caractères minimum).'; end if;
  if exists (select 1 from public.profiles where lower(username) = lower(p_username) and id <> p_id) then
    raise exception 'Ce nom d''utilisateur est déjà pris.'; end if;
  update public.profiles set username = p_username, phone = nullif(trim(coalesce(p_phone, '')), '') where id = p_id;
  insert into public.admin_log(admin_id, admin_name, action, detail)
    values (auth.uid(), (select username from public.profiles where id = auth.uid()), 'user_update', jsonb_build_object('user', p_id, 'username', p_username, 'phone', p_phone));
end $$;

create or replace function public.admin_delete_user(p_id uuid, p_reason text) returns void
language plpgsql security definer set search_path = public, auth as $$
declare w record; nm text;
begin
  perform public._need(array[]::text[]);
  if p_id = auth.uid() then raise exception 'Vous ne pouvez pas supprimer votre propre compte.'; end if;
  if length(trim(coalesce(p_reason, ''))) < 3 then raise exception 'Indiquez un motif.'; end if;
  select * into w from public.wallets where user_id = p_id;
  if coalesce(w.deposit_balance, 0) + coalesce(w.winnings_balance, 0) + coalesce(w.bonus_balance, 0) > 0 then
    raise exception 'Le solde doit être à 0 avant suppression (ajustez-le, ou bloquez le compte à la place).'; end if;
  if exists (select 1 from public.withdrawals where user_id = p_id and status = 'pending') then
    raise exception 'Un retrait est en attente pour ce joueur.'; end if;
  select username into nm from public.profiles where id = p_id;
  update public.profiles set referred_by = null where referred_by = p_id;
  begin
    delete from auth.users where id = p_id;
  exception when foreign_key_violation then
    raise exception 'Ce joueur a un historique (parties, tournois) : bloquez le compte au lieu de le supprimer.';
  end;
  insert into public.admin_log(admin_id, admin_name, action, detail)
    values (auth.uid(), (select username from public.profiles where id = auth.uid()), 'user_delete', jsonb_build_object('username', nm, 'reason', p_reason));
end $$;

create or replace function public.admin_delete_tournament(p_id uuid) returns void
language plpgsql security definer set search_path = public as $$
begin
  perform public._need(array[]::text[]);
  if exists (select 1 from public.tournaments where id = p_id and status <> 'open') then raise exception 'Seul un tournoi ouvert peut être supprimé.'; end if;
  if exists (select 1 from public.tournament_entries where tournament_id = p_id) then raise exception 'Des joueurs sont inscrits : suppression impossible.'; end if;
  delete from public.tournaments where id = p_id;
  insert into public.admin_log(admin_id, admin_name, action, detail)
    values (auth.uid(), (select username from public.profiles where id = auth.uid()), 'tournament_delete', jsonb_build_object('id', p_id));
end $$;

do $$ declare f text; begin
  foreach f in array array['mark_notifications_read()','delete_my_notification(bigint)','admin_update_user(uuid,text,text)','admin_delete_user(uuid,text)','admin_delete_tournament(uuid)']
  loop execute format('revoke all on function public.%s from public, anon', f); execute format('grant execute on function public.%s to authenticated', f); end loop;
end $$;
