import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:privacy_park/main.dart';
import 'package:privacy_park/features/vehicle/presentation/screens/scanner_landing_screen.dart';
import 'package:privacy_park/features/vehicle/data/repositories/vehicle_repository_impl.dart';
import 'package:privacy_park/features/notifications/data/repositories/notification_repository_impl.dart';
import 'package:privacy_park/features/vehicle/domain/usecases/get_vehicle_details_usecase.dart';
import 'package:privacy_park/features/notifications/domain/usecases/send_notification_usecase.dart';
import 'package:privacy_park/features/vehicle/presentation/controllers/vehicle_controller.dart';

void main() {
  // Reset dependency injection between tests
  tearDown(() {
    Get.reset();
  });

  testWidgets('Privacy First registration screen load test (default flow)', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const PrivacyParkApp());
    await tester.pumpAndSettle();

    // Verify that the Registration Screen is loaded by default
    expect(find.textContaining('REGISTER NEW VEHICLE'), findsOneWidget);
  });

  testWidgets('Privacy First scanner landing screen load test', (WidgetTester tester) async {
    // Register required dependencies mock controllers
    final vehicleRepository = VehicleRepositoryImpl();
    final notificationRepository = NotificationRepositoryImpl();
    final getVehicleDetails = GetVehicleDetailsUseCase(vehicleRepository);
    final sendNotification = SendNotificationUseCase(notificationRepository);
    
    Get.put(VehicleController(
      getVehicleDetails: getVehicleDetails,
      sendNotification: sendNotification,
    ));

    // Pump ScannerLandingScreen directly to verify secure fetching layout
    await tester.pumpWidget(
      const GetMaterialApp(
        home: Scaffold(
          body: ScannerLandingScreen(qrToken: 'test-secure-qr-token-abc123xyz'),
        ),
      ),
    );

    // Verify that the landing screen shows fetching status initially
    expect(find.textContaining('Fetching vehicle information securely...'), findsOneWidget);
  });
}
