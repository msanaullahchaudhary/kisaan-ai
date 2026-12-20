// =====================================================================
// language_screen.dart
// PURPOSE: The very first screen, shown once when the app is installed:
//          "Choose your language" with two big buttons, اردو and English.
//
// The choice is saved, and from then on every screen uses it:
//   - Urdu    -> Urdu text, right-to-left layout
//   - English -> English text, left-to-right layout
// After choosing, the farmer goes to the sign-in screen.
// The language can still be changed later from the Home screen.
// =====================================================================
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_state.dart';
import 'sign_in_screen.dart';
import 'theme.dart';

class LanguageScreen extends StatelessWidget {
  const LanguageScreen({super.key});

  // Save the language, switch the whole app to it, then open sign-in
  Future<void> _choose(BuildContext context, String lang) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('lang', lang);
    language.value = lang; // the app redraws in this language and direction
    if (!context.mounted) return;
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const SignInScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: KisaanColors.green,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Logo
              const CircleAvatar(
                radius: 48,
                backgroundColor: Colors.white,
                child: Icon(Icons.eco, size: 56, color: KisaanColors.green),
              ),
              const SizedBox(height: 16),
              const Text('Kisaan AI  ·  کسان اے آئی',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
              const SizedBox(height: 32),
              // The question is shown in BOTH languages, because we do not know yet
              const Text('اپنی زبان منتخب کریں',
                  textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontSize: 20)),
              const Text('Choose your language',
                  textAlign: TextAlign.center, style: TextStyle(color: Colors.white70, fontSize: 18)),
              const SizedBox(height: 28),
              _languageButton(context, 'اردو', 'ur'),
              const SizedBox(height: 14),
              _languageButton(context, 'English', 'en'),
            ],
          ),
        ),
      ),
    );
  }

  // One big white button
  Widget _languageButton(BuildContext context, String text, String lang) {
    return FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: KisaanColors.green,
        minimumSize: const Size.fromHeight(64),
      ),
      onPressed: () => _choose(context, lang),
      child: Text(text, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
    );
  }
}
