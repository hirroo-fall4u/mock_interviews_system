// File generated for Firebase project `ai-mock-interview-sys26`.
// ignore_for_file: type=lint
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Default [FirebaseOptions] for use with your Firebase apps.
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
      case TargetPlatform.macOS:
      case TargetPlatform.windows:
      case TargetPlatform.linux:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for this platform. '
          'Register the platform app in Firebase or run flutterfire configure.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyAFDsaTmUybkevy9lXYw6pM3sxJswKZfPE',
    appId: '1:369420045288:web:455ba17883473d5958725d',
    messagingSenderId: '369420045288',
    projectId: 'ai-mock-interview-sys26',
    authDomain: 'ai-mock-interview-sys26.firebaseapp.com',
    storageBucket: 'ai-mock-interview-sys26.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyC2gZdKU4gx30OYVgw9dTFRdy-LWQu-DgE',
    appId: '1:369420045288:android:e5deb6b791b3f4e858725d',
    messagingSenderId: '369420045288',
    projectId: 'ai-mock-interview-sys26',
    storageBucket: 'ai-mock-interview-sys26.firebasestorage.app',
  );
}
