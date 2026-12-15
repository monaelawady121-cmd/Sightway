import '../../models/detection_result.dart';
abstract class YoloIntegration {
  Future<void> initialize();
  Stream<DetectionResult> get detectionResults;
  Future<void> dispose();
}