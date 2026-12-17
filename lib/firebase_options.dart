// Firebase settings for this app (project: pathfinder-a0eca).
// Firebase console > Project settings > General > Your apps.
//   - Web app:     "pathfinder web"
//   - Android app: "pathfinder android" (package com.pathfinder.pathfinder)

import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    if (defaultTargetPlatform == TargetPlatform.android) return android;
    throw UnsupportedError('This app is set up for Android and Web only.');
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyDvYUf-XCRZEFqX5-YNQJDNGxNgbWIReek',
    appId: '1:250490266144:web:0bfb09b08d298038bfd245',
    messagingSenderId: '250490266144',
    projectId: 'pathfinder-a0eca',
    authDomain: 'pathfinder-a0eca.firebaseapp.com',
    storageBucket: 'pathfinder-a0eca.firebasestorage.app',
    measurementId: 'G-R1R30B7QTD',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBTiEHnfSi2DF1HnexsgwWVCO8Fmb_VoWQ',
    appId: '1:250490266144:android:06a2638cffcdba7abfd245',
    messagingSenderId: '250490266144',
    projectId: 'pathfinder-a0eca',
    storageBucket: 'pathfinder-a0eca.firebasestorage.app',
  );
}
