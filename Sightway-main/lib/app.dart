import 'package:material_ui/material_ui.dart';
import 'screens/yolo_test_screen.dart';
import 'core/theme/app_theme.dart';
import 'screens/home_screen.dart';
import 'screens/camera_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/emergency_screen.dart';
class BlindStickApp extends StatelessWidget {
  const BlindStickApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Blind Stick Assistant',
      theme: AppTheme.lightTheme,
      initialRoute: '/',
  routes: {
  '/': (context) => const HomeScreen(),
  '/camera': (context) => const CameraScreen(),
  '/settings': (context) => const SettingsScreen(),
  '/emergency': (context) => const EmergencyScreen(),
  '/yolo-test': (context) => const YoloTestScreen(),
},
    );
  }
}
