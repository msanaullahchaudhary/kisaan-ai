// =====================================================================
// firebase_options.dart
// PURPOSE: The keys that connect the app to its Firebase project.
//
// These are PLACEHOLDERS. While they contain "PASTE", the app skips
// Firebase and uses the offline profile instead (see auth.dart).
//
// To turn on online accounts:
//   1. Create a free Firebase project and enable Email/Password sign-in.
//   2. Run:  dart pub global activate flutterfire_cli
//            flutterfire configure
//      This REPLACES this file with the real keys. Nothing else changes.
// =====================================================================
import 'package:firebase_core/firebase_core.dart';

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform => android;

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'PASTE_API_KEY',
    appId: 'PASTE_APP_ID',
    messagingSenderId: 'PASTE_SENDER_ID',
    projectId: 'PASTE_PROJECT_ID',
  );
}
