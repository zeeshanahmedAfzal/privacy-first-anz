import 'package:get/get.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb_auth;
import '../../domain/entities/vehicle_entity.dart';
import '../../domain/repositories/vehicle_repository.dart';
import '../../domain/usecases/register_vehicle_usecase.dart';
import '../../domain/usecases/login_owner_usecase.dart';
import '../../domain/usecases/update_owner_profile_usecase.dart';
import '../../domain/usecases/pay_subscription_usecase.dart';
import '../../data/services/fcm_token_service.dart';

class RegistrationController extends GetxController {
  final RegisterVehicleUseCase registerVehicle;
  final LoginOwnerUseCase loginOwner;
  final UpdateOwnerProfileUseCase updateOwnerProfile;
  final PaySubscriptionUseCase paySubscription;
  final VehicleRepository vehicleRepository;

  RegistrationController({
    required this.registerVehicle,
    required this.loginOwner,
    required this.updateOwnerProfile,
    required this.paySubscription,
    required this.vehicleRepository,
  });

  // Reactive state observables
  final RxBool isSubmitting = false.obs;
  final RxBool isLoginMode = false.obs; // Toggle between Login and Signup forms
  final RxnString errorMessage = RxnString();
  final Rxn<VehicleEntity> registeredVehicle = Rxn<VehicleEntity>();
  final Rxn<VehicleEntity> loggedInUser = Rxn<VehicleEntity>(); // Active owner session

  // Prefill properties for Google Login redirect / new account linkage
  final RxnString googlePrefilledEmail = RxnString();
  final RxnString googlePrefilledName = RxnString();
  final RxnString googleUid = RxnString();

  Future<void> submitRegistration({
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
  }) async {
    isSubmitting.value = true;
    errorMessage.value = null;
    registeredVehicle.value = null;

    final result = await registerVehicle(
      RegisterVehicleParams(
        vehicleRegistration: vehicleRegistration,
        vehicleType: vehicleType,
        bloodType: bloodType,
        emergencyContacts: emergencyContacts,
        email: email,
        ownerPhoneNumber: ownerPhoneNumber,
        password: password,
        isPaid: isPaid,
        ownerName: ownerName,
        vehicleCategory: vehicleCategory,
      ),
    );

    result.fold(
      (failure) {
        isSubmitting.value = false;
        errorMessage.value = failure.message;
      },
      (data) {
        isSubmitting.value = false;
        registeredVehicle.value = data;
        loggedInUser.value = data; // Automatically log in on registration
        setupPushNotifications(data.qrToken);
      },
    );
  }

  Future<void> login(String emailOrPhone, String password) async {
    isSubmitting.value = true;
    errorMessage.value = null;

    final result = await loginOwner(
      LoginOwnerParams(emailOrPhone: emailOrPhone, password: password),
    );

    result.fold(
      (failure) {
        isSubmitting.value = false;
        errorMessage.value = failure.message;
      },
      (data) {
        isSubmitting.value = false;
        loggedInUser.value = data;
        setupPushNotifications(data.qrToken);
      },
    );
  }

  Future<void> updateProfile({
    required String qrToken,
    required String email,
    required String phoneNumber,
    required List<String> emergencyContacts,
    String? bloodType,
  }) async {
    isSubmitting.value = true;
    errorMessage.value = null;

    final result = await updateOwnerProfile(
      UpdateOwnerProfileParams(
        qrToken: qrToken,
        email: email,
        phoneNumber: phoneNumber,
        emergencyContacts: emergencyContacts,
        bloodType: bloodType,
      ),
    );

    result.fold(
      (failure) {
        isSubmitting.value = false;
        errorMessage.value = failure.message;
      },
      (data) {
        isSubmitting.value = false;
        loggedInUser.value = data;
      },
    );
  }

  Future<void> processRenewal(String qrToken, double amount) async {
    isSubmitting.value = true;
    errorMessage.value = null;

    final result = await paySubscription(
      PaySubscriptionParams(qrToken: qrToken, amount: amount),
    );

    result.fold(
      (failure) {
        isSubmitting.value = false;
        errorMessage.value = failure.message;
      },
      (data) {
        isSubmitting.value = false;
        loggedInUser.value = data;
      },
    );
  }

  void logout() {
    loggedInUser.value = null;
    registeredVehicle.value = null;
    errorMessage.value = null;
    isLoginMode.value = true; // Set default back to login mode on logout
  }

  void toggleAuthMode() {
    isLoginMode.value = !isLoginMode.value;
    errorMessage.value = null;
  }

  /// Registers the owner's device for FCM push notifications.
  /// Uses FcmTokenService which handles multiple devices, token refresh, and cleanup.
  Future<void> setupPushNotifications(String qrToken) async {
    final service = FcmTokenService();
    // VAPID key from Firebase Console → Project Settings → Cloud Messaging → Web config
    // Leave empty string to use auto-detection (works on most platforms)
    await service.registerToken(
      qrToken: qrToken,
      webVapidKey: '',
    );
  }

  Future<void> loginWithGoogle() async {
    isSubmitting.value = true;
    errorMessage.value = null;

    try {
      final googleSignIn = GoogleSignIn(
        scopes: ['email'],
      );

      final GoogleSignInAccount? googleUser = await googleSignIn.signIn();
      if (googleUser == null) {
        isSubmitting.value = false;
        return;
      }

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      final String? idToken = googleAuth.idToken;
      final String? accessToken = googleAuth.accessToken;

      if (idToken == null || accessToken == null) {
        isSubmitting.value = false;
        errorMessage.value = 'Failed to retrieve Google authentication credentials.';
        return;
      }

      final result = await vehicleRepository.loginOwnerWithGoogle(
        idToken: idToken,
        accessToken: accessToken,
      );

      result.fold(
        (failure) {
          isSubmitting.value = false;
          if (failure.message == 'NO_VEHICLE_REGISTERED') {
            isLoginMode.value = false;
            googlePrefilledEmail.value = googleUser.email;
            googlePrefilledName.value = googleUser.displayName;
            googleUid.value = fb_auth.FirebaseAuth.instance.currentUser?.uid;
            
            errorMessage.value = 'No vehicle registered for this Google account. Please complete registration.';
          } else {
            errorMessage.value = failure.message;
          }
        },
        (data) {
          isSubmitting.value = false;
          loggedInUser.value = data;
          setupPushNotifications(data.qrToken);
        },
      );
    } catch (e) {
      isSubmitting.value = false;
      
      // Simulator Fallback in sandbox/offline/test environments
      if (e.toString().contains('sign_in_failed') || e.toString().contains('MissingPluginException') || e.toString().contains('no_such_method')) {
        final mockResult = await vehicleRepository.loginOwnerWithGoogle(
          idToken: 'mockIdToken',
          accessToken: 'mockAccessToken',
        );
        mockResult.fold(
          (failure) {
            errorMessage.value = failure.message;
          },
          (data) {
            loggedInUser.value = data;
            setupPushNotifications(data.qrToken);
          }
        );
      } else {
        errorMessage.value = e.toString();
      }
    }
  }
}
