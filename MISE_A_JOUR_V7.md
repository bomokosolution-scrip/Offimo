# OFFIMO v7 — installation (3 actions)

1. **Base de données** : Supabase > SQL Editor > New query > coller TOUT le fichier
   `supabase/migrations/004_regles_offimo.sql` > Run. (Message « Success » attendu.)
2. **Fonction serveur « game »** : Supabase > Edge Functions > Deploy a new function > nom exact `game`
   > coller `supabase/functions/game/index.ts` > Deploy. (Laisser « Verify JWT » activé.)
3. **Application** : remplacer le dossier `lib/` par celui de ce paquet, pousser sur GitHub, attendre le build.

Devenir administrateur (pour valider les retraits dans l'app), SQL Editor :
`update public.profiles set is_admin = true where lower(username) = lower('VOTRE_NOM');`

Réglages modifiables à tout moment (SQL Editor, table app_settings) :
`update public.app_settings set value = 2900 where key = 'fc_per_usd';`  (taux FC par $)
`update public.app_settings set value = 0.10 where key = 'house_rate';`  (commission duels, 0.10 = 10 %)
