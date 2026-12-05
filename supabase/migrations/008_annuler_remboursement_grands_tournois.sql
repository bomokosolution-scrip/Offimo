-- OFFIMO 008 : annule le remboursement des 5 derniers dans les grands tournois (+15 personnes)
do $$
declare d text; n text;
begin
  select pg_get_functiondef('public.finish_game(uuid, uuid[])'::regprocedure) into d;
  n := regexp_replace(d, '-- Grands tournois.*?end loop;\s*end if;\s*(update public\.tournaments set status = ''done'')', E'\\1', 's');
  if n = d then raise notice 'Rien à modifier (déjà annulé ?)'; return; end if;
  execute n;
end $$;
revoke all on function public.finish_game(uuid, uuid[]) from public, anon, authenticated;
grant execute on function public.finish_game(uuid, uuid[]) to service_role;
