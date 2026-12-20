// =====================================================================
// result_screen.dart
// PURPOSE: Show what the model found.
//
//   - The photo with the heatmap (red = where the model looked)
//   - The disease name and how sure the model is (confidence bar)
//   - Estimated affected area and severity (mild / moderate / severe)
//   - "Combined from 3 leaves" when several photos were used
//   - "Compare with example photos" (compare_screen.dart)
//   - "Was this result right?" - the farmer's answer is saved and
//     becomes new training data later (history_db.dart)
//   - Advice: about, symptoms, treatment, precautions, safety note
//   - Top bar: "Listen" (reads aloud) and "Send to officer" (share)
//
// Three possible results:
//   1. Confident and a tomato leaf -> show the disease and its advice
//   2. Confident "Not_tomato"      -> "This does not look like a tomato leaf"
//   3. Not confident (below 70%)   -> "Not sure, please take a clearer photo"
// =====================================================================
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'app_state.dart';
import 'classifier.dart';
import 'compare_screen.dart';
import 'history_db.dart';
import 'severity.dart';
import 'strings.dart';
import 'voice.dart';

class ResultScreen extends StatefulWidget {
  final Prediction prediction;
  final Plant? plant;       // the plant this scan was saved to (or null)
  final int? reminderDays;  // days until the next check-up (or null)
  final int? scanId;        // id of the saved scan (null for sample photos)
  final int leaves;         // how many leaf photos were combined
  final bool isSample;      // true for a built-in sample photo (demo mode)

  const ResultScreen({
    super.key,
    required this.prediction,
    this.plant,
    this.reminderDays,
    this.scanId,
    this.leaves = 1,
    this.isSample = false,
  });

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  bool feedbackGiven = false; // hide the question after the farmer answers

  Prediction get prediction => widget.prediction;

  // The name of a class in the chosen language (also "Not a tomato leaf")
  String _name(String label, String lang) {
    if (label == 'Not_tomato') return tr('notTomato', lang);
    return advice[label]?[lang]?['name'] ?? label;
  }

