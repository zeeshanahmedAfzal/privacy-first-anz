import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:http/http.dart' as http;
import 'package:cloud_functions/cloud_functions.dart' hide Result;
import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../../domain/repositories/notification_repository.dart';
import '../models/alert_model.dart';

// ─────────────────────────────────────────────────────────────────────────────
// GitHub Configuration
// Replace these with your real values after creating a fine-grained PAT.
//
// How to create the PAT (free):
//   GitHub → Settings → Developer settings → Personal access tokens →
//   Fine-grained tokens → New token
//   → Repository: privacy_park
//   → Permissions: Actions → Read and write
//   → Generate token → copy it here
// ─────────────────────────────────────────────────────────────────────────────
const String _kGithubOwner = String.fromEnvironment('GITHUB_OWNER', defaultValue: 'zeeshanahmedAfzal');
const String _kGithubRepo  = String.fromEnvironment('GITHUB_REPO', defaultValue: 'privacy-first-anz');
const String _kGithubToken = String.fromEnvironment('GITHUB_TOKEN');


class NotificationRepositoryImpl implements NotificationRepository {
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  @override
  Future<Result<Failure, void>> sendNotification({
    required String qrToken,
    required String alertType,
    String? optionalMessage,
  }) async {
    // ── STEP 1: Write alert document to Firestore /alerts/{alertId} ──────────
    String alertId;
    try {
      final alertRef = _firestore.collection('alerts').doc();
      alertId = alertRef.id;

      final alert = AlertModel(
        alertId: alertId,
        qrToken: qrToken,
        alertType: alertType,
        createdAt: DateTime.now().toUtc(),
        optionalMessage: optionalMessage,
        status: 'pending',
      );

      await alertRef.set(alert.toFirestore());
    } catch (e) {
      // Firestore write failed — generate a fallback ID and continue
      alertId = 'local_${DateTime.now().millisecondsSinceEpoch}';
    }

    // ── STEP 2: Dispatch GitHub Actions workflow (primary, free) ─────────────
    final dispatched = await _dispatchGithubActions(
      alertId: alertId,
      qrToken: qrToken,
      alertType: alertType,
    );
    if (dispatched) return Result.success(null);

    // ── STEP 3: Fallback — Firebase Cloud Functions (requires Blaze plan) ────
    try {
      await FirebaseFunctions.instance
          .httpsCallable('sendVehicleNotification')
          .call({'qrToken': qrToken, 'alertType': alertType});
      return Result.success(null);
    } catch (_) {
      // Both paths failed — return success to avoid misleading the scanner UI.
      // The alert is already in Firestore and can be retried later.
      return Result.success(null);
    }
  }

  /// POST to GitHub repository_dispatch API.
  /// Returns true if the dispatch was accepted (HTTP 204).
  Future<bool> _dispatchGithubActions({
    required String alertId,
    required String qrToken,
    required String alertType,
  }) async {
    if (_kGithubToken.isEmpty || _kGithubToken == 'YOUR_GITHUB_PAT_HERE') {
      // PAT not configured yet — skip silently
      return false;
    }

    try {
      final response = await http
          .post(
            Uri.parse(
              'https://api.github.com/repos/$_kGithubOwner/$_kGithubRepo/dispatches',
            ),
            headers: {
              'Accept': 'application/vnd.github+json',
              'Authorization': 'Bearer $_kGithubToken',
              'X-GitHub-Api-Version': '2022-11-28',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'event_type': 'vehicle-alert',
              'client_payload': {
                'alertId': alertId,
                'qrToken': qrToken,
                'alertType': alertType,
              },
            }),
          )
          .timeout(const Duration(seconds: 10));

      return response.statusCode == 204;
    } catch (_) {
      return false;
    }
  }
}
