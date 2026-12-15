import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_mjpeg/flutter_mjpeg.dart';

import '../models/detection_result.dart';
import 'detection_service.dart';
import 'yolo_onnx_service.dart';

class CameraFramePreprocessor extends MjpegPreprocessor {
  final YoloOnnxService _yolo = YoloOnnxService();

  bool _isProcessing = false;
  bool _isDisposed = false;

  DateTime _lastFrameTime =
      DateTime.fromMillisecondsSinceEpoch(0);

  static const Duration _frameInterval =
      Duration(milliseconds: 700);

  @override
  List<int>? process(List<int> frame) {
    if (_isDisposed || _isProcessing) return frame;

    final now = DateTime.now();

    if (now.difference(_lastFrameTime) < _frameInterval) {
      return frame;
    }

    _lastFrameTime = now;

    final frameBytes = Uint8List.fromList(frame);

    _isProcessing = true;

    unawaited(_analyzeFrame(frameBytes));

    return frame;
  }

  Future<void> _analyzeFrame(Uint8List frameBytes) async {
    try {
      await _yolo.initialize();

      if (_isDisposed) return;

      final detections =
          await _yolo.runOnImageBytes(frameBytes);

      if (_isDisposed || detections.isEmpty) return;

      for (final detection in detections) {
        DetectionService.instance.addResult(
          DetectionResult(
            label: detection.label,
            confidence: detection.confidence,
            direction: detection.direction,
          ),
        );
      }
    } catch (e) {
      debugPrint('YOLO Frame Error: $e');
    } finally {
      _isProcessing = false;
    }
  }

  Future<void> dispose() async {
    _isDisposed = true;
    await _yolo.dispose();
  }
}