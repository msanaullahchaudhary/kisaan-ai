// =====================================================================
// home_screen.dart
// PURPOSE: The first screen.
//
// Layout, top to bottom:
//   - Green header with a greeting ("Assalam-o-Alaikum, <name>")
//   - Big "Check a leaf" card with two buttons: camera and gallery
//     (quick scan, see scan_flow.dart)
//   - "Check 3 leaves" (more reliable) and "Try with sample photos"
//   - Six tiles: My plants, Past scans, Ask Kisaan bot, Fertilizer,
//     Spray diary, Weather risk
//   - Photo tip
// Top bar: language switch (Urdu / English), large text, account button.
// =====================================================================
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_state.dart';
import 'auth.dart';
import 'chat_screen.dart';
import 'demo_screen.dart';
import 'fertilizer_screen.dart';
import 'history_screen.dart';
import 'plants_screen.dart';
import 'scan_flow.dart';
import 'sign_in_screen.dart';
import 'spray_screen.dart';
import 'strings.dart';
import 'theme.dart';
import 'weather_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String farmerName = ''; // shown in the greeting

  @override
  void initState() {
    super.initState();
    _loadName();
  }

  Future<void> _loadName() async {
    final profile = await loadProfile();
    setState(() => farmerName = profile.name);
  }

  // Switch Urdu <-> English and remember the choice for next time
  Future<void> _switchLanguage() async {
    language.value = language.value == 'ur' ? 'en' : 'ur';
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('lang', language.value);
    setState(() {});
  }

  // Large text on / off, remembered for next time
  Future<void> _switchTextSize() async {
    largeText.value = !largeText.value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('largeText', largeText.value);
    setState(() {}); // update the icon
  }

  // Account button: show who is signed in, with a "Sign out" choice
  Future<void> _account() async {
    final lang = language.value;
    final profile = await loadProfile();
    final email = currentEmail();
    if (!mounted) return;
    final out = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(tr('account', lang)),
        content: Text(
          email != null
              ? '${tr('signedInAs', lang)} $email\n${profile.name}  ${profile.phone}'
              : '${tr('guestUser', lang)}\n${profile.name}  ${profile.phone}',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text(tr('cancel', lang))),
          TextButton(onPressed: () => Navigator.pop(dialogContext, true), child: Text(tr('signOut', lang))),
        ],
      ),
    );
    if (out != true) return;
    await signOut();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const SignInScreen()),
      (route) => false,
    );
  }

  // Open another screen
  void _open(Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    final lang = language.value;
    final greeting = farmerName.isEmpty ? tr('hello', lang) : '${tr('hello', lang)}, $farmerName';

    return Scaffold(
      appBar: AppBar(
        title: Text(tr('title', lang)),
        actions: [
          TextButton(
            onPressed: _switchLanguage,
            child: Text(tr('language', lang), style: const TextStyle(color: Colors.white, fontSize: 16)),
          ),
          IconButton(
            tooltip: tr('largeText', lang),
            onPressed: _switchTextSize,
            icon: Icon(largeText.value ? Icons.text_decrease : Icons.text_increase),
          ),
          IconButton(onPressed: _account, icon: const Icon(Icons.account_circle)),
        ],
      ),
      body: ListView(
        children: [
          // 1. Green header with the greeting
          GreenHeader(title: greeting, subtitle: tr('subtitle', lang)),

          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 2. The main "Check a leaf" card
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(children: [
                          const Icon(Icons.center_focus_strong, color: KisaanColors.green, size: 28),
                          const SizedBox(width: 8),
                          Text(tr('checkLeaf', lang), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                        ]),
                        const SizedBox(height: 4),
                        Text(tr('checkLeafSub', lang), style: TextStyle(color: Colors.grey.shade700)),
                        const SizedBox(height: 14),
                        FilledButton.icon(
                          onPressed: () => scanLeaf(context, ImageSource.camera),
                          icon: const Icon(Icons.photo_camera, size: 28),
                          label: Text(tr('camera', lang)),
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          onPressed: () => scanLeaf(context, ImageSource.gallery),
                          icon: const Icon(Icons.photo_library),
                          label: Text(tr('gallery', lang)),
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          onPressed: () => scanSeveral(context),
                          icon: const Icon(Icons.burst_mode),
                          label: Text(tr('threeLeaves', lang)),
                        ),
                        TextButton.icon(
                          onPressed: () => _open(const DemoScreen()),
                          icon: const Icon(Icons.collections),
                          label: Text(tr('samples', lang)),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),

                // 3. Four feature tiles in a 2 x 2 grid
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,                               // fit inside the list
                  physics: const NeverScrollableScrollPhysics(), // the list scrolls, not the grid
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 1.25,
                  children: [
                    _tile(Icons.local_florist, tr('myPlants', lang), Colors.green, () => _open(const PlantsScreen())),
                    _tile(Icons.history, tr('history', lang), Colors.blue, () => _open(const HistoryScreen())),
                    _tile(Icons.chat_bubble, tr('askBot', lang), Colors.deepOrange, () => _open(const ChatScreen())),
                    _tile(Icons.calculate, tr('fertilizer', lang), KisaanColors.soil, () => _open(const FertilizerScreen())),
                    _tile(Icons.sanitizer, tr('sprayDiary', lang), Colors.purple, () => _open(const SprayScreen())),
                    _tile(Icons.cloud, tr('weatherRisk', lang), Colors.teal, () => _open(const WeatherScreen())),
                  ],
                ),
                const SizedBox(height: 8),

                // 4. Photo tip
                Card(
                  color: const Color(0xFFFFF8E1), // light yellow
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(children: [
                      const Icon(Icons.lightbulb, color: KisaanColors.sun),
                      const SizedBox(width: 10),
                      Expanded(child: Text(tr('tip', lang))),
                    ]),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // One feature tile: coloured circle with an icon, and the name under it
  Widget _tile(IconData icon, String text, Color colour, VoidCallback onTap) {
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias, // so the tap ripple stays inside the rounded card
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: colour.withValues(alpha: 0.15),
                child: Icon(icon, color: colour, size: 30),
              ),
              const SizedBox(height: 10),
              Text(text, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ),
    );
  }
}
