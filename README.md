# KidTok

1. Supabase : exécuter `supabase/schema.sql`, désactiver les inscriptions (Authentication > Sign In / Providers),
   créer votre utilisateur, puis l'ajouter à `admins` (dernière ligne du script).
2. `flutter create . --platforms=android,ios`
3. Dans `android/app/src/main/AndroidManifest.xml`, avant `<application>` :
   `<uses-permission android:name="android.permission.INTERNET"/>`
4. `flutter run --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...`

Admin : appui long sur le cadenas. La session est fermée en quittant l'espace parent.
Liens acceptés : liens TikTok (vt.tiktok.com ou tiktok.com/@.../video/...), lus par le lecteur officiel.
Base déjà créée : exécuter `supabase/migration_tiktok.sql`.
Import d'une playlist (service tiers non officiel apidirect.io, clé à créer sur leur site) :
`supabase secrets set APIDIRECT_KEY=...` puis `supabase functions deploy playlist`.
Pour garder l'enfant dans l'application : épinglage d'écran Android ou Accès guidé iOS.
