import 'package:material_ui/material_ui.dart';
import '../core/constants/app_colors.dart';
import '../services/assistance_service.dart';
import '../services/voice_service.dart';
import '../services/bluetooth_service.dart';
import '../widgets/custom_button.dart';
import '../widgets/feature_card.dart';
import '../widgets/status_card.dart';
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Blind Stick Assistant'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Welcome!',
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                  color: AppColors.darkBlue,
                ),
              ),

              const SizedBox(height: 8),

              const Text(
                'Your smart mobility companion',
                style: TextStyle(
                  fontSize: 18,
                  color: AppColors.grey,
                ),
              ),

              const SizedBox(height: 25),

              // Assistance Mode
              AnimatedBuilder(
                animation: AssistanceService.instance,
                builder: (context, child) {
                  final isActive =
                      AssistanceService.instance.isActive;

                  return Column(
                    children: [
                      StatusCard(isActive: isActive),

                      const SizedBox(height: 18),

                      CustomButton(
                        text: isActive
                            ? 'Stop Assistance'
                            : 'Start Assistance',
                        icon: isActive
                            ? Icons.stop_circle
                            : Icons.play_circle,
                        color: isActive
                            ? AppColors.danger
                            : AppColors.primary,
                        semanticLabel: isActive
                            ? 'Stop assistance mode'
                            : 'Start assistance mode',
                        onPressed: () async {
                          AssistanceService.instance
                              .toggleAssistance();

                          final nowActive =
                              AssistanceService.instance.isActive;

                          await VoiceService.instance.speak(
                            nowActive
                                ? 'Assistance mode activated'
                                : 'Assistance mode stopped',
                          );
                        },
                      ),
                    ],
                  );
                },
              ),

              const SizedBox(height: 30),

              // Bluetooth Connection
              const Text(
                'Blind Stick Connection',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: AppColors.darkBlue,
                ),
              ),

              const SizedBox(height: 15),

              AnimatedBuilder(
                animation: BluetoothService.instance,
                builder: (context, child) {
                  final bluetooth =
                      BluetoothService.instance;

                  return Card(
                    elevation: 3,
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                bluetooth.isConnected
                                    ? Icons.bluetooth_connected
                                    : Icons.bluetooth_disabled,
                                size: 35,
                                color: bluetooth.isConnected
                                    ? Colors.green
                                    : AppColors.grey,
                              ),

                              const SizedBox(width: 12),

                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Bluetooth Status',
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight:
                                            FontWeight.bold,
                                      ),
                                    ),

                                    Text(
                                      bluetooth.statusMessage,
                                      style: const TextStyle(
                                        fontSize: 15,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),

                          const Divider(height: 30),

                          Text(
                            'Distance: ${bluetooth.distance == null ? 'Waiting for data' : '${bluetooth.distance} cm'}',
                            style: const TextStyle(fontSize: 17),
                          ),

                          const SizedBox(height: 12),

                          Text(
                            'Water Sensor: ${bluetooth.waterDetected ? 'Water detected' : 'No water detected'}',
                            style: const TextStyle(fontSize: 17),
                          ),

                          const SizedBox(height: 12),

                          Text(
                            'SOS Status: ${bluetooth.sosActive ? 'Active' : 'Inactive'}',
                            style: const TextStyle(fontSize: 17),
                          ),

                          const SizedBox(height: 20),

                          SizedBox(
                            width: double.infinity,
                            height: 55,
                            child: ElevatedButton.icon(
                              onPressed: bluetooth.isConnecting
                                  ? null
                                  : () async {
                                      if (bluetooth.isConnected) {
                                        await bluetooth.disconnect();
                                      } else {
                                        await bluetooth.connect();
                                      }
                                    },
                              icon: Icon(
                                bluetooth.isConnected
                                    ? Icons.bluetooth_disabled
                                    : Icons.bluetooth,
                              ),
                              label: Text(
                                bluetooth.isConnecting
                                    ? 'Connecting...'
                                    : bluetooth.isConnected
                                        ? 'Disconnect'
                                        : 'Connect Blind Stick',
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),

              const SizedBox(height: 30),

              // Main Features
              const Text(
                'Main Features',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: AppColors.darkBlue,
                ),
              ),

              const SizedBox(height: 15),

              FeatureCard(
                title: 'Camera Detection',
                description: 'View obstacle detection results',
                icon: Icons.camera_alt,
                color: AppColors.primary,
                semanticLabel: 'Camera detection screen',
                onTap: () {
                  Navigator.pushNamed(context, '/camera');
                },
              ),

              const SizedBox(height: 14),

              FeatureCard(
                title: 'Settings',
                description: 'Manage voice and app preferences',
                icon: Icons.settings,
                color: AppColors.darkBlue,
                semanticLabel: 'Application settings screen',
                onTap: () {
                  Navigator.pushNamed(context, '/settings');
                },
              ),

              const SizedBox(height: 14),

              FeatureCard(
                title: 'Emergency',
                description: 'View emergency assistance options',
                icon: Icons.emergency,
                color: AppColors.danger,
                semanticLabel: 'Emergency assistance screen',
                onTap: () {
                  Navigator.pushNamed(context, '/emergency');
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}