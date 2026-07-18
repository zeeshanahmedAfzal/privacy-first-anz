import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../core/theme/app_colors.dart';
import '../controllers/vehicle_controller.dart';
import '../widgets/emergency_assist_panel.dart';
import '../widgets/quick_alert_grid.dart';
import '../widgets/vehicle_header.dart';

class ScannerLandingScreen extends StatefulWidget {
  final String qrToken;

  const ScannerLandingScreen({
    super.key,
    required this.qrToken,
  });

  @override
  State<ScannerLandingScreen> createState() => _ScannerLandingScreenState();
}

class _ScannerLandingScreenState extends State<ScannerLandingScreen> {
  late final VehicleController _controller;
  Worker? _worker;

  @override
  void initState() {
    super.initState();
    _controller = Get.find<VehicleController>();
    
    // Load vehicle details
    _controller.loadVehicle(widget.qrToken);

    // Listen to changes in alertStatus (replaces BlocListener)
    _worker = ever(_controller.alertStatus, (status) {
      if (status == AlertStatus.sent) {
        _showSuccessDialog(context);
      } else if (status == AlertStatus.error) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_controller.alertErrorMessage.value ?? 'Failed to send alert'),
            backgroundColor: AppColors.alertWrongParking,
          ),
        );
      }
    });
  }

  @override
  void dispose() {
    _worker?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 24.0),
            child: LayoutBuilder(
              builder: (context, constraints) {
                // Constrain width on wide screens/web contexts for premium presentation
                final bool isWide = constraints.maxWidth > 550;
                final double contentWidth = isWide ? 480 : constraints.maxWidth;

                return SizedBox(
                  width: contentWidth,
                  child: Obx(() {
                    if (_controller.isLoading.value) {
                      return const Center(
                        child: Padding(
                          padding: EdgeInsets.symmetric(vertical: 60.0),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              CircularProgressIndicator(color: AppColors.primaryNeon),
                              SizedBox(height: 16.0),
                              Text(
                                'Fetching vehicle information securely...',
                                style: TextStyle(color: AppColors.textSecondary),
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    if (_controller.errorMessage.value != null) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 40.0),
                          child: Column(
                            children: [
                              const Icon(
                                Icons.error_outline_rounded,
                                color: AppColors.alertWrongParking,
                                size: 64.0,
                              ),
                              const SizedBox(height: 16.0),
                              Text(
                                'Lookup Failed',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 8.0),
                              Text(
                                _controller.errorMessage.value!,
                                textAlign: TextAlign.center,
                                style: const TextStyle(color: AppColors.textSecondary),
                              ),
                              const SizedBox(height: 24.0),
                              ElevatedButton(
                                onPressed: () {
                                  _controller.loadVehicle(widget.qrToken);
                                },
                                child: const Text('Try Again'),
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    if (_controller.vehicle.value == null) {
                      return const Center(
                        child: Text(
                          'No vehicle details available.',
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                      );
                    }

                    final vehicle = _controller.vehicle.value!;
                    final isAlertSending = _controller.alertStatus.value == AlertStatus.sending;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // 1. Vehicle Header
                        VehicleHeader(vehicle: vehicle),
                        const SizedBox(height: 24.0),

                        // 2. Quick Alerts Section
                        QuickAlertGrid(
                          isSending: isAlertSending,
                          onAlertSelected: (alertType) {
                            _controller.sendAlert(widget.qrToken, alertType);
                          },
                        ),
                        const SizedBox(height: 24.0),

                        // 3. Emergency Assist Panel
                        EmergencyAssistPanel(
                          bloodType: vehicle.bloodType,
                          isSending: isAlertSending,
                          onTriggerEmergency: () {
                            _showEmergencyWarningDialog(context, () {
                              _controller.sendAlert(widget.qrToken, 'Emergency Assist');
                            });
                          },
                        ),
                        const SizedBox(height: 24.0),

                        // Footer Branding
                        Center(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.shield_rounded,
                                size: 16,
                                color: AppColors.textMuted.withOpacity(0.8),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Privacy Protected by Privacy First',
                                style: TextStyle(
                                  color: AppColors.textMuted.withOpacity(0.8),
                                  fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      );
                    }),
                  );
                },
              ),
            ),
          ),
        ),
      );
    }
  
    void _showSuccessDialog(BuildContext context) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return Dialog(
            backgroundColor: AppColors.cardBg,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20.0),
              side: BorderSide(
                color: AppColors.primaryNeon.withOpacity(0.5),
                width: 1.5,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Animated checkmark
                  Container(
                    padding: const EdgeInsets.all(16.0),
                    decoration: const BoxDecoration(
                      color: Color(0x1F34C759),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_circle_rounded,
                      color: AppColors.alertLightsOn,
                      size: 56.0,
                    ),
                  ),
                  const SizedBox(height: 20.0),
                  Text(
                    _controller.lastSentAlert.value == 'Emergency Assist'
                        ? 'Emergency Alert Dispatched'
                        : 'Alert Dispatched',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 12.0),
                  Text(
                    _controller.lastSentAlert.value == 'Emergency Assist'
                        ? 'CRITICAL ALERT: The vehicle owner and all emergency contacts have been notified immediately.'
                        : 'The owner has been notified. Your contact info and identity remain 100% private.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: AppColors.textSecondary,
                          fontSize: 14.0,
                        ),
                  ),
                  const SizedBox(height: 24.0),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        _controller.resetAlertStatus();
                        Navigator.of(dialogContext).pop();
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryNeon,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.0),
                        ),
                      ),
                      child: const Text('Close'),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    }
  
    void _showEmergencyWarningDialog(BuildContext context, VoidCallback onProceed) {
      showDialog(
        context: context,
        barrierDismissible: true,
        builder: (dialogContext) {
          return Dialog(
            backgroundColor: AppColors.cardBg,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20.0),
              side: BorderSide(
                color: AppColors.emergencyRed.withOpacity(0.5),
                width: 1.5,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16.0),
                    decoration: BoxDecoration(
                      color: AppColors.emergencyRed.withOpacity(0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.gavel_rounded,
                      color: AppColors.emergencyRed,
                      size: 40.0,
                    ),
                  ),
                  const SizedBox(height: 20.0),
                  Text(
                    'LAW ENFORCEMENT WARNING',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: AppColors.emergencyRed,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.0,
                        ),
                  ),
                  const SizedBox(height: 12.0),
                  const Text(
                    'Fake emergency alerts are punishable by law. Proceeding will trigger simulated notifications to the emergency contacts, and log diagnostic info to be sent to authorities (local police). Only proceed if this is a real emergency.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13.0,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 24.0),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.of(dialogContext).pop(),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: AppColors.textMuted),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12.0),
                            ),
                          ),
                          child: const Text('CANCEL', style: TextStyle(color: AppColors.textSecondary)),
                        ),
                      ),
                      const SizedBox(width: 12.0),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () {
                            Navigator.of(dialogContext).pop();
                            onProceed();
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.emergencyRed,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12.0),
                            ),
                          ),
                          child: const Text('PROCEED'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      );
    }
  }
