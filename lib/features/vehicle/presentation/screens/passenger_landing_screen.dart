import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';
import '../../../../core/theme/app_colors.dart';
import '../controllers/vehicle_controller.dart';
import '../../domain/entities/vehicle_entity.dart';

class PassengerLandingScreen extends StatefulWidget {
  final String qrToken;

  const PassengerLandingScreen({
    super.key,
    required this.qrToken,
  });

  @override
  State<PassengerLandingScreen> createState() => _PassengerLandingScreenState();
}

class _PassengerLandingScreenState extends State<PassengerLandingScreen> {
  late final VehicleController _controller;
  final _familyPhoneController = TextEditingController();
  final List<String> _familyContacts = [];
  
  bool _isSharingLocation = false;
  Timer? _locationTimer;
  double _simulatedLat = 12.971598; // Default Bangalore Center
  double _simulatedLng = 77.594562;
  double _speed = 45.0; // km/h
  int _elapsedMinutes = 0;

  @override
  void initState() {
    super.initState();
    _controller = Get.find<VehicleController>();
    _controller.loadVehicle(widget.qrToken);
  }

  @override
  void dispose() {
    _locationTimer?.cancel();
    _familyPhoneController.dispose();
    super.dispose();
  }

  void _toggleLocationSharing(bool val) {
    setState(() {
      _isSharingLocation = val;
    });

    if (_isSharingLocation) {
      _startTracking();
    } else {
      _stopTracking();
    }
  }

