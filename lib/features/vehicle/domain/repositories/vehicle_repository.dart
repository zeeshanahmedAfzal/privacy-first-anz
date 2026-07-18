import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/vehicle_entity.dart';

abstract class VehicleRepository {
  Future<Result<Failure, VehicleEntity>> getVehicleByToken(String qrToken);
  
  Future<Result<Failure, VehicleEntity>> registerVehicle({
    required String vehicleRegistration,
    required String vehicleType,
    String? bloodType,
    required List<String> emergencyContacts,
    required String email,
    required String ownerPhoneNumber,
    required String password,
    required bool isPaid,
    String? ownerName,
    String? vehicleCategory,
  });

  Future<Result<Failure, VehicleEntity>> loginOwner(String emailOrPhone, String password);
  
  Future<Result<Failure, VehicleEntity>> loginOwnerWithGoogle({
    required String idToken,
    required String accessToken,
  });

  Future<Result<Failure, VehicleEntity>> updateOwnerProfile({
    required String qrToken,
    required String email,
    required String phoneNumber,
    required List<String> emergencyContacts,
    String? bloodType,
  });

  Future<Result<Failure, VehicleEntity>> processSubscriptionPayment({
    required String qrToken,
    required double amount,
  });

  Future<Result<Failure, void>> updateFcmToken({
    required String qrToken,
    required String fcmToken,
  });
}
