import 'package:get/get.dart';
import '../../domain/entities/vehicle_entity.dart';
import '../../domain/usecases/get_vehicle_details_usecase.dart';
import '../../../notifications/domain/usecases/send_notification_usecase.dart';

enum AlertStatus { initial, sending, sent, error }

class VehicleController extends GetxController {
  final GetVehicleDetailsUseCase getVehicleDetails;
  final SendNotificationUseCase sendNotification;

  VehicleController({
    required this.getVehicleDetails,
    required this.sendNotification,
  });

  // Reactive state observables
  final RxBool isLoading = false.obs;
  final RxnString errorMessage = RxnString();
  final Rxn<VehicleEntity> vehicle = Rxn<VehicleEntity>();
  
  final Rx<AlertStatus> alertStatus = AlertStatus.initial.obs;
  final RxnString alertErrorMessage = RxnString();
  final RxnString lastSentAlert = RxnString();

  Future<void> loadVehicle(String qrToken) async {
    isLoading.value = true;
    errorMessage.value = null;
    vehicle.value = null;

    final result = await getVehicleDetails(qrToken);

    result.fold(
      (failure) {
        isLoading.value = false;
        errorMessage.value = failure.message;
      },
      (data) {
        isLoading.value = false;
        vehicle.value = data;
      },
    );
  }

  Future<void> sendAlert(String qrToken, String alertType) async {
    alertStatus.value = AlertStatus.sending;
    alertErrorMessage.value = null;
    lastSentAlert.value = alertType;

    final result = await sendNotification(
      SendNotificationParams(
        qrToken: qrToken,
        alertType: alertType,
      ),
    );

    result.fold(
      (failure) {
        alertStatus.value = AlertStatus.error;
        alertErrorMessage.value = failure.message;
      },
      (_) {
        alertStatus.value = AlertStatus.sent;
      },
    );
  }
  
  void resetAlertStatus() {
    alertStatus.value = AlertStatus.initial;
    alertErrorMessage.value = null;
    lastSentAlert.value = null;
  }
}
