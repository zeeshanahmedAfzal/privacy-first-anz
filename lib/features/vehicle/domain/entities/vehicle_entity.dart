import 'package:equatable/equatable.dart';

class VehicleEntity extends Equatable {
  final String qrToken;
  final String vehicleRegistration;
  final String vehicleType;
  final String? bloodType;

  // Private owner & subscription details (loaded only upon owner dashboard auth)
  final String? ownerPhoneNumber;
  final String? ownerEmail;
  final String? password;
  final bool isPaid;
  final DateTime? renewalDueDate;
  final List<String>? emergencyContacts;
  final String? fcmToken;
  final String? ownerName;
  final String? vehicleCategory;
  final String? ownerUid;

  const VehicleEntity({
    required this.qrToken,
    required this.vehicleRegistration,
    required this.vehicleType,
    this.bloodType,
    this.ownerPhoneNumber,
    this.ownerEmail,
    this.password,
    this.isPaid = false,
    this.renewalDueDate,
    this.emergencyContacts,
    this.fcmToken,
    this.ownerName,
    this.vehicleCategory = 'personal',
    this.ownerUid,
  });

  VehicleEntity copyWith({
    String? qrToken,
    String? vehicleRegistration,
    String? vehicleType,
    String? bloodType,
    String? ownerPhoneNumber,
    String? ownerEmail,
    String? password,
    bool? isPaid,
    DateTime? renewalDueDate,
    List<String>? emergencyContacts,
    String? fcmToken,
    String? ownerName,
    String? vehicleCategory,
    String? ownerUid,
  }) {
    return VehicleEntity(
      qrToken: qrToken ?? this.qrToken,
      vehicleRegistration: vehicleRegistration ?? this.vehicleRegistration,
      vehicleType: vehicleType ?? this.vehicleType,
      bloodType: bloodType ?? this.bloodType,
      ownerPhoneNumber: ownerPhoneNumber ?? this.ownerPhoneNumber,
      ownerEmail: ownerEmail ?? this.ownerEmail,
      password: password ?? this.password,
      isPaid: isPaid ?? this.isPaid,
      renewalDueDate: renewalDueDate ?? this.renewalDueDate,
      emergencyContacts: emergencyContacts ?? this.emergencyContacts,
      fcmToken: fcmToken ?? this.fcmToken,
      ownerName: ownerName ?? this.ownerName,
      vehicleCategory: vehicleCategory ?? this.vehicleCategory,
      ownerUid: ownerUid ?? this.ownerUid,
    );
  }

  @override
  List<Object?> get props => [
        qrToken,
        vehicleRegistration,
        vehicleType,
        bloodType,
        ownerPhoneNumber,
        ownerEmail,
        password,
        isPaid,
        renewalDueDate,
        emergencyContacts,
        fcmToken,
        ownerName,
        vehicleCategory,
        ownerUid,
      ];
}
