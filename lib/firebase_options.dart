import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android: return android;
      case TargetPlatform.iOS:     return ios;
      default:                     return android;
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey:            'AIzaSyBdp0iXFlloKGIiVO7HiL-_a6ZGPlZcC00',
    appId:             '1:1084959312470:android:52991f3ec8ede4b02049f7',
    messagingSenderId: '1084959312470',
    projectId:         'brewy-pos',
    storageBucket:     'brewy-pos.firebasestorage.app',
  );

  // iOS belum didaftarkan - isi nanti kalau butuh
  static const FirebaseOptions ios = FirebaseOptions(
    apiKey:            'AIzaSyBdp0iXFlloKGIiVO7HiL-_a6ZGPlZcC00',
    appId:             '1:1084959312470:android:52991f3ec8ede4b02049f7',
    messagingSenderId: '1084959312470',
    projectId:         'brewy-pos',
    storageBucket:     'brewy-pos.firebasestorage.app',
    iosBundleId:       'com.example.brewy',
  );

  static const FirebaseOptions web = FirebaseOptions(
    apiKey:            'AIzaSyCuBrt4TcqJXrGpgEyS_LZIviDFKu3dYYA',
    appId:             '1:1084959312470:web:57c98bfc26f267672049f7',
    messagingSenderId: '1084959312470',
    projectId:         'brewy-pos',
    storageBucket:     'brewy-pos.firebasestorage.app',
    authDomain:        'brewy-pos.firebaseapp.com',
  );
}
