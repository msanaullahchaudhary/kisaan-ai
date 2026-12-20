// =====================================================================
// report_pdf.dart
// PURPOSE: Make a PDF progress report for one plant and open the
//          phone's share menu, so the farmer can send it by WhatsApp,
//          email, Bluetooth or save it.
//
// The report contains:
//   - farmer name and phone (from the profile), plant name, age, place
//   - a summary: first and latest affected area, better or worse
//   - a table of every scan: date, result, confidence, area, severity
//   - the latest heatmap photo
//
// The report is in English, because the PDF package's built-in fonts do
// not draw Urdu letters. The app screens stay in Urdu or English.
//
// Packages: pdf (draws the PDF), share_plus (opens the share menu).
// =====================================================================
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import 'app_state.dart';
import 'auth.dart';
import 'history_db.dart';
import 'severity.dart';

// English disease name, for example "Early Blight"
String _name(String label) => advice[label]?['en']?['name'] ?? label;

String _date(DateTime t) => '${t.day}/${t.month}/${t.year}';

Future<void> shareReport(Plant plant, List<Scan> scans) async {
  final profile = await loadProfile();
  final doc = pw.Document();

  // Summary line: better, worse or the same
  final first = scans.first.area;
  final last = scans.last.area;
  String trend = 'About the same';
  if (last < first - 0.05) trend = 'Getting better';
  if (last > first + 0.05) trend = 'Getting worse';

  // The latest heatmap picture (if the file still exists)
  final lastImage = File(scans.last.imagePath);
  final imageBytes = await lastImage.exists() ? await lastImage.readAsBytes() : null;

  // One table row per scan
  final rows = <pw.TableRow>[
    _row(['No.', 'Date', 'Result', 'Confidence', 'Affected area', 'Severity'], bold: true),
  ];
  for (int i = 0; i < scans.length; i++) {
    final s = scans[i];
    final level = severityOf(s.label, s.area);
    rows.add(_row([
      '${i + 1}',
      _date(s.time),
      _name(s.label),
      '${(s.confidence * 100).round()}%',
      percentText(s.area),
      _levelName(level),
    ]));
  }

  doc.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    build: (context) => [
      pw.Text('Kisaan AI - Plant progress report', style: const pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
      pw.SizedBox(height: 8),
      pw.Text('Farmer: ${profile.name.isEmpty ? '-' : profile.name}    Phone: ${profile.phone.isEmpty ? '-' : profile.phone}'),
      pw.Text('Plant: ${plant.name}    Age: ${plant.ageDays} days    Place: ${plant.place.isEmpty ? '-' : plant.place}'),
      pw.Text('Report date: ${_date(DateTime.now())}'),
      pw.SizedBox(height: 12),
      pw.Text('Summary: $trend (affected area ${percentText(first)} at the first scan, ${percentText(last)} now). '
          'Latest result: ${_name(scans.last.label)}.'),
      pw.SizedBox(height: 12),
      pw.Table(border: pw.TableBorder.all(width: 0.5), children: rows),
      pw.SizedBox(height: 12),
      if (imageBytes != null) ...[
        pw.Text('Latest photo (red = where the model looked):'),
        pw.SizedBox(height: 6),
        pw.Image(pw.MemoryImage(imageBytes), width: 220),
      ],
      pw.SizedBox(height: 12),
      pw.Text('Affected area is an estimate from the model heatmap, not an exact measurement. '
          'Confirm serious cases with an agriculture officer.', style: const pw.TextStyle(fontSize: 9)),
    ],
  ));

  // Save the PDF in the app's folder, then open the share menu
  final folder = await getApplicationDocumentsDirectory();
  final safeName = plant.name.replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_');
  final file = File(p.join(folder.path, 'Kisaan_AI_report_$safeName.pdf'));
  await file.writeAsBytes(await doc.save());

  await SharePlus.instance.share(ShareParams(
    text: 'Kisaan AI progress report: ${plant.name}',
    files: [XFile(file.path)],
  ));
}

// One table row; the heading row is bold
pw.TableRow _row(List<String> cells, {bool bold = false}) {
  return pw.TableRow(children: [
    for (final c in cells)
      pw.Padding(
        padding: const pw.EdgeInsets.all(4),
        child: pw.Text(c, style: pw.TextStyle(fontSize: 10, fontWeight: bold ? pw.FontWeight.bold : null)),
      ),
  ]);
}

String _levelName(Severity s) {
  switch (s) {
    case Severity.healthy:
      return 'Healthy';
    case Severity.mild:
      return 'Mild';
    case Severity.moderate:
      return 'Moderate';
    case Severity.severe:
      return 'Severe';
  }
}
