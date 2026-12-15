import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../integrations/bluetooth/bluetooth_integration.dart';
import 'assistance_service.dart';
import 'voice_service.dart';

class BluetoothService extends ChangeNotifier {
  BluetoothService._();

  static final BluetoothService instance = BluetoothService._();

  final BluetoothIntegrationImpl _bluetooth =
      BluetoothIntegrationImpl();

  bool isConnecting = false;

  bool get isConnected => _bluetooth.isConnected;

  int? distance;
  bool waterDetected = false;
  bool sosActive = false;

  String statusMessage = 'Not connected';

  StreamSubscription<List<int>>? _dataSubscription;

  final List<String> _speechQueue = [];

  bool _isSpeaking = false;

  String _lastDistanceLevel = 'unknown';
  bool _lastWaterState = false;
  bool _lastSosState = false;

  // Bluetooth connection
  Future<void> connect() async {
    if (isConnecting || isConnected) return;

    isConnecting = true;
    statusMessage = 'Searching for Blind Stick...';
    notifyListeners();

    try {
      final success = await _bluetooth.connect();

      if (success) {
        statusMessage = 'Connected to Blind Stick';

        await _dataSubscription?.cancel();

        _dataSubscription = _bluetooth.receivedData.listen(
          _handleReceivedData,
          onError: (error) {
            debugPrint('BLE STREAM ERROR: $error');
          },
        );

        resetAlertStates();
      } else {
        statusMessage = 'Connection failed';
      }
    } catch (e) {
      statusMessage = 'Connection failed: $e';
      debugPrint('BLE CONNECTION ERROR: $e');
    } finally {
      isConnecting = false;
      notifyListeners();
    }
  }

  // Determine distance danger level
  String _getDistanceLevel(int? value) {
    if (value == null || value < 0) {
      return 'unknown';
    }

    if (value < 50) {
      return 'danger';
    }

    if (value < 100) {
      return 'caution';
    }

    return 'safe';
  }

  // Receive Bluetooth sensor data
  void _handleReceivedData(List<int> data) {
    final message = String.fromCharCodes(data);

    debugPrint('SENSOR MESSAGE: $message');

    try {
      final parts = message.split(',');

      for (final part in parts) {
        final values = part.split(':');

        if (values.length != 2) continue;

        final key = values[0].trim();
        final value = values[1].trim();

        switch (key) {
          case 'D':
            final reading = int.parse(value);
            distance = reading == -1 ? null : reading;
            break;

          case 'W':
            waterDetected = value == '1';
            break;

          case 'S':
            sosActive = value == '1';
            break;
        }
      }

      notifyListeners();

      final assistanceActive =
          AssistanceService.instance.isActive;

      debugPrint('ASSISTANCE ACTIVE: $assistanceActive');

      // Reset alert states when assistance is disabled
      if (!assistanceActive) {
        _speechQueue.clear();

        _lastDistanceLevel = 'unknown';
        _lastWaterState = false;
        _lastSosState = false;

        return;
      }

      // Distance alerts
      final currentLevel = _getDistanceLevel(distance);

      if (currentLevel != _lastDistanceLevel) {
        if (currentLevel == 'caution') {
          _addSpeech('خلي بالك، فيه عائق أمامك');
        } else if (currentLevel == 'danger') {
          _addSpeech('تحذير، العائق قريب جداً');
        }
      }

      // Water alerts
      if (waterDetected && !_lastWaterState) {
        _addSpeech('انتبه، فيه مياه أمامك');
      }

      // SOS alerts
      if (sosActive && !_lastSosState) {
        _addSpeech('تم تفعيل حالة الطوارئ');
      }

      _lastDistanceLevel = currentLevel;
      _lastWaterState = waterDetected;
      _lastSosState = sosActive;

    } catch (e) {
      statusMessage = 'Invalid sensor data: $e';

      debugPrint('SENSOR DATA ERROR: $e');

      notifyListeners();
    }
  }

  // Add voice message
  void _addSpeech(String message) {
    if (!AssistanceService.instance.isActive) return;

    _speechQueue.add(message);

    debugPrint('SPEECH QUEUED: $message');

    unawaited(_processSpeechQueue());
  }

  // Process voice messages
  Future<void> _processSpeechQueue() async {
    if (_isSpeaking) return;

    _isSpeaking = true;

    try {
      await VoiceService.instance.initialize();

      while (_speechQueue.isNotEmpty) {
        if (!AssistanceService.instance.isActive) {
          _speechQueue.clear();
          break;
        }

        final message = _speechQueue.removeAt(0);

        debugPrint('SPEAKING: $message');

        await VoiceService.instance.speak(message);
      }
    } catch (e) {
      debugPrint('SPEECH ERROR: $e');
      _speechQueue.clear();
    } finally {
      _isSpeaking = false;
    }
  }

  // Reset alert states
  void resetAlertStates() {
    _lastDistanceLevel = 'unknown';
    _lastWaterState = false;
    _lastSosState = false;
  }

  // Disconnect Bluetooth
  Future<void> disconnect() async {
    await _dataSubscription?.cancel();

    _dataSubscription = null;

    await _bluetooth.disconnect();

    distance = null;
    waterDetected = false;
    sosActive = false;

    _speechQueue.clear();

    resetAlertStates();

    statusMessage = 'Not connected';

    notifyListeners();
  }

  @override
  void dispose() {
    _dataSubscription?.cancel();

    _bluetooth.disconnect();

    _speechQueue.clear();

    super.dispose();
  }
}