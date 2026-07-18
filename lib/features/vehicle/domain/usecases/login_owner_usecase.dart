import 'package:equatable/equatable.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/vehicle_entity.dart';
import '../repositories/vehicle_repository.dart';

class LoginOwnerUseCase implements UseCase<VehicleEntity, LoginOwnerParams> {
  final VehicleRepository repository;

  LoginOwnerUseCase(this.repository);

  @override
  Future<Result<Failure, VehicleEntity>> call(LoginOwnerParams params) {
    return repository.loginOwner(params.emailOrPhone, params.password);
  }
}

class LoginOwnerParams extends Equatable {
  final String emailOrPhone;
  final String password;

  const LoginOwnerParams({
    required this.emailOrPhone,
    required this.password,
  });

  @override
  List<Object?> get props => [emailOrPhone, password];
}
