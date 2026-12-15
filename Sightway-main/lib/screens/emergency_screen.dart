import 'package:material_ui/material_ui.dart';
import 'package:geolocator/geolocator.dart';

import '../core/constants/app_colors.dart';
import '../services/voice_service.dart';
import '../services/location_service.dart';

class EmergencyScreen extends StatefulWidget {
  const EmergencyScreen({super.key});

  @override
  State<EmergencyScreen> createState() => _EmergencyScreenState();
}

class _EmergencyScreenState extends State<EmergencyScreen> {
  final LocationService locationService = LocationService();

  Position? currentPosition;
  bool isLoading = false;
  String locationMessage = 'Location has not been requested yet.';
  String? mapLink;

  Future<void> getLocation() async {
    setState(() {
      isLoading = true;
      locationMessage = 'Getting your location...';
    });

    try {
      Position? position =
          await locationService.getCurrentLocation();

      if (!mounted) return;

      if (position == null) {
        setState(() {
          locationMessage =
              'Location unavailable. Check GPS and permissions.';
          currentPosition = null;
          mapLink = null;
        });
      } else {
        setState(() {
          currentPosition = position;
          locationMessage = 'Location obtained successfully.';
          mapLink =
              locationService.getGoogleMapsLink(position);
        });

        VoiceService.instance.speak(
          'Your location has been obtained successfully.',
        );
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        locationMessage = 'Unable to get location. Please try again.';
        currentPosition = null;
        mapLink = null;
      });
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Emergency Assistance'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Icon(
                Icons.emergency,
                size: 90,
                color: AppColors.danger,
              ),

              const SizedBox(height: 20),

              const Text(
                'Emergency Support',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: AppColors.darkBlue,
                ),
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 15),

              const Text(
                'Emergency features will help the user '
                'request assistance and share their location.',
                style: TextStyle(
                  fontSize: 18,
                  color: AppColors.grey,
                ),
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 30),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.lightTeal,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  children: [
                    const Icon(
                      Icons.location_on,
                      size: 45,
                      color: AppColors.primary,
                    ),

                    const SizedBox(height: 10),

                    const Text(
                      'GPS Location',
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                        color: AppColors.darkBlue,
                      ),
                    ),

                    const SizedBox(height: 8),

                    Text(
                      locationMessage,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 16),
                    ),

                    if (currentPosition != null) ...[
                      const SizedBox(height: 12),

                      Text(
                        'Latitude: ${currentPosition!.latitude}',
                        textAlign: TextAlign.center,
                      ),

                      Text(
                        'Longitude: ${currentPosition!.longitude}',
                        textAlign: TextAlign.center,
                      ),

                      const SizedBox(height: 8),

                      SelectableText(
                        mapLink ?? '',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.primary,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ],

                    const SizedBox(height: 15),

                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: isLoading ? null : getLocation,
                        icon: isLoading
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.my_location),
                        label: Text(
                          isLoading
                              ? 'Getting Location...'
                              : 'Get Current Location',
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: AppColors.danger,
                    width: 2,
                  ),
                ),
                child: const Column(
                  children: [
                    Icon(
                      Icons.contact_phone,
                      size: 45,
                      color: AppColors.danger,
                    ),

                    SizedBox(height: 10),

                    Text(
                      'Emergency Contacts',
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                        color: AppColors.darkBlue,
                      ),
                    ),

                    SizedBox(height: 8),

                    Text(
                      'Emergency contacts have not been configured.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 16),
                    ),
                  ],
                ),
              ),

              const Spacer(),

              SizedBox(
                width: double.infinity,
                height: 65,
                child: ElevatedButton.icon(
                  onPressed: () {
                    VoiceService.instance.speak(
                      'Emergency service is not connected yet',
                    );

                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Emergency service is not connected yet.',
                        ),
                      ),
                    );
                  },
                  icon: const Icon(
                    Icons.info_outline,
                    size: 27,
                  ),
                  label: const Text(
                    'Emergency Setup',
                    style: TextStyle(fontSize: 20),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.danger,
                    foregroundColor: AppColors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}