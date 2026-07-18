import 'package:equatable/equatable.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../repositories/notification_repository.dart';

class SendNotificationUseCase implements UseCase<void, SendNotificationParams> {
  final NotificationRepository repository;

  SendNotificationUseCase(this.repository);

  @override
  Future<Result<Failure, void>> call(SendNotificationParams params) {
    return repository.sendNotification(
      qrToken: params.qrToken,
      alertType: params.alertType,
    );
  }
}

class SendNotificationParams extends Equatable {
  final String qrToken;
  final String alertType;

  const SendNotificationParams({
    required this.qrToken,
    required this.alertType,
  });

  @override
  List<Object?> get props => [qrToken, alertType];
}
