// Firebase settings for the same project the web app uses (tenders-8a156).
// These are public client identifiers, not secrets - access is controlled by Firestore security rules.
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    {
      switch (defaultTargetPlatform) {
        case TargetPlatform.android:
          return android;
        case TargetPlatform.iOS:
          return ios;
        default:
          break;
      }
    }
    throw UnsupportedError(
      'Tender Mitra supports Android, iOS and (for testing) the web.',
    );
  }

  /// TEMPORARY, for testing in a browser only: the web app's API key with the Android app id.
  /// Replace with a real Firebase "Web app" config (Project settings > Add app > Web) before relying on it.
  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyDetSRqJKZZm4AD__OE6oQiwAFC643vloM',
    appId: '1:682697928036:android:201393de34c3676b4ede71',
    messagingSenderId: '682697928036',
    projectId: 'tenders-8a156',
    authDomain: 'tenders-8a156.firebaseapp.com',
    storageBucket: 'tenders-8a156.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyAL6-PWr7D5bCVjWbvt1qN47iw4rR5w7ng',
    appId: '1:682697928036:android:201393de34c3676b4ede71',
    messagingSenderId: '682697928036',
    projectId: 'tenders-8a156',
    storageBucket: 'tenders-8a156.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyBrWpENPVt8tW3azE1IwvWSbuc9O8fYQRU',
    appId: '1:682697928036:ios:2472bb0c3ec5a6964ede71',
    messagingSenderId: '682697928036',
    projectId: 'tenders-8a156',
    storageBucket: 'tenders-8a156.firebasestorage.app',
    iosBundleId: 'com.tendermitra.app',
  );
}
