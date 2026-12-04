-- OPTIONNEL — à n'exécuter que si vous validez ces montants (marge d'environ 15 % du pot dans le pire cas :
-- 5 remboursements + 10 % de profit d'invitation). Montants en FC ; les mises restent celles du plan.
update public.tournaments set payouts_fc = '{7500}'              where series = 'Dames – Tournoi 1' and status = 'open';
update public.tournaments set payouts_fc = '{19000}'             where series = 'Dames – Tournoi 2' and status = 'open';
update public.tournaments set payouts_fc = '{19500}'             where series = 'Dames – Tournoi 3' and status = 'open';
update public.tournaments set payouts_fc = '{34500,5500}'        where series = 'Dames – Tournoi 4' and status = 'open';
update public.tournaments set payouts_fc = '{53000,8500,5000}'   where series = 'Dames – Tournoi 5' and status = 'open';
update public.tournaments set payouts_fc = '{66500,16500,6500,4000}' where series = 'Dames – Tournoi 6' and status = 'open';
update public.tournaments set payouts_fc = '{12000}'             where series = 'Ludo – Tournoi 1' and status = 'open';
update public.tournaments set payouts_fc = '{18500,4500}'        where series = 'Ludo – Tournoi 2' and status = 'open';
update public.tournaments set payouts_fc = '{59500,17000,8500,4000}' where series = 'Ludo – Tournoi 3' and status = 'open';
