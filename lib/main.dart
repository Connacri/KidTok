import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'kid_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: const String.fromEnvironment('SUPABASE_URL'),
    publishableKey: const String.fromEnvironment('SUPABASE_ANON_KEY'),
  );
  // L'application a pu être tuée dans l'espace parent : on repart déconnecté.
  try {
    await Supabase.instance.client.auth.signOut();
  } catch (_) {
    // Hors connexion : la session locale est déjà effacée.
  }
  runApp(MaterialApp(
    title: 'KidTok',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      colorSchemeSeed: const Color(0xFF3D35C8),
      scaffoldBackgroundColor: const Color(0xFFF2F6FF),
    ),
    home: const KidPage(),
  ));
}
