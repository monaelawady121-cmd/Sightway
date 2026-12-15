import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';
import 'app.dart';
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await requestBluetoothPermissions();
  runApp(const BlindStickApp());
}
Future<void> requestBluetoothPermissions() async {
  final permissions = await [
    Permission.bluetoothScan,
    Permission.bluetoothConnect,
    Permission.locationWhenInUse,
  ].request();
  final denied = permissions.values.any(
    (status) => status.isDenied || status.isPermanentlyDenied,
  );
  if (denied) {
    debugPrint('Some Bluetooth permissions were not granted.');
  }
}