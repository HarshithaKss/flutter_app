import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

import '../models/inference_result.dart';

/// TFLite inference service for document classification.
///
/// Model: model_qad_int8.tflite
/// Architecture: MobileNetV2 QAD INT8
/// Input:  [1, 224, 224, 3] uint8
/// Output: [1, 9]           uint8
/// Dequantization: value * 0.00390625 + 0  (scale=1/256, zero_point=0)
/// Post-processing: softmax on dequantized logits → probabilities
class TFLiteService {
  static const String _modelPath = 'assets/model_qad_int8.tflite';

  static const List<String> classLabels = [
    'Magazine Cover',
    'Movie Poster',
    'book',
    'business_cards',
    'direction_traffic_signs',
    'government_ids',
    'maps',
    'menu',
    'newspaper',
  ];

  static const double _dequantScale = 0.00390625; // 1/256
  static const int _dequantZeroPoint = 0;

  static const int _inputSize = 224;
  static const int _numClasses = 9;

  Interpreter? _interpreter;
  bool _isLoaded = false;

  bool get isLoaded => _isLoaded;

  /// Load the TFLite model from assets.
  Future<void> loadModel() async {
    try {
      final options = InterpreterOptions()..threads = 4;
      _interpreter = await Interpreter.fromAsset(
        _modelPath,
        options: options,
      );
      _isLoaded = true;
      // Allocate tensors once
      _interpreter!.allocateTensors();
    } catch (e) {
      _isLoaded = false;
      rethrow;
    }
  }

  /// Runs inference on the given image bytes (JPEG/PNG).
  /// Returns [ClassificationResult] with all scores and timing.
  Future<ClassificationResult> classify(Uint8List imageBytes) async {
    if (!_isLoaded || _interpreter == null) {
      throw StateError('Model not loaded. Call loadModel() first.');
    }

    // ── 1. Decode & Resize ───────────────────────────────────────────────
    final img.Image? decoded = img.decodeImage(imageBytes);
    if (decoded == null) throw Exception('Failed to decode image.');

    final img.Image resized = img.copyResize(
      decoded,
      width: _inputSize,
      height: _inputSize,
      interpolation: img.Interpolation.linear,
    );

    // ── 2. Build uint8 input tensor [1, 224, 224, 3] ─────────────────────
    // tflite_flutter expects List<List<List<List<int>>>> for uint8 input
    final input = List.generate(
      1,
      (_) => List.generate(
        _inputSize,
        (y) => List.generate(
          _inputSize,
          (x) {
            final pixel = resized.getPixel(x, y);
            return [
              pixel.r.toInt(),
              pixel.g.toInt(),
              pixel.b.toInt(),
            ];
          },
        ),
      ),
    );

    // ── 3. Prepare output buffer [1, 9] uint8 ────────────────────────────
    final output = List.generate(1, (_) => List<int>.filled(_numClasses, 0));

    // ── 4. Run inference with timing ─────────────────────────────────────
    final stopwatch = Stopwatch()..start();
    _interpreter!.run(input, output);
    stopwatch.stop();
    final inferenceTimeMs = stopwatch.elapsedMilliseconds;

    // ── 5. Dequantize: float = (uint8_val - zero_point) * scale ─────────
    final rawOutput = output[0]; // List<int> of 9 values
    final dequantized = rawOutput
        .map((v) => (v - _dequantZeroPoint) * _dequantScale)
        .toList();

    // ── 6. Softmax ────────────────────────────────────────────────────────
    final probabilities = _softmax(dequantized);

    // ── 7. Build ClassScore list ──────────────────────────────────────────
    final allScores = List.generate(_numClasses, (i) {
      return ClassScore(
        className: classLabels[i],
        confidence: probabilities[i],
        icon: classIcon(classLabels[i]),
      );
    });

    // ── 8. Find top prediction ────────────────────────────────────────────
    int topIdx = 0;
    double topConf = probabilities[0];
    for (int i = 1; i < probabilities.length; i++) {
      if (probabilities[i] > topConf) {
        topConf = probabilities[i];
        topIdx = i;
      }
    }

    return ClassificationResult(
      topClass: classLabels[topIdx],
      topConfidence: topConf,
      inferenceTimeMs: inferenceTimeMs,
      allScores: allScores,
      thumbnailBytes: imageBytes,
      timestamp: DateTime.now(),
    );
  }

  /// Numerically stable softmax.
  List<double> _softmax(List<double> logits) {
    final maxVal = logits.reduce(math.max);
    final exps = logits.map((v) => math.exp(v - maxVal)).toList();
    final sumExp = exps.reduce((a, b) => a + b);
    return exps.map((e) => e / sumExp).toList();
  }

  void dispose() {
    _interpreter?.close();
    _interpreter = null;
    _isLoaded = false;
  }
}
