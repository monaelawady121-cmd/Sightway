import 'package:material_ui/material_ui.dart';
import '../core/constants/app_colors.dart';
class StatusCard extends StatelessWidget {
  final bool isActive;
  const StatusCard({
    super.key,
    required this.isActive,
  });
  @override
  Widget build(BuildContext context) {
    final Color statusColor =
        isActive ? AppColors.success : AppColors.warning;
    final String statusText =
        isActive ? 'Assistance Active' : 'Assistance Inactive';
    return Semantics(
      liveRegion: true,
      label: 'Assistance status: $statusText',
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: statusColor,
            width: 2,
          ),
        ),
        child: Column(
          children: [
            Icon(
              isActive
                  ? Icons.check_circle
                  : Icons.pause_circle,
              color: statusColor,
              size: 48,
            ),
            const SizedBox(height: 12),
            Text(
              statusText,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: statusColor,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              isActive
                  ? 'Assistance mode is enabled'
                  : 'Press Start to enable assistance',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                color: AppColors.darkBlue,
              ),
            ),
          ],
        ),
      ),
    );
  }
}