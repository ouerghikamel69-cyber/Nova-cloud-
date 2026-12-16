import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Firebase is currently configured for the registered NOVA Android app.
/// Other platforms remain buildable, but need their own Firebase app options.
class NovaFirebaseBootstrap {
  static bool ready = false;
  static String? message;

  static Future<void> initialize() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      message = 'تسجيل NOVA عبر Firebase مفعّل حالياً على Android فقط. يلزم تسجيل تطبيق مستقل وإعداد Firebase لكل منصة أخرى.';
      return;
    }
    try {
      await Firebase.initializeApp(
        options: const FirebaseOptions(
          apiKey: 'AIzaSyA9l33AdeFlQH2yZlxlLCvGVNl5a5El-i0',
          appId: '1:808661885346:android:220e0287c62d6f1bea92fb',
          messagingSenderId: '808661885346',
          projectId: 'nova-super-app-39f7f',
          storageBucket: 'nova-super-app-39f7f.firebasestorage.app',
        ),
      );
      ready = true;
      message = null;
    } catch (_) {
      ready = false;
      message = 'تعذر تهيئة Firebase. تحقق من إعدادات التطبيق في Firebase Console.';
    }
  }
}
