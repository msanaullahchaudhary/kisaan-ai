// =====================================================================
// main.dart
// PURPOSE: The starting point of the app.
//
// When the app opens:
//   1. Load the AI model (classifier.load)
//   2. Load the treatment advice (advice.json) and the bot's FAQ (faq.json)
//   3. Load the language the farmer chose last time (Urdu by default)
//   4. Start reminders (notifications) and accounts (Firebase, if set up)
//   5. First time: Language screen -> sign-in screen. Later: Home screen.
//
// How the whole app flows:
//   Home -> take / choose a photo -> photo quality check -> AI model
//   -> Result screen (heatmap, severity, advice, listen) -> saved in History
//   Home -> My plants -> a plant -> scan it again and again -> progress
//   chart, PDF report to share, check-up reminders
//   Home -> Ask Kisaan bot / Fertilizer calculator
// =====================================================================
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:shared_preferences/shared_preferences.dart';

import 'app_state.dart';
import 'auth.dart';
import 'home_screen.dart';
import 'language_screen.dart';
import 'reminders.dart';
import 'sign_in_screen.dart';
import 'theme.dart';

Future<void> main() async {
  // Needed before we can use files or plugins inside main()
  WidgetsFlutterBinding.ensureInitialized();

  // Step 1: load the AI model from the app's files
  await classifier.load();

  // Step 2: load the treatment advice and the chatbot questions
  advice = jsonDecode(await rootBundle.loadString('assets/advice.json'));
  faq = jsonDecode(await rootBundle.loadString('assets/faq.json'));

  // Step 3: read the saved language. If none is saved yet, this is the
  // first time the app opens: we will ask with the Language screen.
  final prefs = await SharedPreferences.getInstance();
  final savedLang = prefs.getString('lang');
  language.value = savedLang ?? 'ur';
  largeText.value = prefs.getBool('largeText') ?? false;

  // Step 4: reminders and accounts
  await initReminders();
  await initAuth();

  // Step 5: which screen comes first
  //   no language chosen yet -> Language screen (then sign-in)
  //   not signed in yet      -> Sign-in screen
  //   otherwise              -> Home screen
  final seenWelcome = await welcomeDone();
  Widget first = const HomeScreen();
  if (savedLang == null) {
    first = const LanguageScreen();
  } else if (!seenWelcome) {
    first = const SignInScreen();
  }
  runApp(KisaanApp(firstScreen: first));
}

// The app itself: colours, text direction and the first screen.
class KisaanApp extends StatelessWidget {
  final Widget firstScreen;

  const KisaanApp({super.key, required this.firstScreen});

  @override
  Widget build(BuildContext context) {
    // Rebuild the whole app whenever the language or text size changes
    return ListenableBuilder(
      listenable: Listenable.merge([language, largeText]),
      builder: (context, _) {
        final lang = language.value;
        return MaterialApp(
          title: 'Kisaan AI',
          debugShowCheckedModeBanner: false, // hide the "DEBUG" ribbon
          theme: kisaanTheme(), // green farm look (theme.dart)
          // Urdu is written right-to-left, English left-to-right
          // and large text mode makes every text 25% bigger
          builder: (context, child) {
            return MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(largeText.value ? 1.25 : 1.0),
              ),
              child: Directionality(
                textDirection: lang == 'ur' ? TextDirection.rtl : TextDirection.ltr,
                child: child!,
              ),
            );
          },
          home: firstScreen,
        );
      },
    );
  }
}
