// Android options built from StreetCareAndroid/app/google-services.json
// (Firebase app entry of com.app.bmeapplication1, project streetcare-d0f33; the Flutter app id is com.app.streetcare).
// For iOS, or to regenerate: flutterfire configure --project=streetcare-d0f33
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

class DefaultFirebaseOptions {
  const DefaultFirebaseOptions._();

  /// Web OAuth client: Google Sign-In on Android needs it to return an idToken.
  static const googleServerClientId = '223295299587-dinnroh9j2lb858kphbgb96f8t6j0eq2.apps.googleusercontent.com';

  static FirebaseOptions get currentPlatform {
    if (defaultTargetPlatform == TargetPlatform.android) return android;
    throw UnsupportedError(
      'Firebase is not configured for this platform. Run: flutterfire configure --project=streetcare-d0f33',
    );
  }

  static const android = FirebaseOptions(
    apiKey: 'AIzaSyAks74I8tEpWur2Zypv1k4DUkRsTMdDXwI',
    appId: '1:223295299587:android:095ef395124884d5a5ee36',
    messagingSenderId: '223295299587',
    projectId: 'streetcare-d0f33',
    storageBucket: 'streetcare-d0f33.appspot.com',
  );
}
