import 'package:material_ui/material_ui.dart';
class AssistanceService extends ChangeNotifier {
  AssistanceService._();
  static final AssistanceService instance =
      AssistanceService._();
  bool _isActive = false;
  bool get isActive => _isActive;
  void startAssistance() {
    _isActive = true;
    notifyListeners();
  }
  void stopAssistance() {
    _isActive = false;
    notifyListeners();
  }
  void toggleAssistance() {
    _isActive = !_isActive;
    notifyListeners();
  }
}