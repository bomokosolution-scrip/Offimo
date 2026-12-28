-- OFFIMO 013 : codes d'activation (remis après paiement) + génération depuis le panneau
create table if not exists public.activation_codes (
  code text primary key,
  created_at timestamptz not null default now(),
  created_by uuid,
  used_by uuid,
  used_at timestamptz
);
alter table public.activation_codes enable row level security;
revoke all on public.activation_codes from anon, authenticated;
grant all on public.activation_codes to service_role;

create or replace function public.admin_generate_codes(p_count int) returns void
language plpgsql security definer set search_path = public as $$
declare i int;
begin
  perform public._need(array['finance']);
  if p_count is null or p_count < 1 or p_count > 100 then raise exception 'Choisissez entre 1 et 100 codes.'; end if;
  for i in 1..p_count loop
    insert into public.activation_codes(code, created_by)
      values ('OFF-' || upper(substr(md5(random()::text || clock_timestamp()::text || i::text), 1, 8)), auth.uid());
  end loop;
  perform public._log('codes_activation', jsonb_build_object('count', p_count));
end $$;

create or replace function public.admin_activation_codes()
returns table (code text, created_at timestamptz, used_by_name text, used_at timestamptz)
language plpgsql security definer set search_path = public as $$
begin
  perform public._need(array['finance']);
  return query select c.code, c.created_at, p.username, c.used_at
    from public.activation_codes c left join public.profiles p on p.id = c.used_by
    order by c.created_at desc limit 100;
end $$;

-- L'utilisateur saisit son code après avoir payé : le code est consommé puis le profil est activé
create or replace function public.redeem_activation_code(p_code text) returns void
language plpgsql security definer set search_path = public as $$
declare c public.activation_codes;
begin
  if auth.uid() is null then raise exception 'Non authentifié'; end if;
  select * into c from public.activation_codes where code = upper(trim(p_code)) and used_by is null for update;
  if not found then raise exception 'Code invalide ou déjà utilisé.'; end if;
  perform public.activate_profile(); -- échoue (et annule tout) si le dépôt est insuffisant
  update public.activation_codes set used_by = auth.uid(), used_at = now() where code = c.code;
end $$;
grant execute on function public.admin_generate_codes(int), public.admin_activation_codes(), public.redeem_activation_code(text) to authenticated;
