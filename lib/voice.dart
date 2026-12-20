// =====================================================================
// voice.dart
// PURPOSE: Read the result and the advice out loud, in Urdu or English.
//          Helpful for farmers who find reading hard.
//
// We use the phone's own text-to-speech engine (package flutter_tts),
// so it works offline. Many phones have Urdu ("ur-PK"); if a phone does
// not, speak() returns false and the screen tells the farmer how to add
// the Urdu voice (Google "Speech Services" app -> install Urdu).
// =====================================================================
import 'package:flutter_tts/flutter_tts.dart';

final FlutterTts _tts = FlutterTts();

// Speak the text. Returns false if the language is not on this phone.
Future<bool> speak(String text, String lang) async {
  final code = lang == 'ur' ? 'ur-PK' : 'en-US';

  // Step 1: check the phone has this language
  final available = await _tts.isLanguageAvailable(code);
  if (available != true) return false;

  // Step 2: set language and a slightly slow speed (easier to follow)
  await _tts.setLanguage(code);
  await _tts.setSpeechRate(0.45);

  // Step 3: stop anything still playing, then speak
  await _tts.stop();
  await _tts.speak(text);
  return true;
}

// Stop speaking (for example when the farmer leaves the screen)
Future<void> stopSpeaking() async {
  await _tts.stop();
}
