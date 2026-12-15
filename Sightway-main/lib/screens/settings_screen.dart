import 'package:material_ui/material_ui.dart';
import '../core/constants/app_colors.dart';
import '../services/voice_service.dart';
import '../widgets/custom_button.dart';
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() =>
      _SettingsScreenState();
}
class _SettingsScreenState extends State<SettingsScreen> {
  bool voiceEnabled = true;
  double speechRate = 0.45;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text(
              'Voice Settings',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: AppColors.darkBlue,
              ),
            ),
            const SizedBox(height: 25),
            SwitchListTile(
              contentPadding: const EdgeInsets.all(12),
              title: const Text(
                'Voice Assistance',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              subtitle: const Text(
                'Enable or disable spoken messages',
                style: TextStyle(fontSize: 16),
              ),
              value: voiceEnabled,
              onChanged: (value) async {
                setState(() {
                  voiceEnabled = value;
                });
                await VoiceService.instance.setEnabled(value);
              },
            ),
            const SizedBox(height: 30),
            const Text(
              'Speech Speed',
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
                color: AppColors.darkBlue,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Current speed: ${speechRate.toStringAsFixed(2)}',
              style: const TextStyle(fontSize: 17),
            ),
            Slider(
              value: speechRate,
              min: 0.2,
              max: 0.8,
              divisions: 6,
              activeColor: AppColors.primary,
              label: speechRate.toStringAsFixed(2),
              onChanged: voiceEnabled
                  ? (value) {
                      setState(() {
                        speechRate = value;
                      });
                    }
                  : null,
              onChangeEnd: voiceEnabled
                  ? (value) async {
                      await VoiceService.instance
                          .setSpeechRate(value);
                    }
                  : null,
            ),
            const SizedBox(height: 30),
            CustomButton(
              text: 'Test Voice',
              icon: Icons.volume_up,
              semanticLabel: 'Test voice assistance',
              onPressed: () async {
                if (voiceEnabled) {
                  await VoiceService.instance.speak(
                    'Welcome to Blind Stick Assistant',
                  );
                }
              },
            ),
            const SizedBox(height: 20),
            const Text(
              'More settings will be added later.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                color: AppColors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }
}