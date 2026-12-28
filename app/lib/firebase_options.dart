import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Default [FirebaseOptions] for use with your Firebase apps.
///
/// Generated for CivicConnect project: civiccoonect.
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for ios.',
        );
      case TargetPlatform.macOS:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for macos.',
        );
      case TargetPlatform.windows:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for windows.',
        );
      case TargetPlatform.linux:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for linux.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyB7FLS8cKnj6MFafGRkf3NgeWRmsb68SAE',
    appId: '1:105675815790:web:4de30ba4007dc8ab769f7f',
    messagingSenderId: '105675815790',
    projectId: 'civiccoonect',
    authDomain: 'civiccoonect.firebaseapp.com',
    storageBucket: 'civiccoonect.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyB7FLS8cKnj6MFafGRkf3NgeWRmsb68SAE',
    appId: '1:105675815790:android:4de30ba4007dc8ab769f7f',
    messagingSenderId: '105675815790',
    projectId: 'civiccoonect',
    storageBucket: 'civiccoonect.firebasestorage.app',
  );
}
