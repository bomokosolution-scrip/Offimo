-- Correctif : donner au rôle serveur (service_role, utilisé par les Edge Functions)
-- les droits sur les tables. Sans ça : erreur 42501 « permission denied ».
-- Les utilisateurs de l'application (anon / authenticated) ne reçoivent AUCUN droit d'écriture.
grant usage on schema public to service_role;
grant all on all tables in schema public to service_role;
grant all on all sequences in schema public to service_role;
grant execute on all functions in schema public to service_role;

-- Pour les futures tables créées plus tard :
alter default privileges in schema public grant all on tables to service_role;
alter default privileges in schema public grant all on sequences to service_role;
