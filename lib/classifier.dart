// =====================================================================
// classifier.dart
// PURPOSE: Run the Kisaan AI model on the phone, with no internet.
//
// Two functions:
//   load()    -> read the config file and open the .tflite model
//   predict() -> give it a photo, get back the disease, a heatmap and
//                the estimated affected area
//
// About the model (trained in Google Colab, MobileNetV3, stage 9):
//   - Input : one photo, 288 x 288 pixels, colours 0-255
//   - Output 1 (probabilities): 9 numbers, one per class, they add up to 1
//   - Output 2 (feature maps) : a 9 x 9 grid with 960 numbers in each cell.
//                               We use these to draw the Grad-CAM heatmap.
//
// The 9 classes: Early_blight, Late_blight, Septoria_leaf_spot,
// Bacterial_spot, Leaf_mold, Yellow_Leaf_Curl_Virus, Mosaic_virus,
// Healthy, Not_tomato
// =====================================================================
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:image/image.dart' as img;
import 'package:flutter_litert/flutter_litert.dart'; // LiteRT (new name of TensorFlow Lite)

import 'heatmap.dart';

// ---------------------------------------------------------------------
// The answer for one photo.
// ---------------------------------------------------------------------
class Prediction {
  final String label;         // class name, for example "Early_blight"
  final double confidence;    // how sure the model is, from 0.0 to 1.0
  final Uint8List heatmapPng; // the photo with the heatmap drawn on top
  final bool confident;       // true when confidence is at least 0.7
  final double area;          // estimated affected area 0.0-1.0 (0 if healthy)
  final Uint8List photoPng;   // the plain photo (no red), for comparing with examples
  final List<double> probs;   // all 9 probabilities (used to combine 3 leaves)

  Prediction(this.label, this.confidence, this.heatmapPng, this.confident, this.area, this.photoPng, this.probs);

  // True when the model thinks this is not a tomato leaf at all
  bool get notTomato => label == 'Not_tomato';

  // True when we can show a real diagnosis (sure, and a tomato leaf)
  bool get isDiagnosis => confident && !notTomato;
}

// ---------------------------------------------------------------------
// The classifier: loads the model and uses it.
// ---------------------------------------------------------------------
class Classifier {
  late Interpreter interpreter;       // TensorFlow Lite "engine" that runs the model
  late List<String> classes;          // the 9 class names, in the model's order
  late int imageSize;                 // photo size the model expects (288)
  late double threshold;              // lowest confidence for a diagnosis (0.7)
  late List<List<double>> camWeights; // last-layer weights [960][9], for the heatmap

  int probOutput = 0;                    // which output holds the probabilities
  int featureOutput = 1;                 // which output holds the feature maps
  List<int> featureShape = [1, 9, 9, 960];

  // Called once when the app starts.
  Future<void> load() async {
    // Step 1: read the config file that was saved in Colab with the model
    final text = await rootBundle.loadString('assets/model/kisaan_app_config.json');
    final config = jsonDecode(text);
    classes = List<String>.from(config['classes']);
    imageSize = config['img_size'];
    threshold = (config['threshold'] as num).toDouble();

    // The heatmap weights: a table with 960 rows and 9 columns
    camWeights = [];
    for (final row in config['cam_W']) {
      final numbers = <double>[];
      for (final value in row) {
        numbers.add((value as num).toDouble());
      }
      camWeights.add(numbers);
    }

    // Step 2: open the model file
    interpreter = await Interpreter.fromAsset('assets/model/kisaan_v9_cam_fp16.tflite');

    // Step 3: find out which output is which.
    // Probabilities have 2 dimensions [1, 9]; feature maps have 4 [1, 9, 9, 960].
    final outputs = interpreter.getOutputTensors();
    for (int i = 0; i < outputs.length; i++) {
      if (outputs[i].shape.length == 2) {
        probOutput = i;
      }
      if (outputs[i].shape.length == 4) {
        featureOutput = i;
        featureShape = outputs[i].shape;
      }
    }
  }

  // Give the model one photo and get the answer back.
  Prediction predict(Uint8List photoBytes) {
    // Step 1: open the photo and turn it the right way up
    img.Image photo = img.decodeImage(photoBytes)!;
    photo = img.bakeOrientation(photo);

    // Step 2: resize it to 288 x 288, the same as in training
    final small = img.copyResize(photo, width: imageSize, height: imageSize);

    // Step 3: turn the photo into numbers: [1][288][288][3] (red, green, blue).
    // No normalising here, because the model does it by itself.
    final rows = <List<List<double>>>[];
    for (int y = 0; y < imageSize; y++) {
      final row = <List<double>>[];
      for (int x = 0; x < imageSize; x++) {
        final pixel = small.getPixel(x, y);
        row.add([pixel.r.toDouble(), pixel.g.toDouble(), pixel.b.toDouble()]);
      }
      rows.add(row);
    }
    final input = [rows];

    // Step 4: make empty "boxes" for the model to write its two outputs into
    final gridH = featureShape[1];   // 9
    final gridW = featureShape[2];   // 9
    final channels = featureShape[3]; // 960
    final probBox = [List<double>.filled(classes.length, 0.0)];
    final featureBox = [
      List.generate(gridH, (_) => List.generate(gridW, (_) => List<double>.filled(channels, 0.0)))
    ];

    // Step 5: run the model
    interpreter.runForMultipleInputs([input], {probOutput: probBox, featureOutput: featureBox});

    // Step 6: find the class with the highest probability
    final probs = probBox[0];
    int best = 0;
    for (int i = 1; i < probs.length; i++) {
      if (probs[i] > probs[best]) {
        best = i;
      }
    }

    // Step 7: draw the Grad-CAM heatmap for that class (see heatmap.dart)
    final heatmap = makeHeatmap(small, featureBox[0], camWeights, best);

    // Step 8: return the answer.
    // A healthy leaf has no affected area, so we store 0 for it.
    final label = classes[best];
    final confidence = probs[best];
    final area = label == 'Healthy' ? 0.0 : heatmap.area;
    final photoPng = Uint8List.fromList(img.encodePng(small)); // plain photo for the compare screen
    return Prediction(label, confidence, heatmap.png, confidence >= threshold, area, photoPng, List<double>.from(probs));
  }
}
