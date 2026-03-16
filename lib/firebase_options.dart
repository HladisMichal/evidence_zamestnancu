// lib/firebase_options.dart
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    switch (defaultTargetPlatform) {
      case TargetPlatform.windows: return windows;
      default: throw UnsupportedError('DefaultFirebaseOptions are not supported for this platform.');
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyA-Kc7HWHR-If_IH3KMPY5tM0QZwBWJ4T8',
    appId: '1:503026908710:web:573c8480c801a9361270e7',
    messagingSenderId: '503026908710',
    projectId: 'evidence-zamestnancu-afb41',
    authDomain: 'evidence-zamestnancu-afb41.firebaseapp.com',
    storageBucket: 'evidence-zamestnancu-afb41.firebasestorage.app',
  );

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'AIzaSyA-Kc7HWHR-If_IH3KMPY5tM0QZwBWJ4T8',
    appId: '1:503026908710:web:573c8480c801a9361270e7',
    messagingSenderId: '503026908710',
    projectId: 'evidence-zamestnancu-afb41',
    storageBucket: 'evidence-zamestnancu-afb41.firebasestorage.app',
  );
}