  void _startTracking() {
    _locationTimer?.cancel();
    _locationTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
      // Simulate small path movement heading Northeast
      setState(() {
        _simulatedLat += 0.0003 + (timer.tick % 3) * 0.00005;
        _simulatedLng += 0.0004 - (timer.tick % 2) * 0.00003;
        _speed = 35.0 + (timer.tick % 5) * 4.5;
        _elapsedMinutes = timer.tick * 3 ~/ 60;
      });

      // Update location securely to Firestore
      try {
        FirebaseFirestore.instance
            .collection('vehicles_private')
            .doc(widget.qrToken)
            .update({
          'passenger_trip': {
            'latitude': _simulatedLat,
            'longitude': _simulatedLng,
            'speed': _speed,
            'isActive': true,
            'lastUpdated': FieldValue.serverTimestamp(),
            'notifiedContacts': _familyContacts,
          }
        });
      } catch (_) {}
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('🟢 Live GPS tracking active! Coordinates are sharing securely.'),
        backgroundColor: AppColors.alertLightsOn,
      ),
    );
  }

  void _stopTracking() {
    _locationTimer?.cancel();
    try {
      FirebaseFirestore.instance
          .collection('vehicles_private')
          .doc(widget.qrToken)
          .update({
        'passenger_trip.isActive': false,
      });
    } catch (_) {}

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('🔴 Location sharing terminated.'),
        backgroundColor: AppColors.alertWrongParking,
      ),
    );
  }

  void _addFamilyContact() {
    final phone = _familyPhoneController.text.trim();
    if (phone.isEmpty) return;
    
    final phoneRegex = RegExp(r'^\+?[0-9\-\s\(\)\.]{7,18}$');
    if (!phoneRegex.hasMatch(phone)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a valid phone number'),
          backgroundColor: AppColors.alertWrongParking,
        ),
      );
      return;
    }

    if (!_familyContacts.contains(phone)) {
      setState(() {
        _familyContacts.add(phone);
      });
      _familyPhoneController.clear();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Contact already added')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.darkBackground,
      appBar: AppBar(
        title: const Text('PASSENGER SAFETY PORTAL'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 24.0),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final bool isWide = constraints.maxWidth > 550;
                final double contentWidth = isWide ? 480 : constraints.maxWidth;

                return SizedBox(
                  width: contentWidth,
                  child: Obx(() {
                    if (_controller.isLoading.value) {
                      return const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            CircularProgressIndicator(color: AppColors.secondaryCyan),
                            SizedBox(height: 16),
                            Text('Loading secure driver details...', style: TextStyle(color: AppColors.textSecondary)),
                          ],
                        ),
                      );
                    }

                    if (_controller.errorMessage.value != null) {
                      return Center(
                        child: Column(
                          children: [
                            const Icon(Icons.error_outline, color: AppColors.alertWrongParking, size: 64),
                            const SizedBox(height: 16),
                            const Text('Secure Lookup Failed', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                            const SizedBox(height: 8),
                            Text(_controller.errorMessage.value!, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textSecondary)),
                          ],
                        ),
                      );
                    }

                    final vehicle = _controller.vehicle.value;
                    if (vehicle == null) {
                      return const Center(
                        child: Text('No details found for this cab token.', style: TextStyle(color: AppColors.textSecondary)),
                      );
                    }

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildCabHeaderCard(vehicle),
                        const SizedBox(height: 24),
                        _buildContactsCard(),
                        const SizedBox(height: 24),
                        _buildLiveTrackingCard(),
                        const SizedBox(height: 24),
                        _buildQuickAlertCard(vehicle),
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

  Widget _buildCabHeaderCard(VehicleEntity vehicle) {
    final driverName = vehicle.ownerName ?? 'Registered Driver';
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppColors.cardGradient,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.secondaryCyan.withValues(alpha: 0.3), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.secondaryCyan.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.local_taxi_rounded, color: AppColors.secondaryCyan, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('COMMERCIAL CAB VERIFIED', style: TextStyle(color: AppColors.secondaryCyan, fontWeight: FontWeight.bold, fontSize: 11, letterSpacing: 1.2)),
                    Text(vehicle.vehicleRegistration, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 20)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(color: AppColors.textMuted, thickness: 0.5),
          const SizedBox(height: 12),
          _buildDetailRow('Driver Name', driverName, Icons.person_rounded),
          const SizedBox(height: 8),
          _buildDetailRow('Cab Category', vehicle.vehicleType, Icons.drive_eta_rounded),
          if (vehicle.bloodType != null) ...[
            const SizedBox(height: 8),
            _buildDetailRow('Driver Blood Type', vehicle.bloodType!, Icons.bloodtype_rounded),
          ],
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: AppColors.textSecondary, size: 16),
        const SizedBox(width: 8),
        Text('$label: ', style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
        Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
      ],
    );
  }

  Widget _buildContactsCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppColors.cardGradient,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.primaryNeon.withValues(alpha: 0.15), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('1. EMERGENCIES - WHO SHOULD RECEIVE YOUR PATH?', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12, letterSpacing: 1.0)),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _familyPhoneController,
                  keyboardType: TextInputType.phone,
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                  decoration: InputDecoration(
                    hintText: 'Family phone e.g. +91 9876543210',
                    hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 13),
                    filled: true,
                    fillColor: Colors.black.withOpacity(0.3),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(color: AppColors.textMuted.withOpacity(0.2)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: AppColors.primaryNeon),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: _addFamilyContact,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  backgroundColor: AppColors.primaryNeon,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                child: const Icon(Icons.add_rounded),
              ),
            ],
          ),
          if (_familyContacts.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _familyContacts.map((contact) {
                return Chip(
                  label: Text(contact, style: const TextStyle(color: Colors.white, fontSize: 11)),
                  backgroundColor: AppColors.primaryNeon.withValues(alpha: 0.15),
                  deleteIcon: const Icon(Icons.cancel, size: 14, color: AppColors.emergencyRed),
                  onDeleted: () {
                    setState(() {
                      _familyContacts.remove(contact);
                    });
                  },
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                    side: BorderSide(color: AppColors.primaryNeon.withValues(alpha: 0.3)),
                  ),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildLiveTrackingCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppColors.cardGradient,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _isSharingLocation ? AppColors.alertLightsOn.withValues(alpha: 0.4) : AppColors.textMuted.withValues(alpha: 0.2), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('2. GPS SECURE TRACKING', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12, letterSpacing: 1.0)),
                  const SizedBox(height: 4),
                  Text(_isSharingLocation ? '🟢 ACTIVE LIVE TRACKING' : '⚪ TRACKING DEACTIVATED', style: TextStyle(color: _isSharingLocation ? AppColors.alertLightsOn : AppColors.textSecondary, fontSize: 10, fontWeight: FontWeight.bold)),
                ],
              ),
              Switch(
                value: _isSharingLocation,
                activeColor: AppColors.alertLightsOn,
                onChanged: _familyContacts.isEmpty
                    ? (val) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Please add at least one family contact first'),
                            backgroundColor: AppColors.alertWrongParking,
                          ),
                        );
                      }
                    : _toggleLocationSharing,
              ),
            ],
          ),
          if (_isSharingLocation) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.4),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.textMuted.withValues(alpha: 0.1)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('GPS Location coordinates:', style: TextStyle(color: AppColors.textSecondary, fontSize: 11)),
                      Text('${_speed.toStringAsFixed(1)} km/h', style: const TextStyle(color: AppColors.secondaryCyan, fontWeight: FontWeight.bold, fontSize: 11)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text('Latitude:  ${_simulatedLat.toStringAsFixed(6)}', style: const TextStyle(color: Colors.white, fontFamily: 'monospace', fontSize: 12)),
                  Text('Longitude: ${_simulatedLng.toStringAsFixed(6)}', style: const TextStyle(color: Colors.white, fontFamily: 'monospace', fontSize: 12)),
                  const SizedBox(height: 8),
                  const LinearProgressIndicator(color: AppColors.alertLightsOn, backgroundColor: AppColors.textMuted),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildQuickAlertCard(VehicleEntity vehicle) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppColors.cardGradient,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.emergencyRed.withValues(alpha: 0.2), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(color: AppColors.emergencyRed.withValues(alpha: 0.15), shape: BoxShape.circle),
                child: const Icon(Icons.warning_amber_rounded, color: AppColors.emergencyRed, size: 18),
              ),
              const SizedBox(width: 8),
              const Text('3. QUICK SHARE EMERGENCY LINK', style: TextStyle(color: AppColors.emergencyRed, fontWeight: FontWeight.bold, fontSize: 12)),
            ],
          ),
          const SizedBox(height: 12),
          const Text('Instantly share vehicle, registration plate, and live path via WhatsApp/SMS to your emergency family circle.', style: TextStyle(color: AppColors.textSecondary, fontSize: 12, height: 1.4)),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: _familyContacts.isEmpty
                ? null
                : () {
                    final text = 'I am taking a cab ride for safety. Vehicle Plate: ${vehicle.vehicleRegistration}. Driver Name: ${vehicle.ownerName ?? "Verified"}. Track my live path here: https://privacy--first.web.app/?token=${vehicle.qrToken}&role=passenger';
                    Get.dialog(
                      AlertDialog(
                        backgroundColor: AppColors.cardBg,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: AppColors.emergencyRed.withValues(alpha: 0.4))),
                        title: const Text('SHARE TRIP PATH DETAILS', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
                        content: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(color: Colors.black.withOpacity(0.3), borderRadius: BorderRadius.circular(8)),
                              child: Text(text, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12, height: 1.4)),
                            ),
                            const SizedBox(height: 16),
                            const Text('✅ Simulated WhatsApp and SMS notification triggered to emergency contacts.', style: TextStyle(color: AppColors.alertLightsOn, fontSize: 12, fontWeight: FontWeight.bold)),
                          ],
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Get.back(),
                            child: const Text('DISMISS', style: TextStyle(color: AppColors.textSecondary)),
                          )
                        ],
                      ),
                    );
                  },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.emergencyRed,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            icon: const Icon(Icons.share_rounded, size: 16),
            label: const Text('TRIGGER TRIP PATH BROADCAST'),
          ),
        ],
      ),
    );
  }
}
