import 'dart:async';
import '../models/detection_result.dart';
class DetectionService {
  DetectionService._();
  static final DetectionService instance =
      DetectionService._();
  final StreamController<DetectionResult> _controller =
      StreamController<DetectionResult>.broadcast();
  Stream<DetectionResult> get results => _controller.stream;
  void addResult(DetectionResult result) {
    if (!_controller.isClosed) {
      _controller.add(result);
    }
  }
  void clearResults() {
    // No detection result is added here.
  }
}