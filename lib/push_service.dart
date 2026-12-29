import 'dart:async';
import 'dart:developer' as developer;

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

import 'firebase_options.dart';

/// Sujet FCM auquel chaque appareil s'abonne pour recevoir les annonces.
const pushTopic = 'new_videos';

/// Point d'entrée des messages reçus quand l'application est en arrière-plan.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
}

/// Centralise Firebase Cloud Messaging : permission, token, abonnement au
/// sujet, messages au premier plan et ouvertures de notification.
class PushService {
  PushService._();
  static final PushService instance = PushService._();

  final _foreground = StreamController<RemoteMessage>.broadcast();
  final _opened = StreamController<RemoteMessage>.broadcast();
  final _registrations = StreamController<String>.broadcast();

  RemoteMessage? _initialMessage;
  String? _registrationId;
  bool _started = false;

  Stream<RemoteMessage> get foregroundMessages => _foreground.stream;
  Stream<RemoteMessage> get openedNotifications => _opened.stream;
  Stream<String> get registrationChanges => _registrations.stream;

  /// Identifiant Firebase Installation (FID) de l'appareil pour l'envoi ciblé.
  String? get registrationId => _registrationId;

  /// Message qui a lancé l'application, à consommer une seule fois.
  RemoteMessage? takeInitialMessage() {
    final message = _initialMessage;
    _initialMessage = null;
    return message;
  }

  Future<void> start() async {
    if (_started) return;
    _started = true;
    // Les notifications push mobiles (FCM + sujets) ne sont pas activées sur
    // le web pour l'instant.
    if (kIsWeb) return;
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
      final messaging = FirebaseMessaging.instance;

      final settings = await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      if (settings.authorizationStatus == AuthorizationStatus.denied) {
        developer.log('Notifications refusées', name: 'PushService');
        return;
      }

      // Le premier plan est affiché par l'interface (foregroundMessages)
      // pour éviter une double notification sur iOS.
      await messaging.setForegroundNotificationPresentationOptions(
        alert: false,
        badge: false,
        sound: false,
      );

      messaging.onRegistered.listen(_updateRegistration);
      try {
        await messaging.register();
      } catch (error, stack) {
        developer.log('Enregistrement FCM impossible',
            name: 'PushService', error: error, stackTrace: stack);
      }
      try {
        await messaging.subscribeToTopic(pushTopic);
      } catch (error, stack) {
        developer.log('Abonnement au sujet FCM impossible',
            name: 'PushService', error: error, stackTrace: stack);
      }

      FirebaseMessaging.onMessage.listen(_foreground.add);
      FirebaseMessaging.onMessageOpenedApp.listen(_opened.add);
      _initialMessage = await messaging.getInitialMessage();
    } catch (error, stack) {
      developer.log('Initialisation FCM impossible',
          name: 'PushService', error: error, stackTrace: stack);
    }
  }

  void _updateRegistration(String id) {
    if (id.isEmpty || id == _registrationId) return;
    _registrationId = id;
    if (!_registrations.isClosed) _registrations.add(id);
  }

  Future<void> dispose() async {
    await _foreground.close();
    await _opened.close();
    await _registrations.close();
  }
}
