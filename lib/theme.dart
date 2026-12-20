// =====================================================================
// theme.dart
// PURPOSE: The app's look in ONE place: colours, button shapes, cards,
//          text boxes. Every screen uses this theme automatically, so
//          changing a colour here changes it everywhere.
//
// Style: "green farm" - deep leaf green, light green backgrounds,
//        white rounded cards and big, easy-to-tap buttons.
// =====================================================================
import 'package:flutter/material.dart';

// Main colours of the app
class KisaanColors {
  static const Color green = Color(0xFF2E7D32);      // main leaf green
  static const Color darkGreen = Color(0xFF1B5E20);  // headers
  static const Color lightGreen = Color(0xFFE8F5E9); // page background
  static const Color soil = Color(0xFF8D6E63);       // brown accent
  static const Color sun = Color(0xFFFFB300);        // yellow accent
}

ThemeData kisaanTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: KisaanColors.green,
    primary: KisaanColors.green,
    secondary: KisaanColors.sun,
    surface: Colors.white,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: KisaanColors.lightGreen,

    // Green top bar with white text
    appBarTheme: const AppBarTheme(
      backgroundColor: KisaanColors.green,
      foregroundColor: Colors.white,
      centerTitle: true,
      elevation: 0,
      titleTextStyle: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
    ),

    // White cards with rounded corners and a soft shadow
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 2,
      margin: const EdgeInsets.symmetric(vertical: 6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),

    // Big rounded green buttons
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: KisaanColors.green,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: KisaanColors.green,
        minimumSize: const Size.fromHeight(50),
        side: const BorderSide(color: KisaanColors.green, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontSize: 17),
      ),
    ),

    // Rounded white text boxes
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.green.shade200),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: KisaanColors.green, width: 2),
      ),
    ),

    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: KisaanColors.green,
      foregroundColor: Colors.white,
    ),
  );
}

// A green box with a title at the top of a screen (used on Home and
// the sign-in screen). Rounded at the bottom like a leaf.
class GreenHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;

  const GreenHeader({super.key, required this.title, required this.subtitle, this.icon = Icons.eco});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [KisaanColors.green, KisaanColors.darkGreen],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
      ),
      child: Row(
        children: [
          // White circle with the leaf icon
          Container(
            padding: const EdgeInsets.all(12),
            decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
            child: Icon(icon, color: KisaanColors.green, size: 36),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text(subtitle, style: const TextStyle(color: Colors.white70, fontSize: 15)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
