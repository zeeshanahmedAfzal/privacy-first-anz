import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/vehicle_entity.dart';
import '../repositories/vehicle_repository.dart';

class GetVehicleDetailsUseCase implements UseCase<VehicleEntity, String> {
  final VehicleRepository repository;

  GetVehicleDetailsUseCase(this.repository);

  @override
  Future<Result<Failure, VehicleEntity>> call(String qrToken) {
    return repository.getVehicleByToken(qrToken);
  }
}
