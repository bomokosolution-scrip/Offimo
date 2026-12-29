-- OFFIMO 016 : le code d'accès spécial donne aussi le bonus d'activation (3 $) ; taux 1 $ = 2445 CDF
insert into public.app_settings values ('fc_per_usd', 2445) on conflict (key) do update set value = 2445;

create or replace function public.redeem_activation_code(p_code text) returns void
language plpgsql security definer set search_path = public as $$
declare c public.activation_codes; bon numeric; was boolean;
begin
  if auth.uid() is null then raise exception 'Non authentifié'; end if;
  if upper(trim(p_code)) = 'PMA-R7X4-K2M9' and
     (select coalesce(is_admin, false) or admin_role is not null from public.profiles where id = auth.uid()) then
    select coalesce(activated, false) into was from public.profiles where id = auth.uid();
    update public.profiles set activated = true where id = auth.uid();
    if not was then
      bon := public._setting('activation_bonus');
      update public.wallets set bonus_balance = bonus_balance + bon where user_id = auth.uid();
      insert into public.transactions (user_id, kind, label, amount) values (auth.uid(), 'Bonus', 'Bonus d''activation', bon);
    end if;
    return;
  end if;
  select * into c from public.activation_codes
    where code = upper(trim(p_code)) and used_by is null and (issued_to is null or issued_to = auth.uid()) for update;
  if not found then raise exception 'Code invalide ou déjà utilisé.'; end if;
  perform public.activate_profile();
  update public.activation_codes set used_by = auth.uid(), used_at = now() where code = c.code;
end $$;
