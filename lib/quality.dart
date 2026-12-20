// =====================================================================
// quality.dart
// PURPOSE: Check the photo BEFORE the model sees it.
//          A bad photo gives a bad answer, so we ask for a retake if the
//          photo is too dark, too bright or blurry.
//
// Two simple measurements on a grey version of the photo:
//   1. Brightness = average grey value (0 = black, 255 = white)
//   2. Sharpness  = variance of the Laplacian.
//      The Laplacian finds edges. A sharp photo has strong edges, so the
//      values vary a lot (high variance). A blurry photo has soft edges
//      (low variance).
// =====================================================================
import 'dart:typed_data';

import 'package:image/image.dart' as img;

// The possible results of the check
enum QualityProblem { ok, tooDark, tooBright, blurry }

// Limits (picked by testing sharp, blurry, dark and bright photos)
const double darkLimit = 45;    // below this average = too dark
const double brightLimit = 225; // above this average = too bright
const double blurLimit = 40;    // below this sharpness = blurry

QualityProblem checkQuality(Uint8List bytes) {
  // Step 1: open the photo, make it small (faster) and grey
  img.Image? photo = img.decodeImage(bytes);
  if (photo == null) return QualityProblem.blurry; // could not read it
  photo = img.bakeOrientation(photo);
  final grey = img.grayscale(img.copyResize(photo, width: 256));

  // Step 2: brightness = average of all grey values
  double total = 0;
  for (int y = 0; y < grey.height; y++) {
    for (int x = 0; x < grey.width; x++) {
      total += grey.getPixel(x, y).r;
    }
  }
  final brightness = total / (grey.width * grey.height);
  if (brightness < darkLimit) return QualityProblem.tooDark;
  if (brightness > brightLimit) return QualityProblem.tooBright;

  // Step 3: Laplacian at each pixel = 4 x centre - (left + right + up + down)
  final values = <double>[];
  for (int y = 1; y < grey.height - 1; y++) {
    for (int x = 1; x < grey.width - 1; x++) {
      final centre = grey.getPixel(x, y).r;
      final left = grey.getPixel(x - 1, y).r;
      final right = grey.getPixel(x + 1, y).r;
      final up = grey.getPixel(x, y - 1).r;
      final down = grey.getPixel(x, y + 1).r;
      values.add((4 * centre - left - right - up - down).toDouble());
    }
  }

  // Step 4: variance = average of (value - mean) squared
  double sum = 0;
  for (final v in values) {
    sum += v;
  }
  final mean = sum / values.length;
  double squares = 0;
  for (final v in values) {
    squares += (v - mean) * (v - mean);
  }
  final sharpness = squares / values.length;
  if (sharpness < blurLimit) return QualityProblem.blurry;

  return QualityProblem.ok;
}
