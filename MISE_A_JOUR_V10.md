# OFFIMO v10 — panneau d'administration
1. Supabase > SQL Editor : coller et exécuter supabase/migrations/007_administration.sql
2. Créer vos comptes administrateurs (SQL Editor) :
   update public.profiles set admin_role='super', is_admin=true where lower(username)=lower('VOTRE_NOM');
   Rôles : super (tout) · finance (retraits, lecture) · support (blocage, messages, lancement du tournoi gratuit)
3. GitHub : remplacer lib/shell.dart ; ajouter le dossier docs/ (fichier index.html)
4. GitHub > Settings > Pages > Source : "Deploy from a branch", branche main, dossier /docs > Save.
   Le panneau sera à https://VOTRE-COMPTE.github.io/NOM-DU-DEPOT/
5. Supabase > Authentication > URL Configuration : ajouter cette adresse dans "Site URL"/"Redirect URLs".
Fonction serveur « game » : Supabase > Edge Functions > Deploy a new function > nom « game » > coller game-index.ts.
