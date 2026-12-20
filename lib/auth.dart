// =====================================================================
// auth.dart
// PURPOSE: Farmer accounts (sign in, create account, forgot password)
//          and the farmer's profile (name and phone number).
//
// Online accounts use Firebase Authentication with EMAIL + PASSWORD.
//   - Email sign-in is free on Firebase.
//   - Phone OTP was left for later: it needs Firebase's paid plan.
//   - "Forgot password" sends a reset link to the farmer's email.
//
// Firebase needs a project (file firebase_options.dart). Until that file
// has real keys, the app still works: the farmer can type a name and
// phone number, which are saved on this phone only ("offline profile").
// Scanning never needs an account.
//
// The name and phone are saved with shared_preferences so they can be
// printed on the PDF progress report.
// =====================================================================
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'firebase_options.dart';

// true when Firebase started correctly (real keys + this works)
bool authReady = false;

// Called once in main.dart
Future<void> initAuth() async {
  final options = DefaultFirebaseOptions.currentPlatform;
  // The placeholder file has "PASTE" in its keys: skip Firebase then
  if (options.apiKey.contains('PASTE')) return;
  try {
    await Firebase.initializeApp(options: options);
    authReady = true;
  } catch (_) {
    authReady = false; // keep working without online accounts
  }
}

// The email of the signed-in farmer, or null
String? currentEmail() {
  if (!authReady) return null;
  return FirebaseAuth.instance.currentUser?.email;
}

// ----- online account actions. Each returns null if it worked, -----
// ----- or a short error message to show on the screen.          -----

Future<String?> signIn(String email, String password) async {
  try {
    await FirebaseAuth.instance.signInWithEmailAndPassword(email: email, password: password);
    return null;
  } on FirebaseAuthException catch (e) {
    return e.message ?? e.code;
  }
}

Future<String?> register(String email, String password) async {
  try {
    await FirebaseAuth.instance.createUserWithEmailAndPassword(email: email, password: password);
    return null;
  } on FirebaseAuthException catch (e) {
    return e.message ?? e.code;
  }
}

Future<String?> resetPassword(String email) async {
  try {
    await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
    return null;
  } on FirebaseAuthException catch (e) {
    return e.message ?? e.code;
  }
}

Future<void> signOut() async {
  if (authReady) await FirebaseAuth.instance.signOut();
  final prefs = await SharedPreferences.getInstance();
  await prefs.setBool('welcomeDone', false); // show the welcome screen again
}

// ----- profile saved on the phone -----

class Profile {
  final String name;
  final String phone;
  Profile(this.name, this.phone);
}

Future<Profile> loadProfile() async {
  final prefs = await SharedPreferences.getInstance();
  return Profile(prefs.getString('name') ?? '', prefs.getString('phone') ?? '');
}

Future<void> saveProfile(String name, String phone) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString('name', name);
  await prefs.setString('phone', phone);
  await prefs.setBool('welcomeDone', true); // do not show the welcome screen again
}

// Has the farmer already passed the welcome / sign-in screen?
Future<bool> welcomeDone() async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getBool('welcomeDone') ?? false;
}
