import 'dart:typed_data';

import 'package:flutter_onnxruntime/flutter_onnxruntime.dart';
import 'package:image/image.dart' as img;

class YoloDetection {
  final int classId;
  final String label;
  final double confidence;
  final String direction;

  // Coordinates normalized between 0 and 1.
  final List<double> box;

  const YoloDetection({
    required this.classId,
    required this.label,
    required this.confidence,
    required this.direction,
    required this.box,
  });
}

class YoloOnnxService {
  static const String modelPath = 'assets/models/yolo26n-320.onnx';
  static const int inputSize = 320;
  static const double confidenceThreshold = 0.45;

  static const List<String> labels = [
    'person', 'bicycle', 'car', 'motorcycle', 'airplane',
    'bus', 'train', 'truck', 'boat', 'traffic light',
    'fire hydrant', 'stop sign', 'parking meter', 'bench', 'bird',
    'cat', 'dog', 'horse', 'sheep', 'cow',
    'elephant', 'bear', 'zebra', 'giraffe', 'backpack',
    'umbrella', 'handbag', 'tie', 'suitcase', 'frisbee',
    'skis', 'snowboard', 'sports ball', 'kite', 'baseball bat',
    'baseball glove', 'skateboard', 'surfboard', 'tennis racket',
    'bottle', 'wine glass', 'cup', 'fork', 'knife',
    'spoon', 'bowl', 'banana', 'apple', 'sandwich',
    'orange', 'broccoli', 'carrot', 'hot dog', 'pizza',
    'donut', 'cake', 'chair', 'couch', 'potted plant',
    'bed', 'dining table', 'toilet', 'tv', 'laptop',
    'mouse', 'remote', 'keyboard', 'cell phone', 'microwave',
    'oven', 'toaster', 'sink', 'refrigerator', 'book',
    'clock', 'vase', 'scissors', 'teddy bear', 'hair drier',
    'toothbrush',
  ];

  final OnnxRuntime _runtime = OnnxRuntime();

  OrtSession? _session;

  bool get isInitialized => _session != null;

  Future<void> initialize() async {
    if (_session != null) return;

    _session = await _runtime.createSessionFromAsset(modelPath);
  }

  Future<List<YoloDetection>> runOnImageBytes(
    Uint8List imageBytes,
  ) async {
    final session = _session;

    if (session == null) {
      throw StateError('Initialize YOLO before running inference');
    }

    final original = img.decodeImage(imageBytes);

    if (original == null) {
      throw Exception('Could not decode image');
    }

    // Same letterbox preprocessing used in the notebook.
    final width = original.width;
    final height = original.height;

    final scale = (inputSize / width < inputSize / height)
        ? inputSize / width
        : inputSize / height;

    final resizedWidth = (width * scale + 0.5).toInt();
    final resizedHeight = (height * scale + 0.5).toInt();

    final left = (inputSize - resizedWidth) ~/ 2;
    final top = (inputSize - resizedHeight) ~/ 2;

    final resized = img.copyResize(
      original,
      width: resizedWidth,
      height: resizedHeight,
      interpolation: img.Interpolation.linear,
    );

    final canvas = img.Image(
      width: inputSize,
      height: inputSize,
      numChannels: 3,
    );

    img.fill(canvas, color: img.ColorRgb8(114, 114, 114));

    img.compositeImage(
      canvas,
      resized,
      dstX: left,
      dstY: top,
    );

    // RGB, normalized, NCHW.
    final planeSize = inputSize * inputSize;
    final inputData = Float32List(3 * planeSize);

    for (int y = 0; y < inputSize; y++) {
      for (int x = 0; x < inputSize; x++) {
        final pixel = canvas.getPixel(x, y);
        final index = y * inputSize + x;

        inputData[index] = pixel.r.toDouble() / 255.0;
        inputData[planeSize + index] =
            pixel.g.toDouble() / 255.0;
        inputData[2 * planeSize + index] =
            pixel.b.toDouble() / 255.0;
      }
    }

    final inputTensor = await OrtValue.fromList(
      inputData,
      [1, 3, inputSize, inputSize],
    );

    Map<String, OrtValue>? outputs;

    try {
      outputs = await session.run({
        'images': inputTensor,
      });

      final outputTensor = outputs['output0'];

      if (outputTensor == null) {
        throw Exception('YOLO output0 was not returned');
      }

      final values = (await outputTensor.asFlattenedList())
          .map((value) => (value as num).toDouble())
          .toList();

      return _postprocess(
        values,
        left: left,
        top: top,
        resizedWidth: resizedWidth,
        resizedHeight: resizedHeight,
      );
    } finally {
      await inputTensor.dispose();

      if (outputs != null) {
        for (final tensor in outputs.values) {
          await tensor.dispose();
        }
      }
    }
  }

  List<YoloDetection> _postprocess(
    List<double> values, {
    required int left,
    required int top,
    required int resizedWidth,
    required int resizedHeight,
  }) {
    if (values.length != 1800) {
      throw Exception(
        'Unexpected YOLO output size: ${values.length}',
      );
    }

    final detections = <YoloDetection>[];

    // Each prediction contains 6 values:
    // x1, y1, x2, y2, confidence, class ID.
    for (int i = 0; i < values.length; i += 6) {
      final x1 = values[i];
      final y1 = values[i + 1];
      final x2 = values[i + 2];
      final y2 = values[i + 3];
      final score = values[i + 4];
      final classValue = values[i + 5];

      final row = [
        x1, y1, x2, y2, score, classValue,
      ];

      if (row.any((value) => !value.isFinite)) {
        continue;
      }

      if (score < confidenceThreshold || score > 1) {
        continue;
      }

      if (classValue != classValue.roundToDouble()) {
        continue;
      }

      final classId = classValue.toInt();

      if (classId < 0 || classId >= labels.length) {
        continue;
      }

      // Restore coordinates after letterbox preprocessing.
      final normalizedX1 =
          ((x1 - left) / resizedWidth).clamp(0.0, 1.0);
      final normalizedY1 =
          ((y1 - top) / resizedHeight).clamp(0.0, 1.0);
      final normalizedX2 =
          ((x2 - left) / resizedWidth).clamp(0.0, 1.0);
      final normalizedY2 =
          ((y2 - top) / resizedHeight).clamp(0.0, 1.0);

      if (normalizedX2 <= normalizedX1 ||
          normalizedY2 <= normalizedY1) {
        continue;
      }

      final center =
          (normalizedX1 + normalizedX2) / 2;

      final direction = center < 0.33
          ? 'LEFT'
          : center > 0.67
              ? 'RIGHT'
              : 'CENTER';

      detections.add(
        YoloDetection(
          classId: classId,
          label: labels[classId],
          confidence: score,
          direction: direction,
          box: [
            normalizedX1,
            normalizedY1,
            normalizedX2,
            normalizedY2,
          ],
        ),
      );
    }

    return detections;
  }

  Future<void> dispose() async {
    final session = _session;
    _session = null;

    if (session != null) {
      await session.close();
    }
  }
}