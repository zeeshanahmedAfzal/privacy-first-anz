import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents an alert submitted by a scanner when they scan a vehicle QR code.
/// Written to Firestore /alerts/{alertId} immediately when the scanner taps an alert.
class AlertModel {
  final String alertId;
  final String qrToken;
  final String alertType;
  final DateTime createdAt;
  final String? optionalMessage;
  final String status; // 'pending' | 'notified' | 'failed'

  const AlertModel({
    required this.alertId,
    required this.qrToken,
    required this.alertType,
    required this.createdAt,
    this.optionalMessage,
    this.status = 'pending',
  });

  Map<String, dynamic> toFirestore() => {
        'alertId': alertId,
        'qrToken': qrToken,
        'alertType': alertType,
        'createdAt': Timestamp.fromDate(createdAt),
        if (optionalMessage != null && optionalMessage!.isNotEmpty)
          'optionalMessage': optionalMessage,
        'status': status,
      };

  factory AlertModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return AlertModel(
      alertId: data['alertId'] as String? ?? doc.id,
      qrToken: data['qrToken'] as String,
      alertType: data['alertType'] as String,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      optionalMessage: data['optionalMessage'] as String?,
      status: data['status'] as String? ?? 'pending',
    );
  }
}
