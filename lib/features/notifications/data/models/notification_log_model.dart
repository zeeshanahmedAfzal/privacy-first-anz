import 'package:cloud_firestore/cloud_firestore.dart';

/// Delivery channel through which a notification was attempted.
enum NotificationChannel { push, email, sms }

/// Result of a notification delivery attempt.
enum NotificationStatus { sent, failed, skipped }

/// Represents a single notification delivery attempt, stored in
/// Firestore /notification_logs/{logId} by the GitHub Actions runner.
class NotificationLogModel {
  final String notificationId;
  final String alertId;
  final String vehicleId; // qrToken — the vehicle's identifier
  final String ownerUid;
  final NotificationChannel channel;
  final NotificationStatus status;
  final DateTime timestamp;
  final String? error; // only present if status == failed

  const NotificationLogModel({
    required this.notificationId,
    required this.alertId,
    required this.vehicleId,
    required this.ownerUid,
    required this.channel,
    required this.status,
    required this.timestamp,
    this.error,
  });

  Map<String, dynamic> toFirestore() => {
        'notificationId': notificationId,
        'alertId': alertId,
        'vehicleId': vehicleId,
        'ownerUid': ownerUid,
        'channel': channel.name,
        'status': status.name,
        'timestamp': Timestamp.fromDate(timestamp),
        if (error != null) 'error': error,
      };

  factory NotificationLogModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return NotificationLogModel(
      notificationId: data['notificationId'] as String? ?? doc.id,
      alertId: data['alertId'] as String,
      vehicleId: data['vehicleId'] as String,
      ownerUid: data['ownerUid'] as String? ?? '',
      channel: NotificationChannel.values.firstWhere(
        (c) => c.name == data['channel'],
        orElse: () => NotificationChannel.push,
      ),
      status: NotificationStatus.values.firstWhere(
        (s) => s.name == data['status'],
        orElse: () => NotificationStatus.failed,
      ),
      timestamp: (data['timestamp'] as Timestamp).toDate(),
      error: data['error'] as String?,
    );
  }
}
