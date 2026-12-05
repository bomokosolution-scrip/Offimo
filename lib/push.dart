import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import 'state.dart';

/// Notifications push (Firebase Cloud Messaging). Toute erreur est ignorée : l'appli fonctionne sans.
class Push {
  static bool _ok = false;
  static String? _token;

  static Future<void> init() async {
    if (kIsWeb) return;
    try {
      await Firebase.initializeApp(
        options: const FirebaseOptions(
          apiKey: 'AIzaSyB90jx-Uq3jB83iWOCGBzflaQsVxW5cEGg',
          appId: '1:417010467536:android:72a5354eab09e91c8394d5',
          messagingSenderId: '417010467536',
          projectId: 'offimo-d674c',
          storageBucket: 'offimo-d674c.firebasestorage.app',
        ),
      );
      _ok = true;
      FirebaseMessaging.instance.onTokenRefresh.listen(_save);
      FirebaseMessaging.onMessage.listen((_) => appState.refresh());
    } catch (_) {}
  }

  /// À appeler une fois connecté : demande l'autorisation et enregistre le jeton du téléphone.
  static Future<void> register() async {
    if (!_ok || !Backend.signedIn) return;
    try {
      await FirebaseMessaging.instance.requestPermission();
      final t = await FirebaseMessaging.instance.getToken();
      if (t != null) await _save(t);
    } catch (_) {}
  }

  static Future<void> _save(String t) async {
    _token = t;
    if (!Backend.signedIn) return;
    try {
      await Backend.c.rpc('register_push_token', params: {'p_token': t});
    } catch (_) {}
  }

  /// À appeler avant la déconnexion.
  static Future<void> unregister() async {
    if (_token == null || !Backend.signedIn) return;
    try {
      await Backend.c.rpc('unregister_push_token', params: {'p_token': _token});
    } catch (_) {}
  }
}
