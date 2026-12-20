// =====================================================================
// severity.dart
// PURPOSE: Turn the estimated affected area into a simple level that a
//          farmer understands: Healthy, Mild, Moderate or Severe.
//
//   area = 0              -> Healthy
//   area below 15%        -> Mild
//   area 15% to 35%       -> Moderate
//   area above 35%        -> Severe
//
// The limits are simple round numbers we chose; they are a guide, not a
// laboratory measurement. The area comes from the heatmap (heatmap.dart).
// =====================================================================
import 'package:flutter/material.dart';

enum Severity { healthy, mild, moderate, severe }

const double mildLimit = 0.15;
const double moderateLimit = 0.35;

// Work out the level from the label and the area
Severity severityOf(String label, double area) {
  if (label == 'Healthy' || area <= 0) return Severity.healthy;
  if (area < mildLimit) return Severity.mild;
  if (area < moderateLimit) return Severity.moderate;
  return Severity.severe;
}

// The key used in strings.dart for each level
String severityKey(Severity s) {
  switch (s) {
    case Severity.healthy:
      return 'sevHealthy';
    case Severity.mild:
      return 'sevMild';
    case Severity.moderate:
      return 'sevModerate';
    case Severity.severe:
      return 'sevSevere';
  }
}

// A colour for each level (green -> yellow -> orange -> red)
Color severityColour(Severity s) {
  switch (s) {
    case Severity.healthy:
      return Colors.green;
    case Severity.mild:
      return Colors.amber.shade700;
    case Severity.moderate:
      return Colors.orange.shade800;
    case Severity.severe:
      return Colors.red;
  }
}

// Area as a whole-number percentage, for example 0.234 -> "23%"
String percentText(double area) => '${(area * 100).round()}%';
