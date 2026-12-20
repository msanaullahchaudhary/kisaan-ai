// =====================================================================
// progress_chart.dart
// PURPOSE: A simple line chart of one plant's estimated affected area
//          over time (one dot per scan, oldest on the left).
//          Going DOWN = the plant is getting better.
//
// We draw it ourselves with CustomPainter (no extra chart package):
//   - grey lines at 0%, 25%, 50%, 75%, 100%
//   - a green line joining the dots
//   - each dot coloured by its severity (green / yellow / orange / red)
// =====================================================================
import 'package:flutter/material.dart';

import 'history_db.dart';
import 'severity.dart';

class ProgressChart extends StatelessWidget {
  final List<Scan> scans; // oldest first

  const ProgressChart({super.key, required this.scans});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 180,
      width: double.infinity,
      child: CustomPaint(painter: _ChartPainter(scans)),
    );
  }
}

class _ChartPainter extends CustomPainter {
  final List<Scan> scans;
  _ChartPainter(this.scans);

  @override
  void paint(Canvas canvas, Size size) {
    const left = 36.0;   // space for the % labels
    const bottom = 20.0; // space for the scan numbers
    final width = size.width - left - 8;
    final height = size.height - bottom - 8;

    // Turn (scan number, area) into a point on the screen
    Offset point(int i, double area) {
      final x = scans.length == 1 ? left + width / 2 : left + width * i / (scans.length - 1);
      final y = 8 + height * (1 - area); // area 1.0 at the top, 0.0 at the bottom
      return Offset(x, y);
    }

    // Step 1: grey guide lines with % labels
    final gridPaint = Paint()
      ..color = Colors.grey.shade300
      ..strokeWidth = 1;
    for (final level in [0.0, 0.25, 0.5, 0.75, 1.0]) {
      final y = 8 + height * (1 - level);
      canvas.drawLine(Offset(left, y), Offset(left + width, y), gridPaint);
      _text(canvas, '${(level * 100).round()}%', Offset(0, y - 7));
    }

    // Step 2: the line joining all the dots
    final linePaint = Paint()
      ..color = Colors.green.shade700
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;
    final path = Path();
    for (int i = 0; i < scans.length; i++) {
      final p = point(i, scans[i].area);
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    canvas.drawPath(path, linePaint);

    // Step 3: a coloured dot and the scan number under each scan
    for (int i = 0; i < scans.length; i++) {
      final p = point(i, scans[i].area);
      final colour = severityColour(severityOf(scans[i].label, scans[i].area));
      canvas.drawCircle(p, 6, Paint()..color = colour);
      _text(canvas, '${i + 1}', Offset(p.dx - 4, size.height - bottom + 4));
    }
  }

  // Helper: write a small piece of text on the chart
  void _text(Canvas canvas, String text, Offset at) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: const TextStyle(fontSize: 11, color: Colors.black54)),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(canvas, at);
  }

  @override
  bool shouldRepaint(covariant _ChartPainter old) => old.scans != scans;
}
