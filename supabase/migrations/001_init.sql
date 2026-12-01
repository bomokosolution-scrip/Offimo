-- OFFIMO : schéma initial (à exécuter une fois dans Supabase > SQL Editor)
-- Principe : les soldes ne sont JAMAIS modifiables depuis l'application.
-- Seules des fonctions serveur (security definer) ou les Edge Functions les modifient.

create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  username text not null check (username ~ '^[a-zA-Z0-9_.]{3,30}$'),
  email text not null,
  phone text,
  referral_code text not null unique default substr(md5(random()::text || clock_timestamp()::text), 1, 8),
  referred_by uuid references public.profiles(id),
  created_at timestamptz not null default now()
);
create unique index profiles_username_lower on public.profiles (lower(username));
create index profiles_referred_by on public.profiles (referred_by);

create table public.wallets (
  user_id uuid primary key references public.profiles(id) on delete cascade,
  deposit_balance numeric(14,2) not null default 0 check (deposit_balance >= 0),
  winnings_balance numeric(14,2) not null default 0 check (winnings_balance >= 0),
  bonus_balance numeric(14,2) not null default 0 check (bonus_balance >= 0)
);

create table public.transactions (
  id bigint generated always as identity primary key,
  user_id uuid not null references public.profiles(id) on delete cascade,
  kind text not null check (kind in ('Dépôt','Retrait','Gain','Bonus','Mise')),
  label text not null,
  amount numeric(14,2) not null,
  created_at timestamptz not null default now()
);
create index transactions_user on public.transactions (user_id, created_at desc);

create table public.payments (
  id uuid primary key default gen_random_uuid(),   -- sert de transaction_id chez Afrisend
  user_id uuid not null references public.profiles(id) on delete cascade,
  amount numeric(14,2) not null check (amount > 0),
  currency text not null default 'USD',
  status text not null default 'pending' check (status in ('pending','success','failed')),
  tnx text,
  payment_url text,
  created_at timestamptz not null default now(),
  paid_at timestamptz
);

create table public.withdrawals (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  amount numeric(14,2) not null check (amount > 0),
  method text not null,
  account text not null,
  status text not null default 'pending' check (status in ('pending','processing','success','failed','rejected','cancelled')),
  created_at timestamptz not null default now()
);

create table public.notifications (
  id bigint generated always as identity primary key,
  user_id uuid not null references public.profiles(id) on delete cascade,
  body text not null,
  created_at timestamptz not null default now()
);

-- Réglages métier (taux en fraction : 0.05 = 5 %). Aucun accès depuis l'application.
create table public.app_settings (key text primary key, value numeric not null);
insert into public.app_settings values ('gen1_rate', 0), ('gen2_rate', 0), ('min_withdrawal', 5);

-- ───────── Sécurité (RLS) : lecture de ses propres lignes uniquement, aucune écriture ─────────
alter table public.profiles enable row level security;
alter table public.wallets enable row level security;
alter table public.transactions enable row level security;
alter table public.payments enable row level security;
alter table public.withdrawals enable row level security;
alter table public.notifications enable row level security;
alter table public.app_settings enable row level security;

create policy own_profile on public.profiles for select to authenticated using (id = auth.uid());
create policy own_wallet on public.wallets for select to authenticated using (user_id = auth.uid());
create policy own_tx on public.transactions for select to authenticated using (user_id = auth.uid());
create policy own_payments on public.payments for select to authenticated using (user_id = auth.uid());
create policy own_withdrawals on public.withdrawals for select to authenticated using (user_id = auth.uid());
create policy own_notifs on public.notifications for select to authenticated using (user_id = auth.uid());

revoke all on all tables in schema public from anon, authenticated;
grant select on public.profiles, public.wallets, public.transactions, public.payments,
  public.withdrawals, public.notifications to authenticated;

-- ───────── Création du profil à l'inscription (avec parrainage) ─────────
create or replace function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  v_ref uuid;
  v_name text := trim(coalesce(new.raw_user_meta_data->>'username', ''));
begin
  if v_name !~ '^[a-zA-Z0-9_.]{3,30}$' then
    raise exception 'Nom d''utilisateur invalide';
  end if;
  select id into v_ref from public.profiles
    where referral_code = lower(trim(coalesce(new.raw_user_meta_data->>'ref', '')));
  insert into public.profiles (id, username, email, phone, referred_by)
    values (new.id, v_name, new.email, nullif(trim(new.raw_user_meta_data->>'phone'), ''), v_ref);
  insert into public.wallets (user_id) values (new.id);
  insert into public.notifications (user_id, body) values (new.id, 'Bienvenue sur OFFIMO !');
  return new;
end $$;

create trigger on_auth_user_created after insert on auth.users
  for each row execute function public.handle_new_user();

-- ───────── Fonctions appelables par l'application ─────────
create or replace function public.username_available(u text) returns boolean
language sql security definer set search_path = public stable as $$
  select not exists (select 1 from public.profiles where lower(username) = lower(trim(u)));
