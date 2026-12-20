// =====================================================================
// plant_screen.dart
// PURPOSE: One saved plant and its progress report.
//
//   - Name, age and place
//   - Latest result and severity
//   - Progress: "Getting better: 30% -> 12%" and a chart (progress_chart.dart)
//   - Button "Scan this plant": the new scan is saved to this plant and a
//     check-up reminder is set (scan_flow.dart)
//   - Button "Share progress report": makes a PDF and opens the phone's
//     share menu (WhatsApp, email, Bluetooth...) (report_pdf.dart)
//   - List of all scans of this plant
// =====================================================================
import 'dart:io';

import 'package:flutter/material.dart';

import 'app_state.dart';
import 'history_db.dart';
import 'progress_chart.dart';
import 'reminders.dart';
import 'report_pdf.dart';
import 'scan_flow.dart';
import 'severity.dart';
import 'strings.dart';

class PlantScreen extends StatefulWidget {
  final Plant plant;

  const PlantScreen({super.key, required this.plant});

  @override
  State<PlantScreen> createState() => _PlantScreenState();
}

class _PlantScreenState extends State<PlantScreen> {
  List<Scan> scans = []; // this plant's scans, oldest first

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await HistoryDb.forPlant(widget.plant.id);
    setState(() => scans = list);
  }

  // Disease name in the chosen language
  String _name(String label, String lang) => advice[label]?[lang]?['name'] ?? label;

  // "Scan this plant": ask camera or gallery, then run the scan steps
  Future<void> _scan() async {
    final source = await pickSource(context);
    if (source == null || !mounted) return;
    await scanLeaf(context, source, plant: widget.plant);
    _load(); // show the new scan
  }

  // Make the PDF report and open the share menu
  Future<void> _share() async {
    await shareReport(widget.plant, scans);
  }

  // Delete the plant after asking
  Future<void> _delete() async {
    final lang = language.value;
    final yes = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        content: Text(tr('deletePlantQ', lang)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text(tr('cancel', lang))),
          TextButton(onPressed: () => Navigator.pop(dialogContext, true), child: Text(tr('delete', lang))),
        ],
      ),
    );
    if (yes != true) return;
    await HistoryDb.deletePlant(widget.plant.id);
    await cancelCheckup(widget.plant.id);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final lang = language.value;
    final plant = widget.plant;

    return Scaffold(
      appBar: AppBar(
        title: Text(plant.name),
        actions: [IconButton(onPressed: _delete, icon: const Icon(Icons.delete_outline))],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // 1. Basic details
          Text('${tr('age', lang)}: ${plant.ageDays} ${tr('days', lang)}', style: const TextStyle(fontSize: 18)),
          if (plant.place.isNotEmpty) Text(plant.place),
          const SizedBox(height: 12),

          // 2. Latest result
          _latestCard(lang),

          // 3. Progress summary and chart
          const SizedBox(height: 12),
          Text(tr('progress', lang), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          if (scans.length < 2) Text(tr('needTwo', lang)) else ...[
            _trendText(lang),
            const SizedBox(height: 8),
            ProgressChart(scans: scans),
          ],

          // 4. Buttons
          const SizedBox(height: 16),
          FilledButton.icon(onPressed: _scan, icon: const Icon(Icons.photo_camera), label: Text(tr('scanPlant', lang))),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () async {
              await scanSeveral(context, plant: widget.plant);
              _load();
            },
            icon: const Icon(Icons.burst_mode),
            label: Text(tr('threeLeaves', lang)),
          ),
          const SizedBox(height: 4),
          Text(tr('onlySure', lang), style: const TextStyle(fontSize: 12), textAlign: TextAlign.center),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: scans.isEmpty ? null : _share,
            icon: const Icon(Icons.share),
            label: Text(tr('shareReport', lang)),
          ),

          // 5. All scans of this plant, newest first
          const SizedBox(height: 16),
          Text('${tr('scans', lang)} (${scans.length})', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
          for (int i = scans.length - 1; i >= 0; i--) _scanRow(scans[i], i + 1, lang),
        ],
      ),
    );
  }

  // Card with the most recent result
  Widget _latestCard(String lang) {
    if (scans.isEmpty) return Card(child: ListTile(title: Text(tr('notScanned', lang))));
    final last = scans.last;
    final level = severityOf(last.label, last.area);
    return Card(
      color: severityColour(level).withValues(alpha: 0.12),
      child: ListTile(
        leading: Image.file(File(last.imagePath), width: 56, height: 56, fit: BoxFit.cover),
        title: Text(_name(last.label, lang), style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text('${tr('severity', lang)}: ${tr(severityKey(level), lang)}'
            '  ·  ${tr('area', lang)}: ${percentText(last.area)}'),
      ),
    );
  }

  // "Getting better: from 30% to 12%"
  Widget _trendText(String lang) {
    final first = scans.first.area;
    final last = scans.last.area;
    String key = 'same';
    Color colour = Colors.grey.shade700;
    if (last < first - 0.05) {
      key = 'better';
      colour = Colors.green.shade700;
    } else if (last > first + 0.05) {
      key = 'worse';
      colour = Colors.red;
    }
    return Text(
      '${tr(key, lang)}: ${tr('from', lang)} ${percentText(first)} ${tr('to', lang)} ${percentText(last)}',
      style: TextStyle(fontSize: 16, color: colour, fontWeight: FontWeight.w600),
    );
  }

  // One row in the scans list
  Widget _scanRow(Scan scan, int number, String lang) {
    final t = scan.time;
    final level = severityOf(scan.label, scan.area);
    return ListTile(
      leading: CircleAvatar(backgroundColor: severityColour(level), child: Text('$number')),
      title: Text(_name(scan.label, lang)),
      subtitle: Text('${t.day}/${t.month}/${t.year}  ·  ${percentText(scan.area)}  ·  ${tr(severityKey(level), lang)}'),
    );
  }
}
