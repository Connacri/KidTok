# KidTok

1. Supabase : exécuter `supabase/schema.sql`, désactiver les inscriptions (Authentication > Sign In / Providers),
   créer votre utilisateur, puis l'ajouter à `admins` (dernière ligne du script).
2. `flutter create . --platforms=android,ios,web`
3. `flutter run --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...`

Admin : appui long sur le cadenas. La session est fermée en quittant l'espace parent.
Liens acceptés : liens TikTok (vt.tiktok.com ou tiktok.com/@.../video/...), lus par le lecteur officiel.
Base déjà créée : exécuter `supabase/migration_tiktok.sql`.
Import d'une playlist (service tiers non officiel apidirect.io, clé à créer sur leur site) :
`supabase secrets set APIDIRECT_KEY=...` puis `supabase functions deploy playlist`.
Pour garder l'enfant dans l'application : épinglage d'écran Android ou Accès guidé iOS.

## Firebase et notifications push

- Projet Firebase : `kidtok-f8804` (applications Web, Android et iOS `com.example.kidtok`).
- Configuration : `lib/firebase_options.dart`, `android/app/google-services.json`, `ios/Runner/GoogleService-Info.plist`.
- FCM : les appareils mobiles s'abonnent au sujet `new_videos` ; une notification peut fournir
  `data.video_id` pour ouvrir directement l'épisode correspondant.
- Les notifications push ne sont pas activées sur la version web.

## Version web

- Site Firebase Hosting : https://kidtok2027.web.app (site `kidtok2027`, dossier `build/web`).
- En local : `flutter run -d chrome --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...`
- Le lecteur TikTok web utilise un iframe intégré (`lib/tiktok_player_web.dart`) car `webview_flutter`
  n'est pas disponible sur le web ; le lecteur mobile reste dans `lib/tiktok_player_mobile.dart`.
- Déploiement : la CI GitHub Actions (`.github/workflows/ci.yml`) analyse, teste, construit la version
  web et la déploie sur `main`. Secrets GitHub requis : `SUPABASE_URL`, `SUPABASE_ANON_KEY` et
  `FIREBASE_SERVICE_ACCOUNT_KIDTOK_F8804`.
