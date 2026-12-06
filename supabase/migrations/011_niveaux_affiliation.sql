-- OFFIMO 011 : niveaux d'affiliation du prototype (Bronze 0 / Argent 25 / Or 75 / Platine 150 filleuls actifs)
create or replace function public._active(u uuid) returns int language sql security definer set search_path = public stable as $$
  select count(*)::int from public.profiles where referred_by = u and activated; $$;

create or replace function public._level(u uuid) returns jsonb language sql security definer set search_path = public stable as $$
  with a as (select public._active(u) as n)
  select case
    when n >= 150 then jsonb_build_object('name','Platine','rate',25,'active',n,'next',null,'need',0)
    when n >= 75  then jsonb_build_object('name','Or','rate',20,'active',n,'next','Platine','need',150 - n)
    when n >= 25  then jsonb_build_object('name','Argent','rate',15,'active',n,'next','Or','need',75 - n)
    else jsonb_build_object('name','Bronze','rate',10,'active',n,'next','Argent','need',25 - n) end
  from a; $$;

-- Profit d'invitation : le taux du niveau s'applique à la part d'OFFIMO (house_rate) sur les gains de l'invité.
create or replace function public._pct(u uuid) returns numeric language sql security definer set search_path = public stable as $$
  select round(((public._level(u)->>'rate')::numeric / 100) * public._setting('house_rate'), 4); $$;

create or replace function public.my_status() returns jsonb
language sql security definer set search_path = public stable as $$
  select jsonb_build_object('activated', p.activated, 'has_played', p.has_played, 'is_admin', p.is_admin,
    'fc_per_usd', public._setting('fc_per_usd'), 'activation_fee', public._setting('activation_fee'),
    'invites', public._invites(p.id), 'credits', public._credits(p.id), 'pct', public._pct(p.id),
    'level', public._level(p.id), 'house_rate', public._setting('house_rate'),
    'unlocked', p.activated or public._invites(p.id) >= 16)
  from public.profiles p where p.id = auth.uid();
$$;
revoke all on function public._active(uuid), public._level(uuid) from public, anon, authenticated;
grant execute on function public._active(uuid), public._level(uuid) to service_role;
revoke all on function public.my_status() from public, anon; grant execute on function public.my_status() to authenticated;
