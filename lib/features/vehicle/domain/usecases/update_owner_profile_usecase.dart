import 'package:equatable/equatable.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/vehicle_entity.dart';
import '../repositories/vehicle_repository.dart';

class UpdateOwnerProfileUseCase implements UseCase<VehicleEntity, UpdateOwnerProfileParams> {
  final VehicleRepository repository;

  UpdateOwnerProfileUseCase(this.repository);

  @override
  Future<Result<Failure, VehicleEntity>> call(UpdateOwnerProfileParams params) {
    return repository.updateOwnerProfile(
      qrToken: params.qrToken,
      email: params.email,
      phoneNumber: params.phoneNumber,
      emergencyContacts: params.emergencyContacts,
      bloodType: params.bloodType,
    );
  }
}

class UpdateOwnerProfileParams extends Equatable {
  final String qrToken;
  final String email;
  final String phoneNumber;
  final List<String> emergencyContacts;
  final String? bloodType;

  const UpdateOwnerProfileParams({
    required this.qrToken,
    required this.email,
    required this.phoneNumber,
    required this.emergencyContacts,
    this.bloodType,
  });

  @override
  List<Object?> get props => [
        qrToken,
        email,
        phoneNumber,
        emergencyContacts,
        bloodType,
      ];
}
