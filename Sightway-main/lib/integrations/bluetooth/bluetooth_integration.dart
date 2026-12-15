import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
abstract class BluetoothIntegration {
  bool get isConnected;
  Stream<List<int>> get receivedData;
  Future<bool> connect();
  Future<void> disconnect();
}
class BluetoothIntegrationImpl implements BluetoothIntegration {
  static const String deviceName = 'BlindStick';

  static final Guid serviceUUID = Guid(
    '6e400001-b5a3-f393-e0a9-e50e24dcca9e',
  );
  static final Guid dataUUID = Guid(
    '6e400003-b5a3-f393-e0a9-e50e24dcca9e',
  );
  BluetoothDevice? _device;
  BluetoothCharacteristic? _dataCharacteristic;

  final StreamController<List<int>> _dataController =
      StreamController<List<int>>.broadcast();

  StreamSubscription<List<int>>? _notificationSubscription;

  @override
  bool get isConnected => _device?.isConnected ?? false;

  @override
  Stream<List<int>> get receivedData => _dataController.stream;

  @override
  Future<bool> connect() async {
    try {
      debugPrint('BLE: Starting scan...');

      await FlutterBluePlus.stopScan();

      await FlutterBluePlus.startScan(
        withServices: [serviceUUID],
        timeout: const Duration(seconds: 15),
      );

      final results = await FlutterBluePlus.scanResults
          .firstWhere((results) => results.any((result) {
                final name = result.device.advName.isNotEmpty
                    ? result.device.advName
                    : result.device.platformName;

                return name == deviceName ||
                    result.advertisementData.serviceUuids
                        .contains(serviceUUID);
              }))
          .timeout(const Duration(seconds: 18));

      await FlutterBluePlus.stopScan();

      final result = results.firstWhere((item) {
        final name = item.device.advName.isNotEmpty
            ? item.device.advName
            : item.device.platformName;

        return name == deviceName ||
            item.advertisementData.serviceUuids.contains(serviceUUID);
      });

      _device = result.device;

      debugPrint('BLE: Device found: ${_device!.platformName}');
      debugPrint('BLE: Connecting...');

      await _device!.connect();

      debugPrint('BLE: Connected successfully');

      final services = await _device!.discoverServices();

      debugPrint('BLE: Services discovered: ${services.length}');

      final service = services.firstWhere(
        (item) => item.uuid == serviceUUID,
        orElse: () => throw Exception('BLE service UUID not found'),
      );

      _dataCharacteristic = service.characteristics.firstWhere(
        (item) => item.uuid == dataUUID,
        orElse: () => throw Exception('BLE data characteristic not found'),
      );

      debugPrint('BLE: Characteristic found');

      await _notificationSubscription?.cancel();

      _notificationSubscription =
          _dataCharacteristic!.onValueReceived.listen(
        (value) {
          debugPrint('BLE DATA: ${String.fromCharCodes(value)}');
          _dataController.add(value);
        },
        onError: (error) {
          debugPrint('BLE notification error: $error');
        },
      );

      await _dataCharacteristic!.setNotifyValue(true);

      debugPrint('BLE: Notifications enabled');

      return true;
    } catch (e, stackTrace) {
      debugPrint('BLE CONNECTION ERROR: $e');
      debugPrint('BLE STACK TRACE: $stackTrace');

      await FlutterBluePlus.stopScan();

      await _notificationSubscription?.cancel();
      _notificationSubscription = null;

      try {
        await _device?.disconnect();
      } catch (_) {}

      _device = null;
      _dataCharacteristic = null;

      return false;
    }
  }

  @override
  Future<void> disconnect() async {
    await _notificationSubscription?.cancel();
    _notificationSubscription = null;

    await _device?.disconnect();

    _device = null;
    _dataCharacteristic = null;

    debugPrint('BLE: Disconnected');
  }
}