  @override
  Widget build(BuildContext context) {
    final lang = language.value;

    // Decide which of the three results to show
    final showDiagnosis = prediction.isDiagnosis;

    String title;
    Color colour;
    Map<String, dynamic>? info; // the advice text, only for a diagnosis
    if (showDiagnosis) {
      info = advice[prediction.label][lang];
      title = info!['name'];
      colour = prediction.label == 'Healthy' ? Colors.green : Colors.red;
    } else if (prediction.notTomato) {
      title = tr('notTomato', lang);
      colour = Colors.orange;
    } else {
      title = tr('notSure', lang);
      colour = Colors.orange;
    }
    final percent = (prediction.confidence * 100).toStringAsFixed(0);
    final level = severityOf(prediction.label, prediction.area);
    final sick = showDiagnosis && prediction.label != 'Healthy';

    return PopScope(
      // stop the voice when the farmer leaves this screen
      onPopInvokedWithResult: (didPop, result) => stopSpeaking(),
      child: Scaffold(
        appBar: AppBar(
          title: Text(tr('result', lang)),
          actions: [
            IconButton(
              tooltip: tr('listen', lang),
              icon: const Icon(Icons.volume_up),
              onPressed: () => _listen(title, info, level, lang),
            ),
            IconButton(
              tooltip: tr('sendOfficer', lang),
              icon: const Icon(Icons.share),
              onPressed: () => _shareWithOfficer(title, percent, level, sick, lang),
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // 0. Sample photo note (demo mode)
            if (widget.isSample)
              Card(
                color: Colors.blue.shade50,
                child: Padding(padding: const EdgeInsets.all(10), child: Text(tr('sampleNote', lang))),
              ),

            // 1. The photo with the heatmap
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.memory(prediction.heatmapPng, fit: BoxFit.cover),
            ),
            const SizedBox(height: 4),
            Text(tr('heatmap', lang), textAlign: TextAlign.center),
            const SizedBox(height: 12),

            // 2. The result card: name, confidence bar, area and severity
            Card(
              color: colour.withValues(alpha: 0.12),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      // Status icon: tick = healthy, warning = disease, question mark = not sure
                      Icon(
                        !showDiagnosis
                            ? Icons.help_outline
                            : (prediction.label == 'Healthy' ? Icons.check_circle : Icons.warning_rounded),
                        color: colour,
                        size: 32,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(title, style: TextStyle(fontSize: 22, color: colour, fontWeight: FontWeight.bold)),
                      ),
                    ]),
                    const SizedBox(height: 8),
                    Text('${tr('confidence', lang)}: $percent%'),
                    const SizedBox(height: 6),
                    LinearProgressIndicator(value: prediction.confidence, color: colour, minHeight: 8),
                    if (widget.leaves > 1) ...[
                      const SizedBox(height: 8),
                      Text('${tr('combinedFrom', lang)} ${widget.leaves} ${tr('leaves', lang)}',
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                    ],
                    if (sick) ...[
                      const SizedBox(height: 12),
                      Text('${tr('area', lang)}: ${percentText(prediction.area)}'),
                      const SizedBox(height: 4),
                      Chip(
                        label: Text('${tr('severity', lang)}: ${tr(severityKey(level), lang)}'),
                        backgroundColor: severityColour(level).withValues(alpha: 0.2),
                      ),
                      Text(tr('areaNote', lang), style: const TextStyle(fontSize: 12)),
                    ],
                  ],
                ),
              ),
            ),

            // 3. Saved to a plant? Show where, and when the next reminder comes
            if (widget.plant != null)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.notifications_active),
                  title: Text('${tr('savedTo', lang)} ${widget.plant!.name}'),
                  subtitle: widget.reminderDays == null
                      ? null
                      : Text('${tr('nextCheck', lang)} ${widget.reminderDays} ${tr('days', lang)}'),
                ),
              ),

            // 4. Compare with example pictures (not for "not a tomato leaf")
            if (!prediction.notTomato) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => CompareScreen(userPhoto: prediction.photoPng, label: prediction.label),
                  ),
                ),
                icon: const Icon(Icons.compare),
                label: Text(tr('compare', lang)),
              ),
            ],

            // 5. "Was this result right?" (only for saved scans)
            if (widget.scanId != null) _feedbackCard(lang),

            // 6. The advice (only when we show a diagnosis)
            if (info != null) ...[
              _section(tr('about', lang), [info['about']]),
              _section(tr('symptoms', lang), List<String>.from(info['symptoms'])),
              _section(tr('treatment', lang), List<String>.from(info['treatment'])),
              _section(tr('prevention', lang), List<String>.from(info['prevention'])),
              if (prediction.label != 'Healthy') _safetyNote(lang),
            ],

            // 7. Button to go back and scan again
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.photo_camera),
              label: Text(tr('scanAgain', lang)),
            ),
          ],
        ),
      ),
    );
  }

  // ---------- "Was this result right?" ----------
  Widget _feedbackCard(String lang) {
    if (feedbackGiven) {
      return Card(child: ListTile(leading: const Icon(Icons.favorite, color: Colors.green), title: Text(tr('thanks', lang))));
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(tr('wasRight', lang), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _saveFeedback('correct'),
                  icon: const Icon(Icons.thumb_up),
                  label: Text(tr('yes', lang)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _askCorrectLabel(lang),
                  icon: const Icon(Icons.thumb_down),
                  label: Text(tr('no', lang)),
                ),
              ),
            ]),
          ],
        ),
      ),
    );
  }

  // The farmer said "No": ask what the right answer is
  Future<void> _askCorrectLabel(String lang) async {
    final options = [...advice.keys, 'Not_tomato', 'unknown'];
    final chosen = await showDialog<String>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: Text(tr('whatIsIt', lang)),
        children: [
          for (final label in options)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(dialogContext, label),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Text(label == 'unknown' ? tr('dontKnow', lang) : _name(label, lang),
                    style: const TextStyle(fontSize: 17)),
              ),
            ),
        ],
      ),
    );
    if (chosen != null) await _saveFeedback(chosen);
  }

  Future<void> _saveFeedback(String value) async {
    await HistoryDb.setFeedback(widget.scanId!, value);
    setState(() => feedbackGiven = true);
  }

  // ---------- Send to the agriculture officer ----------
  // Saves the heatmap picture as a file and opens the share menu with a
  // short message (WhatsApp, email, etc.). The farmer picks who gets it.
  Future<void> _shareWithOfficer(String title, String percent, Severity level, bool sick, String lang) async {
    final folder = await getTemporaryDirectory();
    final file = File(p.join(folder.path, 'kisaan_result.png'));
    await file.writeAsBytes(prediction.heatmapPng);
    final details = sick
        ? ' ${tr('severity', lang)}: ${tr(severityKey(level), lang)}, ${tr('area', lang)}: ${percentText(prediction.area)}.'
        : '';
    final text = 'Kisaan AI: $title (${tr('confidence', lang)} $percent%).$details ${tr('pleaseAdvise', lang)}';
    await SharePlus.instance.share(ShareParams(text: text, files: [XFile(file.path)]));
  }

  // Read the result aloud: name, severity, then the treatment steps
  Future<void> _listen(String title, Map<String, dynamic>? info, Severity level, String lang) async {
    final parts = <String>[title];
    if (info != null) {
      if (prediction.label != 'Healthy') parts.add('${tr('severity', lang)}: ${tr(severityKey(level), lang)}');
      parts.add(info['about']);
      parts.add(tr('treatment', lang));
      parts.addAll(List<String>.from(info['treatment']));
      parts.add(tr('prevention', lang));
      parts.addAll(List<String>.from(info['prevention']));
    }
    final ok = await speak(parts.join('. '), lang);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr('noVoice', lang))));
    }
  }

  // A heading followed by bullet points
  Widget _section(String heading, List<String> points) {
    if (points.isEmpty) return const SizedBox.shrink(); // nothing to show
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(heading, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
          for (final point in points)
            Padding(padding: const EdgeInsets.only(top: 4), child: Text('•  $point')),
        ],
      ),
    );
  }

  // Yellow box reminding the farmer to use pesticides safely
  Widget _safetyNote(String lang) {
    return Card(
      color: Colors.amber.shade50,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            const Icon(Icons.warning_amber),
            const SizedBox(width: 8),
            Expanded(child: Text(tr('safety', lang))),
          ],
        ),
      ),
    );
  }
}
