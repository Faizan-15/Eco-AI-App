import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

enum ConfidenceTier { high, medium, low }

class ClassScore {
  final String category;
  final double confidence;

  const ClassScore({
    required this.category,
    required this.confidence,
  });
}

class ClassificationResult {
  final String category;
  final double confidence;
  final List<ClassScore> predictions;
  final int inferenceMs;

  const ClassificationResult({
    required this.category,
    required this.confidence,
    required this.predictions,
    required this.inferenceMs,
  });

  ClassScore? get secondBest => predictions.length > 1 ? predictions[1] : null;

  ConfidenceTier get tier {
    if (confidence >= 0.70) return ConfidenceTier.high;
    if (confidence >= 0.50) return ConfidenceTier.medium;
    return ConfidenceTier.low;
  }

  /// Clear plastic bottles/cups and real glass look nearly identical in 2D RGB.
  /// Prompt a quick 1-tap check whenever both appear in Top-2 or glass isn't very confident.
  bool get needsGlassPlasticCheck {
    if (predictions.length < 2) return false;
    final top1 = predictions[0].category;
    final top2 = predictions[1].category;
    final top2Pair =
        (top1 == 'glass' && top2 == 'plastic') ||
            (top1 == 'plastic' && top2 == 'glass');
    return top2Pair || (top1 == 'glass' && confidence < 0.92);
  }

  double scoreFor(String category) {
    final target = category.trim().toLowerCase();
    for (final item in predictions) {
      if (item.category == target) return item.confidence;
    }
    return 0.0;
  }
}

/// Top-level pure-Dart helper so decoding, EXIF fix, center crop, and resize run off the UI thread.
List<List<List<List<double>>>> _buildInputTensor(Uint8List imageBytes) {
  final decoded = img.decodeImage(imageBytes);
  if (decoded == null) {
    throw Exception('Unable to decode the selected image.');
  }

  // Matches evaluate_tflite.py: EXIF orientation -> center square crop -> bilinear resize
  final oriented = img.bakeOrientation(decoded);
  final side = math.min(oriented.width, oriented.height);
  final left = (oriented.width - side) ~/ 2;
  final top = (oriented.height - side) ~/ 2;

  final cropped = img.copyCrop(
    oriented,
    x: left,
    y: top,
    width: side,
    height: side,
  );

  final resized = img.copyResize(
    cropped,
    width: ClassificationService.inputSize,
    height: ClassificationService.inputSize,
    interpolation: img.Interpolation.linear,
  );

  final rgb = (resized.format == img.Format.uint8 && resized.numChannels == 3)
      ? resized
      : resized.convert(format: img.Format.uint8, numChannels: 3);

  // EfficientNetV2B0 bakes rescaling into the graph: feed raw [0, 255] float32 RGB.
  return [
    List.generate(
      ClassificationService.inputSize,
          (y) => List.generate(
        ClassificationService.inputSize,
            (x) {
          final pixel = rgb.getPixel(x, y);
          return [
            pixel.r.toDouble(),
            pixel.g.toDouble(),
            pixel.b.toDouble(),
          ];
        },
        growable: false,
      ),
      growable: false,
    ),
  ];
}

class ClassificationService {
  static const int inputSize = 224;
  static const int expectedClasses = 6;
  static const String _modelAsset = 'assets/models/ecosort_model.tflite';
  static const String _labelsAsset = 'assets/models/labels.txt';

  Interpreter? _interpreter;
  Future<void>? _loadFuture;
  final List<String> _labels = [];

  bool get isReady =>
      _interpreter != null && _labels.length == expectedClasses;

  Future<void> loadModel() {
    if (isReady) return Future.value();
    _loadFuture ??= _loadModelInternal().catchError((Object error) {
      _loadFuture = null;
      throw error;
    });
    return _loadFuture!;
  }

  Future<void> _loadModelInternal() async {
    final labelsData = await rootBundle.loadString(_labelsAsset);
    final parsedLabels = labelsData
        .split('\n')
        .map((label) => label.trim().toLowerCase())
        .where((label) => label.isNotEmpty)
        .toList();

    if (parsedLabels.length != expectedClasses) {
      throw Exception(
        'Expected $expectedClasses labels in labels.txt, found ${parsedLabels.length}.',
      );
    }

    final interpreter = await Interpreter.fromAsset(_modelAsset);
    final inShape = interpreter.getInputTensor(0).shape;
    final outShape = interpreter.getOutputTensor(0).shape;

    if (inShape.length != 4 ||
        inShape[1] != inputSize ||
        inShape[2] != inputSize ||
        inShape[3] != 3) {
      interpreter.close();
      throw Exception('Unexpected input tensor shape: $inShape');
    }

    if (outShape.length != 2 || outShape[1] != parsedLabels.length) {
      interpreter.close();
      throw Exception(
        'Output tensor shape $outShape does not match ${parsedLabels.length} labels.',
      );
    }

    _interpreter?.close();
    _interpreter = interpreter;
    _labels
      ..clear()
      ..addAll(parsedLabels);
  }

  Future<ClassificationResult> classifyImage(File imageFile) async {
    if (!isReady) {
      await loadModel();
    }

    final imageBytes = await imageFile.readAsBytes();
    final input = await Isolate.run(() => _buildInputTensor(imageBytes));

    final numClasses = _labels.length;
    final output = [List<double>.filled(numClasses, 0.0)];

    final stopwatch = Stopwatch()..start();
    _interpreter!.run(input, output);
    stopwatch.stop();

    final rawScores = output[0];
    final predictions = <ClassScore>[
      for (int i = 0; i < numClasses; i++)
        ClassScore(
          category: _labels[i],
          confidence:
          rawScores[i].isFinite ? rawScores[i].clamp(0.0, 1.0).toDouble() : 0.0,
        ),
    ]..sort((a, b) => b.confidence.compareTo(a.confidence));

    return ClassificationResult(
      category: predictions.first.category,
      confidence: predictions.first.confidence,
      predictions: predictions,
      inferenceMs: stopwatch.elapsedMilliseconds,
    );
  }

  void dispose() {
    _interpreter?.close();
    _interpreter = null;
    _loadFuture = null;
  }
}