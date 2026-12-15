import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_mjpeg/flutter_mjpeg.dart';

import '../models/detection_result.dart';
import '../services/detection_service.dart';
import '../services/voice_service.dart';
import '../services/camera_frame_preprocessor.dart';
import '../core/constants/app_colors.dart';

class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  final CameraFramePreprocessor _framePreprocessor =
      CameraFramePreprocessor();

  StreamSubscription<DetectionResult>? _subscription;

  final List<DetectionResult> _speechQueue = [];
  final Map<String, DateTime> _lastAnnounced = {};

  bool _isSpeaking = false;

  static const String cameraStreamUrl =
      'http://10.67.163.149:81/stream';

  @override
  void initState() {
    super.initState();

    _subscription = DetectionService.instance.results.listen(
      _handleDetection,
    );

    unawaited(VoiceService.instance.initialize());
  }

  void _handleDetection(DetectionResult result) {
    final key = '${result.label}_${result.direction}';
    final now = DateTime.now();

    final lastTime = _lastAnnounced[key];

    if (lastTime != null &&
        now.difference(lastTime) < const Duration(seconds: 4)) {
      return;
    }

    _lastAnnounced[key] = now;
    _speechQueue.add(result);

    unawaited(_processSpeechQueue());
  }

  Future<void> _processSpeechQueue() async {
    if (_isSpeaking) return;

    _isSpeaking = true;

    try {
      while (_speechQueue.isNotEmpty) {
        final result = _speechQueue.removeAt(0);

        await VoiceService.instance.speak(
          '${result.label}, ${result.direction}',
        );
      }
    } finally {
      _isSpeaking = false;
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _framePreprocessor.dispose();
    _speechQueue.clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Live Camera'),
      ),
      body: Column(
        children: [
          const SizedBox(height: 16),

          Expanded(
            child: Mjpeg(
              stream: cameraStreamUrl,
              isLive: true,
              fit: BoxFit.contain,
              width: double.infinity,
              height: 220,
              timeout: const Duration(seconds: 10),
              preprocessor: _framePreprocessor,
              loading: (context) => const Center(
                child: CircularProgressIndicator(),
              ),
              error: (context, error, stack) => Center(
                child: Text('Camera connection failed: $error'),
              ),
            ),
          ),

          StreamBuilder<DetectionResult>(
            stream: DetectionService.instance.results,
            builder: (context, snapshot) {
              if (!snapshot.hasData) {
                return const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('Waiting for detections...'),
                );
              }

              final result = snapshot.data!;

              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Text(
                        result.label,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text('Direction: ${result.direction}'),
                      Text(
                        'Confidence: '
                        '${(result.confidence * 100).toStringAsFixed(1)}%',
                      ),
                    ],
                  ),
                ),
              );
            },
          ),

          const SizedBox(height: 16),
        ],
      ),
    );
  }
}