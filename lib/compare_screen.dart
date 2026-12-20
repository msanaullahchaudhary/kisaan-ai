// =====================================================================
// compare_screen.dart
// PURPOSE: Help the farmer understand the result with PICTURES.
//
//   - Top: the farmer's own photo (as the model saw it)
//   - Below: two typical example photos of the disease
//   - "Look for these signs": the symptoms, so the farmer can check
//     whether their leaf shows the same signs
//   - A row of buttons for all diseases: the farmer can flip through the
//     other diseases' examples if they think the result is wrong
//
// Example photos are in assets/examples/<Label>_1.jpg and _2.jpg.
// They come from the public PlantVillage dataset (lab photos, chosen
// because the symptoms are easy to see).
// =====================================================================
import 'dart:typed_data';

import 'package:flutter/material.dart';

import 'app_state.dart';
import 'strings.dart';
import 'theme.dart';

class CompareScreen extends StatefulWidget {
  final Uint8List userPhoto; // the farmer's photo
  final String label;        // the disease the model found (shown first)

  const CompareScreen({super.key, required this.userPhoto, required this.label});

  @override
  State<CompareScreen> createState() => _CompareScreenState();
}

class _CompareScreenState extends State<CompareScreen> {
  late String shown; // the disease whose examples are on screen now

  @override
  void initState() {
    super.initState();
    // If the model was not sure, there is no disease yet: start with Early blight
    shown = advice.containsKey(widget.label) ? widget.label : advice.keys.first;
  }

  // Show a photo bigger when it is tapped
  void _zoom(Widget picture) {
    showDialog(
      context: context,
      builder: (dialogContext) => Dialog(
        child: InteractiveViewer(child: picture), // pinch to zoom
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = language.value;
    final info = advice[shown][lang];
    final symptoms = List<String>.from(info['symptoms']);

    return Scaffold(
      appBar: AppBar(title: Text(tr('compareTitle', lang))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // 1. The farmer's photo
          Text(tr('yourPhoto', lang), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          GestureDetector(
            onTap: () => _zoom(Image.memory(widget.userPhoto)),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.memory(widget.userPhoto, height: 220, fit: BoxFit.cover),
            ),
          ),
          const SizedBox(height: 16),

          // 2. Two example photos of the chosen disease, side by side
          Text('${tr('examplePhoto', lang)}: ${info['name']}',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Row(children: [
            Expanded(child: _example('assets/examples/${shown}_1.jpg')),
            const SizedBox(width: 8),
            Expanded(child: _example('assets/examples/${shown}_2.jpg')),
          ]),
          const SizedBox(height: 4),
          Text(tr('tapToZoom', lang), style: const TextStyle(fontSize: 12, color: Colors.black54)),

          // 3. Signs to look for
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    const Icon(Icons.search, color: KisaanColors.green),
                    const SizedBox(width: 8),
                    Text(tr('lookFor', lang), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
                  ]),
                  for (final s in symptoms) Padding(padding: const EdgeInsets.only(top: 6), child: Text('•  $s')),
                ],
              ),
            ),
          ),
          Card(
            color: const Color(0xFFFFF8E1),
            child: Padding(padding: const EdgeInsets.all(12), child: Text(tr('compareHelp', lang))),
          ),

          // 4. Buttons for every class, to compare with other diseases
          const SizedBox(height: 8),
          Text(tr('otherDiseases', lang), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final label in advice.keys)
                ChoiceChip(
                  label: Text(advice[label][lang]['name']),
                  selected: label == shown,
                  onSelected: (_) => setState(() => shown = label),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(tr('exampleCredit', lang), style: const TextStyle(fontSize: 11, color: Colors.black54)),
        ],
      ),
    );
  }

  // One example photo with rounded corners; tap to see it bigger
  Widget _example(String path) {
    return GestureDetector(
      onTap: () => _zoom(Image.asset(path)),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.asset(path, height: 150, fit: BoxFit.cover),
      ),
    );
  }
}
