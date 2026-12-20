// =====================================================================
// app_state.dart
// PURPOSE: Things that every screen needs to share.
//
//   classifier -> the AI model (loaded once when the app starts)
//   advice     -> the treatment text for each disease (from advice.json)
//   language   -> 'ur' for Urdu or 'en' for English
//   faq        -> questions and answers for the Kisaan bot (from faq.json)
//   largeText  -> true when the farmer wants bigger text
//
// "ValueNotifier" means: when the value changes, the screens that listen
// to it are redrawn automatically. We use it so the whole app switches
// language as soon as the farmer taps the language button.
// =====================================================================
import 'package:flutter/material.dart';

import 'classifier.dart';

// The AI model. Created here, loaded in main.dart.
final Classifier classifier = Classifier();

// Advice for every disease, read from assets/advice.json in main.dart.
// Shape: advice['Early_blight']['ur'] -> {name, about, symptoms, treatment, prevention}
Map<String, dynamic> advice = {};

// Questions and answers for the chatbot, read from assets/faq.json in main.dart
List<dynamic> faq = [];

// Large text mode (for farmers with weak eyesight), switched on the Home screen
final ValueNotifier<bool> largeText = ValueNotifier<bool>(false);

// The current language. The app opens in Urdu.
final ValueNotifier<String> language = ValueNotifier<String>('ur');
