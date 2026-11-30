# OFFIMO — Mon bureau mobile

Flutter starter for `com.bomoki.offimo`.

## Included
- French welcome, login and signup UI with responsive layout and validation.
- OFFIMO logo asset included (source image supplied in conversation).
- Material 3 theme (ivory, navy, gold), Google Fonts, navigation-ready screens.
- GitHub Actions workflow for analyze, tests, APK and AAB builds.

## Important status
This is a **starter UI project**, not a production-ready money/gaming platform. Authentication buttons currently show an integration message. No real payment, wallet ledger, referral payout, matchmaking, tournament server, or game rules engine is connected.

Before launch, implement a trusted backend and server-side transaction ledger, secure authentication, anti-fraud controls, legal/regulatory review for real-money play, and payment provider integration. Never store API secrets in Flutter or commit them to GitHub; use backend secrets.

## Run locally
Install Flutter stable, then:

```bash
flutter pub get
flutter run
```

## Android package
Set the Android application ID to `com.bomoki.offimo` in `android/app/build.gradle` (or `build.gradle.kts`) after generating the platform folder:

```bash
flutter create . --platforms android
```

Then update `applicationId` / `namespace` to `com.bomoki.offimo` and configure launcher icons in all mipmap densities. The supplied logo is included as an asset; convert/crop it to square adaptive launcher icon assets before release.

## GitHub Actions
Push to `main` or `master`, or run the workflow manually under Actions. Build outputs are uploaded as workflow artifacts.


## Onboarding
L’application démarre maintenant sur un parcours d’accueil de 3 écrans, avec navigation animée, indicateur de progression, bouton « Passer » et accès à l’écran de bienvenue. Les illustrations sont dessinées en Flutter (pas d’images de stock).
