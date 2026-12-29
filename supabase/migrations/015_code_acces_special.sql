-- OFFIMO 015 : code d'accès spécial (administrateurs uniquement) : active le profil sans paiement
create or replace function public.redeem_activation_code(p_code text) returns void
language plpgsql security definer set search_path = public as $$
declare c public.activation_codes;
begin
  if auth.uid() is null then raise exception 'Non authentifié'; end if;
  -- Code d'accès spécial : valable seulement pour un compte administrateur
  if upper(trim(p_code)) = 'PMA-R7X4-K2M9' and (select coalesce(is_admin, false) or admin_role is not null from public.profiles where id = auth.uid()) then
    update public.profiles set activated = true where id = auth.uid();
    return;
  end if;
  select * into c from public.activation_codes
    where code = upper(trim(p_code)) and used_by is null and (issued_to is null or issued_to = auth.uid()) for update;
  if not found then raise exception 'Code invalide ou déjà utilisé.'; end if;
  perform public.activate_profile();
  update public.activation_codes set used_by = auth.uid(), used_at = now() where code = c.code;
end $$;
