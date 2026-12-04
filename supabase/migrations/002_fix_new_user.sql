-- Correctif : si aucun nom d'utilisateur n'est fourni (ex. utilisateur créé depuis le tableau de bord),
-- on en génère un à partir de l'e-mail. L'inscription depuis l'application garde la validation stricte.
create or replace function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  v_ref uuid;
  v_name text := trim(coalesce(new.raw_user_meta_data->>'username', ''));
begin
  if v_name = '' then
    v_name := regexp_replace(split_part(coalesce(new.email, ''), '@', 1), '[^a-zA-Z0-9_.]', '', 'g');
    if length(v_name) < 3 then v_name := 'user'; end if;
    v_name := left(v_name, 24) || substr(md5(new.id::text), 1, 4);
  elsif v_name !~ '^[a-zA-Z0-9_.]{3,30}$' then
    raise exception 'Nom d''utilisateur invalide';
  end if;

  select id into v_ref from public.profiles
    where referral_code = lower(trim(coalesce(new.raw_user_meta_data->>'ref', '')));

  insert into public.profiles (id, username, email, phone, referred_by)
    values (new.id, v_name, coalesce(new.email, ''), nullif(trim(new.raw_user_meta_data->>'phone'), ''), v_ref);
  insert into public.wallets (user_id) values (new.id);
  insert into public.notifications (user_id, body) values (new.id, 'Bienvenue sur OFFIMO !');
  return new;
end $$;