$$;
revoke all on function public.username_available(text) from public;
grant execute on function public.username_available(text) to anon, authenticated;

create or replace function public.request_withdrawal(p_amount numeric, p_method text, p_account text)
returns void language plpgsql security definer set search_path = public as $$
declare
  v_uid uuid := auth.uid();
  v_min numeric;
  v_bal numeric;
begin
  if v_uid is null then raise exception 'Non authentifié'; end if;
  select value into v_min from public.app_settings where key = 'min_withdrawal';
  if p_amount is null or p_amount < coalesce(v_min, 5) then
    raise exception 'Le retrait minimum est de % $.', coalesce(v_min, 5);
  end if;
  if length(trim(coalesce(p_account, ''))) < 8 then raise exception 'Numéro de réception invalide.'; end if;
  select winnings_balance into v_bal from public.wallets where user_id = v_uid for update;
  if v_bal is null or v_bal < p_amount then
    raise exception 'Solde des gains insuffisant (% $ disponibles).', coalesce(v_bal, 0);
  end if;
  update public.wallets set winnings_balance = winnings_balance - p_amount where user_id = v_uid;
  insert into public.withdrawals (user_id, amount, method, account) values (v_uid, p_amount, p_method, trim(p_account));
  insert into public.transactions (user_id, kind, label, amount) values (v_uid, 'Retrait', 'Retrait ' || p_method, -p_amount);
  insert into public.notifications (user_id, body) values (v_uid, 'Demande de retrait de ' || p_amount || ' $ en cours de vérification.');
end $$;
revoke all on function public.request_withdrawal(numeric, text, text) from public, anon;
grant execute on function public.request_withdrawal(numeric, text, text) to authenticated;

-- Réseau d'affiliation : 2 générations, uniquement les noms d'utilisateur.
create or replace function public.my_network() returns table (gen int, username text, joined timestamptz)
language sql security definer set search_path = public stable as $$
  select 1, p.username, p.created_at from public.profiles p where p.referred_by = auth.uid()
  union all
  select 2, p2.username, p2.created_at from public.profiles p1
    join public.profiles p2 on p2.referred_by = p1.id where p1.referred_by = auth.uid()
  order by 1, 3 desc;
$$;
revoke all on function public.my_network() from public, anon;
grant execute on function public.my_network() to authenticated;

-- ───────── Fonctions réservées au serveur (Edge Functions, clé service_role) ─────────
-- Crédite un dépôt UNE SEULE FOIS (idempotent) et verse les commissions de parrainage.
create or replace function public.credit_deposit(p_id uuid, p_tnx text, p_amount numeric)
returns boolean language plpgsql security definer set search_path = public as $$
declare
  v_user uuid; r1 uuid; r2 uuid; rate numeric; b numeric;
begin
  update public.payments set status = 'success', tnx = p_tnx, paid_at = now()
    where id = p_id and status = 'pending' and amount = p_amount
    returning user_id into v_user;
  if v_user is null then return false; end if;

  update public.wallets set deposit_balance = deposit_balance + p_amount where user_id = v_user;
  insert into public.transactions (user_id, kind, label, amount) values (v_user, 'Dépôt', 'Dépôt Afrisend', p_amount);
  insert into public.notifications (user_id, body) values (v_user, 'Dépôt de ' || p_amount || ' $ confirmé.');

  select referred_by into r1 from public.profiles where id = v_user;
  if r1 is not null then
    select coalesce(value, 0) into rate from public.app_settings where key = 'gen1_rate';
    b := round(p_amount * coalesce(rate, 0), 2);
    if b > 0 then
      update public.wallets set bonus_balance = bonus_balance + b where user_id = r1;
      insert into public.transactions (user_id, kind, label, amount) values (r1, 'Bonus', 'Commission génération 1', b);
    end if;
    select referred_by into r2 from public.profiles where id = r1;
    if r2 is not null then
      select coalesce(value, 0) into rate from public.app_settings where key = 'gen2_rate';
      b := round(p_amount * coalesce(rate, 0), 2);
      if b > 0 then
        update public.wallets set bonus_balance = bonus_balance + b where user_id = r2;
        insert into public.transactions (user_id, kind, label, amount) values (r2, 'Bonus', 'Commission génération 2', b);
      end if;
    end if;
  end if;
  return true;
end $$;
revoke all on function public.credit_deposit(uuid, text, numeric) from public, anon, authenticated;
grant execute on function public.credit_deposit(uuid, text, numeric) to service_role;

create or replace function public.fail_payment(p_id uuid) returns void
language sql security definer set search_path = public as $$
  update public.payments set status = 'failed' where id = p_id and status = 'pending';
$$;
revoke all on function public.fail_payment(uuid) from public, anon, authenticated;
grant execute on function public.fail_payment(uuid) to service_role;
