// =====================================================================
// history_screen.dart
// PURPOSE: List of past scans (newest first), read from history_db.dart.
//          Each row shows the heatmap picture, the result, the date,
//          the confidence and (for a disease) the severity.
//          Swipe a row sideways to delete it.
// =====================================================================
import 'dart:io';

import 'package:flutter/material.dart';

import 'app_state.dart';
import 'history_db.dart';
import 'severity.dart';
import 'strings.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  List<Scan> scans = []; // filled from the database

  @override
  void initState() {
    super.initState();
    _load(); // read the scans when the screen opens
  }

  Future<void> _load() async {
    final list = await HistoryDb.all();
    setState(() => scans = list);
  }

  // Turn a label like "Early_blight" into its name in the chosen language
  String _name(String label, String lang) {
    if (advice[label] == null) return tr('notTomato', lang); // "Not_tomato" has no advice
    return advice[label][lang]['name'];
  }

  // Date as day/month/year hour:minute
  String _date(DateTime t) {
    final minute = t.minute.toString().padLeft(2, '0');
    return '${t.day}/${t.month}/${t.year}  ${t.hour}:$minute';
  }

  @override
  Widget build(BuildContext context) {
    final lang = language.value;

    return Scaffold(
      appBar: AppBar(title: Text(tr('history', lang))),
      body: scans.isEmpty
          ? Center(child: Text(tr('noHistory', lang)))
          : ListView.builder(
              itemCount: scans.length,
              itemBuilder: (context, i) {
                final scan = scans[i];
                final percent = (scan.confidence * 100).toStringAsFixed(0);
                final level = severityOf(scan.label, scan.area);
                // Show the severity only for a disease (not healthy / not tomato)
                final sick = advice[scan.label] != null && scan.label != 'Healthy';
                final extra = sick ? '  ·  ${tr(severityKey(level), lang)}' : '';
                // The farmer's feedback: a tick if right, the right name if wrong
                String fb = '';
                if (scan.feedback == 'correct') fb = '  ✓';
                if (scan.feedback != null && scan.feedback != 'correct') {
                  final right = scan.feedback == 'Not_tomato'
                      ? tr('notTomato', lang)
                      : (advice[scan.feedback]?[lang]?['name'] ?? tr('dontKnow', lang));
                  fb = '\n${tr('correctedTo', lang)}: $right';
                }
                // Dismissible = swipe sideways to delete
                return Dismissible(
                  key: ValueKey(scan.id),
                  onDismissed: (_) async {
                    await HistoryDb.delete(scan);
                    _load();
                  },
                  child: ListTile(
                    leading: Image.file(File(scan.imagePath), width: 56, height: 56, fit: BoxFit.cover),
                    title: Text(_name(scan.label, lang)),
                    subtitle: Text('${_date(scan.time)}  ·  $percent%$extra$fb'),
                  ),
                );
              },
            ),
    );
  }
}
