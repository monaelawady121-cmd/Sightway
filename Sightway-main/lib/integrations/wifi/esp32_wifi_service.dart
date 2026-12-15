import 'dart:async';
import 'dart:io';

import 'wifi_integration.dart';

class Esp32WifiService extends WifiIntegration {
  Esp32WifiService({
    this.streamUrl = 'http://10.67.163.149:81/stream',
  });

  final String streamUrl;

  bool _isConnected = false;

  HttpClient? _httpClient;
  StreamSubscription<List<int>>? _subscription;

  final StreamController<List<int>> _controller =
      StreamController<List<int>>.broadcast();

  @override
  bool get isConnected => _isConnected;

  @override
  Stream<List<int>> get receivedData => _controller.stream;

  @override
  Future<bool> connect() async {
    try {
      await disconnect();

      _httpClient = HttpClient()
        ..connectionTimeout = const Duration(seconds: 10);

      final request = await _httpClient!.getUrl(
        Uri.parse(streamUrl),
      );

      final response = await request.close()
          .timeout(const Duration(seconds: 15));

      if (response.statusCode != HttpStatus.ok) {
        _httpClient?.close(force: true);
        return false;
      }

      _isConnected = true;

      _subscription = response.listen(
        (data) {
          if (!_controller.isClosed) {
            _controller.add(List<int>.from(data));
          }
        },
        onError: (error) {
          _isConnected = false;
          if (!_controller.isClosed) {
            _controller.addError(error);
          }
        },
        onDone: () {
          _isConnected = false;
        },
      );

      return true;
    } catch (e) {
      _isConnected = false;
      _httpClient?.close(force: true);
      _httpClient = null;
      return false;
    }
  }

  @override
  Future<void> disconnect() async {
    _isConnected = false;

    await _subscription?.cancel();
    _subscription = null;

    _httpClient?.close(force: true);
    _httpClient = null;
  }
}