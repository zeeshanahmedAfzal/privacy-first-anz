import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// Manages FCM token lifecycle for the logged-in vehicle owner:
///   - Registers the token on login
///   - Refreshes token when FCM rotates it
///   - Removes stale tokens on logout
///
/// Tokens are stored in Firestore under:
///   /vehicles_private/{qrToken}/fcm_tokens/{token}
///   { token, platform, createdAt, lastSeen }
///
/// The GitHub Actions notify.js reads this subcollection and fans out FCM
/// push notifications to all registered devices.
class FcmTokenService {
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Call this after the owner successfully registers or logs in.
  /// Requests permission, fetches the current FCM token, and stores it.
  Future<void> registerToken({
    required String qrToken,
    String? webVapidKey,
  }) async {
    try {
      // Request notification permission from the browser / OS
      final settings = await _messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      if (settings.authorizationStatus != AuthorizationStatus.authorized &&
          settings.authorizationStatus != AuthorizationStatus.provisional) {
        // ignore: avoid_print
        print('[FcmTokenService] Notification permission denied');
        return;
      }

      // Fetch the token (vapidKey is required on web)
      String? token;
      if (webVapidKey != null && webVapidKey.isNotEmpty) {
        token = await _messaging.getToken(vapidKey: webVapidKey);
      } else {
        token = await _messaging.getToken();
      }

      if (token == null || token.isEmpty) {
        // ignore: avoid_print
        print('[FcmTokenService] Could not obtain FCM token');
        return;
      }

      await _saveToken(qrToken: qrToken, token: token);

      // Listen for token refresh and re-save automatically
      _messaging.onTokenRefresh.listen((newToken) async {
        await _saveToken(qrToken: qrToken, token: newToken);
      });
    } catch (e) {
      // Graceful failure — notifications won't work but app still functions
      // ignore: avoid_print
      print('[FcmTokenService] Error registering token: $e');
    }
  }

  /// Saves or updates a single FCM token document.
  Future<void> _saveToken({
    required String qrToken,
    required String token,
  }) async {
    final tokenRef = _firestore
        .collection('vehicles_private')
        .doc(qrToken)
        .collection('fcm_tokens')
        .doc(_tokenDocId(token));

    await tokenRef.set({
      'token': token,
      'platform': _platformName(),
      'createdAt': FieldValue.serverTimestamp(),
      'lastSeen': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    // Also write the primary fcmToken field for backward-compat with Cloud Functions
    await _firestore.collection('vehicles_private').doc(qrToken).set(
      {'fcmToken': token},
      SetOptions(merge: true),
    );

    // ignore: avoid_print
    print('[FcmTokenService] Token saved for $qrToken: ${token.substring(0, 12)}...');
  }

  /// Removes a specific token (e.g., on logout from this device).
  Future<void> removeToken({
    required String qrToken,
    required String token,
  }) async {
    try {
      await _firestore
          .collection('vehicles_private')
          .doc(qrToken)
          .collection('fcm_tokens')
          .doc(_tokenDocId(token))
          .delete();
    } catch (_) {}
  }

  /// Removes ALL tokens for this vehicle (full logout / account deletion).
  Future<void> removeAllTokens(String qrToken) async {
    try {
      final snapshot = await _firestore
          .collection('vehicles_private')
          .doc(qrToken)
          .collection('fcm_tokens')
          .get();
      final batch = _firestore.batch();
      for (final doc in snapshot.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
    } catch (_) {}
  }

  /// Creates a stable document ID from an FCM token (avoids special chars in doc ID).
  String _tokenDocId(String token) {
    // FCM tokens can be very long — hash-style short ID using hashCode
    return token.hashCode.toRadixString(36);
  }

  String _platformName() {
    // Flutter Web always runs in the browser
    return 'web';
  }
}
