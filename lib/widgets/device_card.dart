import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../models/device_model.dart';

class DeviceCard extends StatelessWidget {
  final Device device;
  final VoidCallback onTap;

  const DeviceCard({super.key, required this.device, required this.onTap});

  IconData _iconForOs(String os) {
    final lower = os.toLowerCase();
    if (lower.contains('windows')) return Icons.laptop_windows;
    if (lower.contains('mac') || lower.contains('macos')) return Icons.laptop_mac;
    if (lower.contains('ios')) return Icons.phone_iphone;
    if (lower.contains('android')) return Icons.android;
    if (lower.contains('linux')) return Icons.computer;
    return Icons.devices;
  }

  @override
  Widget build(BuildContext context) {
    final name = device.label?.isNotEmpty == true
        ? device.label!
        : device.deviceType;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                _iconForOs(device.operatingSystem),
                color: AppColors.inkSecondary,
                size: 28,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppColors.inkPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: device.isEnabled
                              ? AppColors.primary
                              : AppColors.inkMuted,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        device.isEnabled ? 'Habilitado' : device.status,
                        style: TextStyle(
                          fontSize: 13,
                          color: device.isEnabled
                              ? AppColors.primary
                              : AppColors.inkSecondary,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.border, size: 20),
          ],
        ),
      ),
    );
  }
}
