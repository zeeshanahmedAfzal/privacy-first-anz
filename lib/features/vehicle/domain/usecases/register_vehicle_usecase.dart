import 'package:equatable/equatable.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/vehicle_entity.dart';
import '../repositories/vehicle_repository.dart';

class RegisterVehicleUseCase implements UseCase<VehicleEntity, RegisterVehicleParams> {
  final VehicleRepository repository;

  RegisterVehicleUseCase(this.repository);

  @override
  Future<Result<Failure, VehicleEntity>> call(RegisterVehicleParams params) {
    return repository.registerVehicle(
      vehicleRegistration: params.vehicleRegistration,
      vehicleType: params.vehicleType,
      bloodType: params.bloodType,
      emergencyContacts: params.emergencyContacts,
      email: params.email,
      ownerPhoneNumber: params.ownerPhoneNumber,
      password: params.password,
      isPaid: params.isPaid,
      ownerName: params.ownerName,
      vehicleCategory: params.vehicleCategory,
    );
  }
}

class RegisterVehicleParams extends Equatable {
  final String vehicleRegistration;
  final String vehicleType;
  final String? bloodType;
  final List<String> emergencyContacts;
  final String email;
  final String ownerPhoneNumber;
  final String password;
  final bool isPaid;
  final String? ownerName;
  final String? vehicleCategory;

  const RegisterVehicleParams({
    required this.vehicleRegistration,
    required this.vehicleType,
    this.bloodType,
    required this.emergencyContacts,
    required this.email,
    required this.ownerPhoneNumber,
    required this.password,
    required this.isPaid,
    this.ownerName,
    this.vehicleCategory,
  });

  @override
  List<Object?> get props => [
        vehicleRegistration,
        vehicleType,
        bloodType,
        emergencyContacts,
        email,
        ownerPhoneNumber,
        password,
        isPaid,
        ownerName,
        vehicleCategory,
      ];
}
