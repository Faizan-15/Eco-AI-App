import 'dart:io';

import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

class ClassificationResult {
  final String category;
  final double confidence;

  ClassificationResult({required this.category, required this.confidence});
}

class ClassificationService {
  Interpreter? _interpreter;

  final List<String> _labels = [];

  Future<void> loadModel() async {
    _interpreter = await Interpreter.fromAsset(
      'assets/models/ecosort_model.tflite',
    );

    final labelsData = await rootBundle.loadString('assets/models/labels.txt');

    _labels
      ..clear()
      ..addAll(
        labelsData
            .split('\n')
            .map((label) => label.trim())
            .where((label) => label.isNotEmpty),
      );

    if (_labels.length != 5) {
      throw Exception('Expected exactly 5 waste categories.');
    }
  }

  Future<ClassificationResult> classifyImage(File imageFile) async {
    if (_interpreter == null) {
      await loadModel();
    }

    final imageBytes = await imageFile.readAsBytes();

    final decodedImage = img.decodeImage(imageBytes);

    if (decodedImage == null) {
      throw Exception('Unable to decode the selected image.');
    }

    final resizedImage = img.copyResize(
      img.bakeOrientation(decodedImage),
      width: 224,
      height: 224,
    );

    final input = [
      List.generate(
        224,
        (y) => List.generate(224, (x) {
          final pixel = resizedImage.getPixel(x, y);

          return [pixel.r.toDouble(), pixel.g.toDouble(), pixel.b.toDouble()];
        }),
      ),
    ];

    final output = [List<double>.filled(5, 0.0)];

    _interpreter!.run(input, output);

    final predictions = output[0];

    int bestIndex = 0;

    for (int i = 1; i < predictions.length; i++) {
      if (predictions[i] > predictions[bestIndex]) {
        bestIndex = i;
      }
    }

    return ClassificationResult(
      category: _labels[bestIndex],
      confidence: predictions[bestIndex],
    );
  }

  void dispose() {
    _interpreter?.close();
    _interpreter = null;
  }
}
