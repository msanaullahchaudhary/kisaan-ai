// =====================================================================
// demo_screen.dart
// PURPOSE: "Try with sample photos" (demo mode).
//
// A grid of leaf photos that come with the app, one for each class.
// Tapping a photo runs the real AI model on it and opens the normal
// Result screen. Useful for showing the app when there is no real leaf
// at hand, or when the light or camera is bad (for example in the viva).
// Sample results are NOT saved in the history.
//
// The photos are in assets/demo/ and come from the public PlantVillage
// dataset.
// =====================================================================
import 'package:flutter/material.dart';

import 'app_state.dart';
import 'scan_flow.dart';
import 'strings.dart';

// The sample photos (one per class)
const List<String> samplePhotos = [
  'assets/demo/sample_1.jpg',
  'assets/demo/sample_2.jpg',
  'assets/demo/sample_3.jpg',
  'assets/demo/sample_4.jpg',
  'assets/demo/sample_5.jpg',
  'assets/demo/sample_6.jpg',
  'assets/demo/sample_7.jpg',
  'assets/demo/sample_8.jpg',
];

class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final lang = language.value;
    return Scaffold(
      appBar: AppBar(title: Text(tr('samples', lang))),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Text(tr('samplesHelp', lang)),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            children: [
              for (final path in samplePhotos)
                GestureDetector(
                  onTap: () => scanSample(context, path),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.asset(path, fit: BoxFit.cover),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(tr('exampleCredit', lang), style: const TextStyle(fontSize: 11, color: Colors.black54)),
        ],
      ),
    );
  }
}
