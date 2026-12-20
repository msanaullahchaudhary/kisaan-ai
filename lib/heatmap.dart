// =====================================================================
// heatmap.dart
// PURPOSE: Draw the Grad-CAM heatmap: shows WHERE on the leaf the model
//          looked when it made its decision. It also estimates how much
//          of the photo looks affected (used for severity and progress).
//
// Why this is simple for our model:
// The model ends with Global Average Pooling + one Dense layer. For this
// kind of model, Grad-CAM needs no gradients. For each cell of the 9 x 9
// grid we just do:
//
//     score = sum over 960 channels of (feature value x class weight)
//     if score < 0, set it to 0            (this is the ReLU step)
//
// Then we stretch the 9 x 9 grid to the photo's size and colour the
// high-score areas red. We checked in Colab that this gives the same
// heatmap as normal Grad-CAM (average difference 0.0001).
//
// Estimated affected area:
//   = (number of grid cells whose score is at least half of the highest
//      score) divided by (all 81 cells).
//   This is an ESTIMATE of how much of the photo shows the disease,
//   not an exact measurement of the spots.
// =====================================================================
import 'dart:typed_data';

import 'package:image/image.dart' as img;

// What makeHeatmap gives back: the picture and the estimated area.
class HeatmapResult {
  final Uint8List png;  // the photo with red drawn on top
  final double area;    // estimated affected area, 0.0 to 1.0

  HeatmapResult(this.png, this.area);
}

HeatmapResult makeHeatmap(
  img.Image photo,                        // the 288 x 288 photo
  List<List<List<double>>> features,      // feature maps [9][9][960]
  List<List<double>> weights,             // class weights [960][9]
  int classIndex,                         // the class the model chose
) {
  final gridH = features.length;
  final gridW = features[0].length;
  final channels = features[0][0].length;

  // Step 1: work out one score for each grid cell
  final scores = List.generate(gridH, (_) => List<double>.filled(gridW, 0.0));
  double maxScore = 0.000001; // tiny number so we never divide by zero
  for (int i = 0; i < gridH; i++) {
    for (int j = 0; j < gridW; j++) {
      double sum = 0;
      for (int c = 0; c < channels; c++) {
        sum += features[i][j][c] * weights[c][classIndex];
      }
      if (sum < 0) sum = 0; // ReLU: keep only positive evidence
      scores[i][j] = sum;
      if (sum > maxScore) maxScore = sum;
    }
  }

  // Step 2: count the "hot" cells (at least half of the highest score)
  int hotCells = 0;
  for (int i = 0; i < gridH; i++) {
    for (int j = 0; j < gridW; j++) {
      if (scores[i][j] >= 0.5 * maxScore) hotCells++;
    }
  }
  final area = hotCells / (gridH * gridW);

  // Step 3: put the scores in a tiny 9 x 9 grey picture (0 = cold, 255 = hot)
  final small = img.Image(width: gridW, height: gridH);
  for (int i = 0; i < gridH; i++) {
    for (int j = 0; j < gridW; j++) {
      final grey = (scores[i][j] / maxScore * 255).round();
      small.setPixelRgb(j, i, grey, grey, grey);
    }
  }

  // Step 4: stretch it smoothly to the photo's size (linear = smooth edges)
  final big = img.copyResize(small,
      width: photo.width, height: photo.height, interpolation: img.Interpolation.linear);

  // Step 5: mix red into the photo. Hotter area = more red.
  final result = img.Image.from(photo);
  for (int y = 0; y < result.height; y++) {
    for (int x = 0; x < result.width; x++) {
      final heat = big.getPixel(x, y).r / 255; // 0.0 to 1.0
      final strength = heat * 0.6;             // at most 60% red
      final p = result.getPixel(x, y);
      final red = p.r * (1 - strength) + 255 * strength;
      final green = p.g * (1 - strength);
      final blue = p.b * (1 - strength);
      result.setPixelRgb(x, y, red.round(), green.round(), blue.round());
    }
  }

  // Step 6: turn it into a PNG picture the screen can show
  return HeatmapResult(Uint8List.fromList(img.encodePng(result)), area);
}
