-- OFFIMO 014 : après un paiement confirmé, un code d'activation est créé automatiquement pour le joueur
alter table public.activation_codes add column if not exists issued_to uuid;

create or replace function public.credit_deposit(p_id uuid, p_tnx text, p_amount numeric)
returns boolean language plpgsql security definer set search_path = public as $$
declare v_user uuid; v_dep numeric; v_code text;
begin
  update public.payments set status = 'success', tnx = p_tnx, paid_at = now()
    where id = p_id and status = 'pending' and amount = p_amount returning user_id into v_user;
  if v_user is null then return false; end if;
  update public.wallets set deposit_balance = deposit_balance + p_amount where user_id = v_user
    returning deposit_balance into v_dep;
  insert into public.transactions (user_id, kind, label, amount) values (v_user, 'Dépôt', 'Dépôt Afrisend', p_amount);
  insert into public.notifications (user_id, body) values (v_user, 'Dépôt de ' || p_amount || ' $ confirmé.');

  -- Profil pas encore activé et dépôt suffisant : code d'activation automatique (un seul code libre par joueur)
  if not (select activated from public.profiles where id = v_user)
     and v_dep >= public._setting('activation_fee')
     and not exists (select 1 from public.activation_codes where issued_to = v_user and used_by is null) then
    v_code := 'OFF-' || upper(substr(md5(random()::text || clock_timestamp()::text || v_user::text), 1, 8));
    insert into public.activation_codes(code, issued_to) values (v_code, v_user);
    insert into public.notifications (user_id, body)
      values (v_user, 'Paiement confirmé. Votre code d''activation : ' || v_code);
  end if;
  return true;
end $$;
revoke all on function public.credit_deposit(uuid, text, numeric) from public, anon, authenticated;
grant execute on function public.credit_deposit(uuid, text, numeric) to service_role;

-- Un code émis pour un joueur ne peut être utilisé que par lui
create or replace function public.redeem_activation_code(p_code text) returns void
language plpgsql security definer set search_path = public as $$
declare c public.activation_codes;
begin
  if auth.uid() is null then raise exception 'Non authentifié'; end if;
  select * into c from public.activation_codes
    where code = upper(trim(p_code)) and used_by is null and (issued_to is null or issued_to = auth.uid()) for update;
  if not found then raise exception 'Code invalide ou déjà utilisé.'; end if;
  perform public.activate_profile();
  update public.activation_codes set used_by = auth.uid(), used_at = now() where code = c.code;
end $$;

-- L'application récupère le code reçu après paiement (remplissage automatique)
create or replace function public.my_activation_code() returns text
language sql security definer set search_path = public stable as $$
  select code from public.activation_codes where issued_to = auth.uid() and used_by is null order by created_at desc limit 1; $$;
grant execute on function public.my_activation_code() to authenticated;
