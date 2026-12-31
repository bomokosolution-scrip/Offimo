-- OFFIMO 017 : solde Boutique (envoi depuis le solde Affiliation + achats)
alter table public.wallets add column if not exists shop_balance numeric not null default 0;

do $$ declare n text; begin
  select conname into n from pg_constraint where conrelid = 'public.transactions'::regclass and contype = 'c' and pg_get_constraintdef(oid) ilike '%kind%';
  if n is not null then execute 'alter table public.transactions drop constraint ' || quote_ident(n); end if;
  alter table public.transactions add constraint transactions_kind_check check (kind in ('Dépôt','Retrait','Gain','Bonus','Mise','Boutique'));
end $$;

create or replace function public.send_to_shop(p_amount numeric) returns void
language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is null then raise exception 'Non authentifié'; end if;
  if p_amount is null or p_amount <= 0 then raise exception 'Montant invalide.'; end if;
  update public.wallets set bonus_balance = bonus_balance - p_amount, shop_balance = shop_balance + p_amount
    where user_id = auth.uid() and bonus_balance >= p_amount;
  if not found then raise exception 'Solde Affiliation insuffisant.'; end if;
  insert into public.transactions (user_id, kind, label, amount) values (auth.uid(), 'Boutique', 'Envoi vers la Boutique', -p_amount);
end $$;
revoke all on function public.send_to_shop(numeric) from public, anon;
grant execute on function public.send_to_shop(numeric) to authenticated;

create or replace function public.shop_pay(p_amount numeric, p_label text) returns void
language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is null then raise exception 'Non authentifié'; end if;
  if p_amount is null or p_amount <= 0 then raise exception 'Montant invalide.'; end if;
  update public.wallets set shop_balance = shop_balance - p_amount
    where user_id = auth.uid() and shop_balance >= p_amount;
  if not found then raise exception 'Solde Boutique insuffisant. Envoyez d''abord de l''argent depuis votre Portefeuille.'; end if;
  insert into public.transactions (user_id, kind, label, amount) values (auth.uid(), 'Boutique', left(coalesce(p_label, 'Achat boutique'), 80), -p_amount);
end $$;
revoke all on function public.shop_pay(numeric, text) from public, anon;
grant execute on function public.shop_pay(numeric, text) to authenticated;
