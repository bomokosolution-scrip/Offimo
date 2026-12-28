-- OFFIMO 012 : le panneau peut activer un profil à la main (test ou geste commercial), sans paiement ni commission
create or replace function public.admin_activate_user(p_id uuid, p_reason text) returns void
language plpgsql security definer set search_path = public as $$
begin
  perform public._need(array[]::text[]);
  if length(trim(coalesce(p_reason, ''))) < 3 then raise exception 'Indiquez un motif.'; end if;
  update public.profiles set activated = true where id = p_id;
  perform public._log('activation_manuelle', jsonb_build_object('user', p_id, 'reason', p_reason));
end $$;
grant execute on function public.admin_activate_user(uuid, text) to authenticated;
