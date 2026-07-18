import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/vehicle_entity.dart';

class VehicleHeader extends StatelessWidget {
  final VehicleEntity vehicle;

  const VehicleHeader({
    super.key,
    required this.vehicle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24.0),
      decoration: BoxDecoration(
        gradient: AppColors.cardGradient,
        borderRadius: BorderRadius.circular(24.0),
        border: Border.all(
          color: AppColors.primaryNeon.withValues(alpha: 0.2),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryNeon.withValues(alpha: 0.1),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          // Privacy First branding chip
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 5.0),
            decoration: BoxDecoration(
              color: AppColors.primaryNeon.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20.0),
              border: Border.all(
                color: AppColors.primaryNeon.withValues(alpha: 0.3),
                width: 1,
              ),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.shield_rounded, color: AppColors.secondaryCyan, size: 14),
                SizedBox(width: 6),
                Text(
                  'PRIVACY FIRST — VEHICLE INFO',
                  style: TextStyle(
                    color: AppColors.secondaryCyan,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.0,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20.0),

          // Vehicle Icon Avatar
          Container(
            padding: const EdgeInsets.all(16.0),
            decoration: BoxDecoration(
              color: AppColors.primaryNeon.withValues(alpha: 0.1),
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.primaryNeon.withValues(alpha: 0.4),
                width: 1,
              ),
            ),
            child: Icon(
              _getVehicleIcon(vehicle.vehicleType),
              color: AppColors.secondaryCyan,
              size: 48.0,
            ),
          ),
          const SizedBox(height: 14.0),

          // Vehicle Type label
          Text(
            vehicle.vehicleType.toUpperCase(),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.secondaryCyan,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.5,
                ),
          ),
          const SizedBox(height: 12.0),

          // Styled Registration Plate
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 10.0),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(12.0),
              border: Border.all(
                color: AppColors.textMuted.withValues(alpha: 0.3),
                width: 1,
              ),
            ),
            child: Text(
              vehicle.vehicleRegistration,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: 2.5,
                    color: AppColors.textPrimary,
                  ),
            ),
          ),
          const SizedBox(height: 20.0),

          // Details grid row — Blood Type + Privacy note
          Row(
            children: [
              // Blood Group Card
              if (vehicle.bloodType != null &&
                  vehicle.bloodType!.isNotEmpty &&
                  vehicle.bloodType != 'Not Specified')
                Expanded(
                  child: _infoChip(
                    context: context,
                    icon: Icons.favorite_rounded,
                    iconColor: AppColors.emergencyRed,
                    borderColor: AppColors.emergencyRed,
                    label: 'BLOOD GROUP',
                    value: vehicle.bloodType!,
                    valueColor: AppColors.emergencyRed,
                  ),
                ),

              if (vehicle.bloodType != null &&
                  vehicle.bloodType!.isNotEmpty &&
                  vehicle.bloodType != 'Not Specified')
                const SizedBox(width: 12.0),

              // QR Token Anonymity info
              Expanded(
                child: _infoChip(
                  context: context,
                  icon: Icons.lock_rounded,
                  iconColor: AppColors.primaryNeon,
                  borderColor: AppColors.primaryNeon,
                  label: 'IDENTITY',
                  value: 'PROTECTED',
                  valueColor: AppColors.primaryNeon,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12.0),

          // Scan prompt message
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12.0),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.03),
              borderRadius: BorderRadius.circular(12.0),
              border: Border.all(
                color: AppColors.textMuted.withValues(alpha: 0.1),
                width: 1,
              ),
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.info_outline_rounded, color: AppColors.textMuted, size: 14),
                SizedBox(width: 8),
                Flexible(
                  child: Text(
                    'Use the options below to alert the vehicle owner. Your identity stays private.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                      height: 1.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoChip({
    required BuildContext context,
    required IconData icon,
    required Color iconColor,
    required Color borderColor,
    required String label,
    required String value,
    required Color valueColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 10.0),
      decoration: BoxDecoration(
        color: iconColor.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(
          color: borderColor.withValues(alpha: 0.4),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: iconColor, size: 16.0),
          const SizedBox(width: 8.0),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 9,
                  letterSpacing: 0.8,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                value,
                style: TextStyle(
                  color: valueColor,
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  IconData _getVehicleIcon(String type) {
    final lower = type.toLowerCase();
    if (lower.contains('electric') || lower.contains('ev')) {
      return Icons.electric_car_rounded;
    } else if (lower.contains('suv')) {
      return Icons.directions_car_rounded;
    } else if (lower.contains('car') || lower.contains('sedan') || lower.contains('hatchback')) {
      return Icons.directions_car_rounded;
    } else if (lower.contains('bike') || lower.contains('scooter') || lower.contains('moto')) {
      return Icons.two_wheeler_rounded;
    } else if (lower.contains('truck') || lower.contains('lorry')) {
      return Icons.local_shipping_rounded;
    }
    return Icons.qr_code_scanner_rounded;
  }
}
