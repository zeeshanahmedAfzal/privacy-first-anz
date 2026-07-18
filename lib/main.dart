import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:firebase_core/firebase_core.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'features/notifications/data/repositories/notification_repository_impl.dart';
import 'features/notifications/domain/usecases/send_notification_usecase.dart';
import 'features/vehicle/data/repositories/vehicle_repository_impl.dart';
import 'features/vehicle/domain/usecases/get_vehicle_details_usecase.dart';
import 'features/vehicle/domain/usecases/register_vehicle_usecase.dart';
import 'features/vehicle/domain/usecases/login_owner_usecase.dart';
import 'features/vehicle/domain/usecases/update_owner_profile_usecase.dart';
import 'features/vehicle/domain/usecases/pay_subscription_usecase.dart';
import 'features/vehicle/presentation/controllers/registration_controller.dart';
import 'features/vehicle/presentation/controllers/vehicle_controller.dart';
import 'features/vehicle/presentation/screens/registration_screen.dart';
import 'features/vehicle/presentation/screens/scanner_landing_screen.dart';
import 'features/vehicle/presentation/screens/passenger_landing_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: const FirebaseOptions(
      apiKey: "AIzaSyCfZTytwLhBaloCV7ZNK7xcb6eU_Zrmkzo",
      authDomain: "privacy--first.firebaseapp.com",
      projectId: "privacy--first",
      storageBucket: "privacy--first.firebasestorage.app",
      messagingSenderId: "501876744345",
      appId: "1:501876744345:web:295684f308102cf7a25808",
      measurementId: "G-ZV6YCFLB2X",
    ),
  );
  runApp(const PrivacyParkApp());
}

class PrivacyParkApp extends StatelessWidget {
  const PrivacyParkApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Instantiate concrete implementations of dependencies
    final vehicleRepository = VehicleRepositoryImpl();
    final notificationRepository = NotificationRepositoryImpl();

    final getVehicleDetails = GetVehicleDetailsUseCase(vehicleRepository);
    final sendNotification = SendNotificationUseCase(notificationRepository);
    final registerVehicle = RegisterVehicleUseCase(vehicleRepository);
    final loginOwner = LoginOwnerUseCase(vehicleRepository);
    final updateOwnerProfile = UpdateOwnerProfileUseCase(vehicleRepository);
    final paySubscription = PaySubscriptionUseCase(vehicleRepository);

    // Register GetX controllers globally for dependency injection
    Get.put(VehicleController(
      getVehicleDetails: getVehicleDetails,
      sendNotification: sendNotification,
    ));
    
    Get.put(RegistrationController(
      registerVehicle: registerVehicle,
      loginOwner: loginOwner,
      updateOwnerProfile: updateOwnerProfile,
      paySubscription: paySubscription,
      vehicleRepository: vehicleRepository,
    ));

    // Check if the URL contains a cryptographic scan token (Public QR Scan Flow)
    final String? qrTokenParam = Uri.base.queryParameters['token'];
    final String? roleParam = Uri.base.queryParameters['role'];

    Widget initialScreen;
    if (qrTokenParam != null && qrTokenParam.trim().isNotEmpty) {
      if (roleParam == 'passenger') {
        initialScreen = PassengerLandingScreen(qrToken: qrTokenParam);
      } else {
        initialScreen = ScannerLandingScreen(qrToken: qrTokenParam);
      }
    } else {
      initialScreen = const MainNavigationContainer();
    }

    return GetMaterialApp(
      title: 'Privacy First',
      theme: AppTheme.darkTheme,
      debugShowCheckedModeBanner: false,
      home: initialScreen,
    );
  }
}

class MainNavigationContainer extends StatelessWidget {
  const MainNavigationContainer({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8.0),
              decoration: BoxDecoration(
                color: AppColors.primaryNeon.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.primaryNeon.withValues(alpha: 0.4)),
              ),
              child: const Icon(Icons.shield_rounded, color: AppColors.secondaryCyan, size: 20),
            ),
            const SizedBox(width: 12),
            const Text(
              'PRIVACY FIRST',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, letterSpacing: 1.5),
            ),
          ],
        ),
      ),
      body: const RegistrationScreen(),
    );
  }
}

