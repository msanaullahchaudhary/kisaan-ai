// =====================================================================
// sign_in_screen.dart
// PURPOSE: The welcome screen shown the first time the app opens
//          (and from the account button on the Home screen).
//
// The farmer can:
//   - Create an account: name, phone, email, password
//   - Sign in with email and password
//   - "Forgot password?" -> a reset link is sent to the email
//   - Continue without an account (scanning always works)
//
// If Firebase is not set up yet (see auth.dart), the screen only asks for
// name and phone and saves them on this phone.
// =====================================================================
import 'package:flutter/material.dart';

import 'app_state.dart';
import 'auth.dart';
import 'home_screen.dart';
import 'strings.dart';
import 'theme.dart';

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final nameBox = TextEditingController();
  final phoneBox = TextEditingController();
  final emailBox = TextEditingController();
  final passwordBox = TextEditingController();
  bool newUser = true;  // true = "Create account" form, false = "Sign in"
  bool busy = false;    // true while waiting for Firebase
  String? message;      // error or info text under the form

  @override
  void initState() {
    super.initState();
    _fill();
  }

  // Put the saved name and phone in the boxes (if any)
  Future<void> _fill() async {
    final profile = await loadProfile();
    setState(() {
      nameBox.text = profile.name;
      phoneBox.text = profile.phone;
    });
  }

  // Go to the Home screen and remove this screen from the back stack
  void _goHome() {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const HomeScreen()),
      (route) => false,
    );
  }

  // The main button: create account / sign in / save offline profile
  Future<void> _submit() async {
    final lang = language.value;
    final email = emailBox.text.trim();
    final password = passwordBox.text;

    // Without Firebase: just save name and phone on the phone
    if (!authReady) {
      await saveProfile(nameBox.text.trim(), phoneBox.text.trim());
      _goHome();
      return;
    }

    if (email.isEmpty || password.isEmpty) {
      setState(() => message = tr('needEmail', lang));
      return;
    }

    setState(() {
      busy = true;
      message = null;
    });
    final error = newUser ? await register(email, password) : await signIn(email, password);
    setState(() => busy = false);

    if (error != null) {
      setState(() => message = '$error\n${tr('needInternet', lang)}');
      return;
    }
    await saveProfile(nameBox.text.trim(), phoneBox.text.trim());
    _goHome();
  }

  // "Forgot password?": send a reset link to the typed email
  Future<void> _forgot() async {
    final lang = language.value;
    final email = emailBox.text.trim();
    if (email.isEmpty) {
      setState(() => message = tr('needEmail', lang));
      return;
    }
    final error = await resetPassword(email);
    setState(() => message = error ?? tr('resetSent', lang));
  }

  // "Continue without an account"
  Future<void> _guest() async {
    await saveProfile(nameBox.text.trim(), phoneBox.text.trim());
    _goHome();
  }

  @override
  Widget build(BuildContext context) {
    final lang = language.value;
    final showNameAndPhone = newUser || !authReady;

    return Scaffold(
      appBar: AppBar(title: Text(tr('welcome', lang))),
      body: ListView(
        children: [
          GreenHeader(title: tr('title', lang), subtitle: tr('subtitle', lang)),
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [

          // Note when online accounts are not set up
          if (!authReady)
            Card(child: Padding(padding: const EdgeInsets.all(12), child: Text(tr('offlineAuth', lang)))),

          // Name and phone (for new accounts and the offline profile)
          if (showNameAndPhone) ...[
            TextField(controller: nameBox, decoration: InputDecoration(labelText: tr('yourName', lang))),
            const SizedBox(height: 12),
            TextField(
              controller: phoneBox,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(labelText: tr('phone', lang), hintText: '03xx xxxxxxx'),
            ),
            const SizedBox(height: 12),
          ],

          // Email and password (only when Firebase is set up)
          if (authReady) ...[
            TextField(
              controller: emailBox,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(labelText: tr('email', lang)),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: passwordBox,
              obscureText: true, // hide the password with dots
              decoration: InputDecoration(labelText: tr('password', lang)),
            ),
          ],

          const SizedBox(height: 16),
          if (message != null) Text(message!, style: const TextStyle(color: Colors.red)),
          const SizedBox(height: 8),

          // Main button
          FilledButton(
            onPressed: busy ? null : _submit,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: busy
                  ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
                  : Text(!authReady ? tr('save', lang) : (newUser ? tr('register', lang) : tr('signIn', lang)),
                      style: const TextStyle(fontSize: 18)),
            ),
          ),

          // Switch between "Create account" and "Sign in", and "Forgot password?"
          if (authReady) ...[
            TextButton(
              onPressed: () => setState(() {
                newUser = !newUser;
                message = null;
              }),
              child: Text(newUser ? tr('haveAccount', lang) : tr('newAccount', lang)),
            ),
            if (!newUser) TextButton(onPressed: _forgot, child: Text(tr('forgot', lang))),
          ],

          const Divider(height: 32),
          OutlinedButton(onPressed: _guest, child: Text(tr('guest', lang))),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
