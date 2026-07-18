import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';

abstract class NotificationRepository {
  Future<Result<Failure, void>> sendNotification({
    required String qrToken,
    required String alertType,
    String? optionalMessage,
  });
}
