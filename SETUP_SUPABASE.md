# Mise en service du backend OFFIMO (Supabase + Afrisend)

Tout se fait depuis le navigateur, sans ordinateur obligatoire.

## 1. Créer les tables et la sécurité
Supabase → projet **OFFIMO** → **SQL Editor** → New query → collez tout le contenu de
`supabase/migrations/001_init.sql` → **Run**.

## 2. Réglages d'authentification
Supabase → **Authentication → Providers → Email** : laissez « Confirm email » activé en production.
(Pour tester vite, vous pouvez le désactiver temporairement.)
⚠️ Le service e-mail intégré de Supabase est très limité en volume : avant le lancement,
configurez un SMTP personnalisé (Authentication → Emails → SMTP Settings).

## 3. Secrets des Edge Functions
Supabase → **Edge Functions → Secrets** → ajoutez :
| Nom | Valeur |
|---|---|
| `AFFRISEND_PUBLIC_KEY` | votre clé `pk_live_...` (reste côté serveur) |
| `AFFRISEND_SECRET_KEY` | votre clé secrète Afrisend (vérifie la signature des webhooks) |
| `AFFRISEND_MODE` | `sandbox` pour tester sans argent réel, puis `live` |

(`SUPABASE_URL`, `SUPABASE_ANON_KEY`, `SUPABASE_SERVICE_ROLE_KEY` sont fournis automatiquement.)

## 4. Déployer les 3 fonctions
Edge Functions → **Deploy a new function → Via Editor**. Pour chacune, collez le code du
dossier `supabase/functions/<nom>/index.ts` :
- `create-payment` (laisser « Verify JWT » activé)
- `affrisend-ipn` (**désactiver** « Verify JWT » : protégée par signature HMAC)
- `login` (**désactiver** « Verify JWT »)

URL du webhook, à déclarer dans votre tableau de bord Afrisend si demandé :
`https://<ID_PROJET>.supabase.co/functions/v1/affrisend-ipn`

## 5. Clés dans GitHub (pour compiler l'application)
GitHub → dépôt → Settings → Secrets and variables → Actions → New repository secret :
- `SUPABASE_URL` : Supabase → Project Settings → API → Project URL
- `SUPABASE_ANON_KEY` : la clé **anon / publishable** (publique par conception)

Ne mettez JAMAIS la clé `service_role` ni les clés Afrisend dans GitHub ou dans l'application.

## 6. Taux de commission d'affiliation
Par défaut 0 %. Table `app_settings` (Table Editor) : `gen1_rate`, `gen2_rate` (0.05 = 5 %),
et `min_withdrawal`.

## Notes
- Dépôt : l'app ouvre la page Afrisend ; le solde n'est crédité qu'à la réception du webhook
  `payment.success` signé, une seule fois (idempotent, montant vérifié).
- Retrait : le montant est réservé immédiatement et la demande passe en `pending` (table `withdrawals`).
  Vous la validez et la versez manuellement, puis passez son statut à `success`
  (ou `failed` + recréditez le solde `winnings_balance` si refus).
- Mot de passe oublié : l'e-mail est envoyé, mais la page de saisie du nouveau mot de passe
  (lien profond) reste à ajouter.
