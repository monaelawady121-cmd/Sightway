import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../services/yolo_onnx_service.dart';
import '../services/voice_service.dart';

class YoloTestScreen extends StatefulWidget {
  const YoloTestScreen({super.key});

  @override
  State<YoloTestScreen> createState() => _YoloTestScreenState();
}

class _YoloTestScreenState extends State<YoloTestScreen> {
  final YoloOnnxService _yolo = YoloOnnxService();

  String _message = 'Press the button to test YOLO';
  String _voiceMessage = '';
  bool _loading = false;

  Future<void> testYolo() async {
    setState(() {
      _loading = true;
      _message = 'Loading model...';
      _voiceMessage = '';
    });

    try {
      await _yolo.initialize();

      final imageData =
          await rootBundle.load('assets/test_images/bus.jpg');

      final bytes = imageData.buffer.asUint8List(
        imageData.offsetInBytes,
        imageData.lengthInBytes,
      );

      final detections = await _yolo.runOnImageBytes(bytes);

      if (!mounted) return;

      if (detections.isEmpty) {
        setState(() {
          _message = 'No objects found above threshold.';
        });
        return;
      }

      final resultsText = detections.map((detection) {
        final confidence =
            (detection.confidence * 100).toStringAsFixed(1);

        return '${detection.label.toUpperCase()}\n'
            'Confidence: $confidence%\n'
            'Direction: ${detection.direction}';
      }).join('\n\n');

      final best = detections.reduce(
        (a, b) =>
            a.confidence >= b.confidence ? a : b,
      );

      setState(() {
        _message =
            'Inference completed!\n'
            'Objects detected: ${detections.length}\n\n'
            '$resultsText';

        _voiceMessage =
            '${best.label}, direction ${best.direction}';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _message = 'Error:\n$e';
      });
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  Future<void> readResult() async {
    if (_voiceMessage.isEmpty) return;

    await VoiceService.instance.initialize();
    await VoiceService.instance.speak(_voiceMessage);
  }

  @override
  void dispose() {
    _yolo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('YOLO Test'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            ElevatedButton(
              onPressed: _loading ? null : testYolo,
              child: Text(
                _loading ? 'Testing...' : 'Test YOLO on bus.jpg',
              ),
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: _voiceMessage.isEmpty ? null : readResult,
              icon: const Icon(Icons.volume_up),
              label: const Text('Read Result'),
            ),
            const SizedBox(height: 24),
            Expanded(
              child: SingleChildScrollView(
                child: SelectableText(
                  _message,
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}