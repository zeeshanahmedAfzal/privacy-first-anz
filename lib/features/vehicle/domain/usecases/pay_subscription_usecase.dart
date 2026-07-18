import 'package:equatable/equatable.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/vehicle_entity.dart';
import '../repositories/vehicle_repository.dart';

class PaySubscriptionUseCase implements UseCase<VehicleEntity, PaySubscriptionParams> {
  final VehicleRepository repository;

  PaySubscriptionUseCase(this.repository);

  @override
  Future<Result<Failure, VehicleEntity>> call(PaySubscriptionParams params) {
    return repository.processSubscriptionPayment(
      qrToken: params.qrToken,
      amount: params.amount,
    );
  }
}

class PaySubscriptionParams extends Equatable {
  final String qrToken;
  final double amount;

  const PaySubscriptionParams({
    required this.qrToken,
    required this.amount,
  });

  @override
  List<Object?> get props => [qrToken, amount];
}
