// =====================================================================
// scan_flow.dart
// PURPOSE: The steps of checking leaves. Three ways to start:
//
//   scanLeaf()    -> ONE photo from the camera or gallery
//   scanSeveral() -> up to THREE photos of the same plant; the model's
//                    answers are combined, which is more reliable
//   scanSample()  -> a built-in sample photo (demo mode, for the viva)
//
// Then always the same steps:
//   1. Photo quality check (quality.dart) - ask for a retake if bad
//   2. Run the AI model (classifier.dart)
//   3. Save the scan (history_db.dart), linked to the plant if there is one
//      (sample photos are not saved)
//   4. If it is a plant: set the next check-up reminder (reminders.dart)
//   5. Open the Result screen
//
// How 3 leaves are combined: we AVERAGE the 9 probabilities of the
// photos and take the class with the highest average. The heatmap shown
// is the photo that showed that class most strongly.
// =====================================================================
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:image_picker/image_picker.dart';

import 'app_state.dart';
import 'classifier.dart';
import 'history_db.dart';
import 'quality.dart';
import 'reminders.dart';
import 'result_screen.dart';
import 'strings.dart';

final ImagePicker _picker = ImagePicker();

// ---------------- 1. one photo ----------------
Future<void> scanLeaf(BuildContext context, ImageSource source, {Plant? plant}) async {
  final lang = language.value;
  final file = await _picker.pickImage(source: source, maxWidth: 1024, maxHeight: 1024);
  if (file == null) return; // the farmer cancelled
  final bytes = await file.readAsBytes();
  if (!context.mounted) return;

  // Photo quality check
  final problem = checkQuality(bytes);
  if (problem != QualityProblem.ok) {
    final useAnyway = await _askRetake(context, tr(_problemKey(problem), lang), lang);
    if (!useAnyway || !context.mounted) return;
  }

  final prediction = await _runModel(context, [bytes]);
  if (prediction == null || !context.mounted) return;
  await _saveAndShow(context, prediction, plant: plant);
}

// ---------------- 2. up to three photos ----------------
Future<void> scanSeveral(BuildContext context, {Plant? plant}) async {
  final lang = language.value;
  final files = await _picker.pickMultiImage(maxWidth: 1024, maxHeight: 1024, limit: 3);
  if (files.isEmpty || !context.mounted) return;

  // Keep only the photos that pass the quality check (at most 3)
  final good = <List<int>>[];
  for (final f in files.take(3)) {
    final bytes = await f.readAsBytes();
    if (checkQuality(bytes) == QualityProblem.ok) good.add(bytes);
  }
  if (!context.mounted) return;
  if (good.isEmpty) {
    await _askRetake(context, tr('allBad', lang), lang);
    return;
  }

  final prediction = await _runModel(context, good);
  if (prediction == null || !context.mounted) return;
  await _saveAndShow(context, prediction, plant: plant, leaves: good.length);
}

// ---------------- 3. sample photo (demo mode) ----------------
Future<void> scanSample(BuildContext context, String assetPath) async {
  final data = await rootBundle.load(assetPath);
  if (!context.mounted) return;
  final prediction = await _runModel(context, [data.buffer.asUint8List()]);
  if (prediction == null || !context.mounted) return;
  await _saveAndShow(context, prediction, save: false);
}

// ---------------- shared steps ----------------

// Run the model on one or more photos, with a "Checking..." box on screen
Future<Prediction?> _runModel(BuildContext context, List<List<int>> photos) async {
  final lang = language.value;
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (_) => AlertDialog(
      content: Row(children: [
        const CircularProgressIndicator(),
        const SizedBox(width: 16),
        Expanded(child: Text(tr('checking', lang))),
      ]),
    ),
  );
  await Future.delayed(const Duration(milliseconds: 50)); // lets the box appear

  final results = <Prediction>[];
  for (final bytes in photos) {
    results.add(classifier.predict(Uint8List.fromList(bytes)));
  }
  if (context.mounted) Navigator.pop(context); // close the "Checking..." box
  return results.length == 1 ? results.first : combine(results);
}

// Combine several leaves into one answer (see the top of this file)
Prediction combine(List<Prediction> results) {
  final n = results.length;
  final classCount = results.first.probs.length;

  // Average probability of each class
  final avg = List<double>.filled(classCount, 0.0);
  for (final r in results) {
    for (int c = 0; c < classCount; c++) {
      avg[c] += r.probs[c] / n;
    }
  }
  int best = 0;
  for (int c = 1; c < classCount; c++) {
    if (avg[c] > avg[best]) best = c;
  }
  final label = classifier.classes[best];

  // The photo that showed this class most strongly gives the heatmap
  Prediction strongest = results.first;
  for (final r in results) {
    if (r.probs[best] > strongest.probs[best]) strongest = r;
  }

  // Affected area: average over the photos that showed this class
  final same = results.where((r) => r.label == label).toList();
  double area = 0;
  if (label != 'Healthy' && same.isNotEmpty) {
    area = same.map((r) => r.area).reduce((a, b) => a + b) / same.length;
  }

  return Prediction(label, avg[best], strongest.heatmapPng, avg[best] >= classifier.threshold, area,
      strongest.photoPng, avg);
}

// Save the scan (unless it is a sample), set the reminder, show the result
Future<void> _saveAndShow(BuildContext context, Prediction prediction,
    {Plant? plant, int leaves = 1, bool save = true}) async {
  final lang = language.value;

  // Only a real diagnosis is linked to a plant, so "not sure" and
  // "not a tomato leaf" never spoil the progress chart.
  final Plant? target = (plant != null && prediction.isDiagnosis) ? plant : null;

  int? scanId;
  if (save) {
    scanId = await HistoryDb.add(prediction.label, prediction.confidence, prediction.heatmapPng, prediction.area,
        plantId: target?.id, photoPng: prediction.photoPng);
  }

  int? reminderDays;
  if (target != null) {
    reminderDays = await scheduleCheckup(
      target,
      prediction.label != 'Healthy',
      tr('reminderTitle', lang),
      '${tr('reminderBody', lang)} ${target.name}',
    );
  }

  if (!context.mounted) return;
  await Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => ResultScreen(
        prediction: prediction,
        plant: target,
        reminderDays: reminderDays,
        scanId: scanId,
        leaves: leaves,
        isSample: !save,
      ),
    ),
  );
}

String _problemKey(QualityProblem problem) {
  if (problem == QualityProblem.tooDark) return 'tooDark';
  if (problem == QualityProblem.tooBright) return 'tooBright';
  return 'blurry';
}

// Shows a message like "The photo is blurry" with two choices.
// Returns true if the farmer taps "Use anyway".
Future<bool> _askRetake(BuildContext context, String message, String lang) async {
  final answer = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text(tr('retake', lang))),
        TextButton(onPressed: () => Navigator.pop(dialogContext, true), child: Text(tr('useAnyway', lang))),
      ],
    ),
  );
  return answer == true;
}

// Small sheet asking "Camera, gallery or 3 leaves?" (used on the plant screen)
Future<ImageSource?> pickSource(BuildContext context) {
  final lang = language.value;
  return showModalBottomSheet<ImageSource>(
    context: context,
    builder: (sheetContext) => SafeArea(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        ListTile(
          leading: const Icon(Icons.photo_camera),
          title: Text(tr('camera', lang)),
          onTap: () => Navigator.pop(sheetContext, ImageSource.camera),
        ),
        ListTile(
          leading: const Icon(Icons.photo_library),
          title: Text(tr('gallery', lang)),
          onTap: () => Navigator.pop(sheetContext, ImageSource.gallery),
        ),
      ]),
    ),
  );
}
