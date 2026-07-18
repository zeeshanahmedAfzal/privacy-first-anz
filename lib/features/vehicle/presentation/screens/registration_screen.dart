import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../../core/utils/js_helper.dart' as js_helper;
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/print_helper.dart';
import '../../domain/entities/vehicle_entity.dart';
import '../controllers/registration_controller.dart';

class RegistrationScreen extends StatefulWidget {
  const RegistrationScreen({super.key});

  @override
  State<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends State<RegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _loginFormKey = GlobalKey<FormState>();
  final _dashboardFormKey = GlobalKey<FormState>();

  // Text controllers
  final _plateController = TextEditingController();
  final _contactController = TextEditingController();
  final _emailController = TextEditingController();
  final _ownerPhoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _ownerNameController = TextEditingController();

  final _loginEmailOrPhoneController = TextEditingController();
  final _loginPasswordController = TextEditingController();

  // Dashboard controllers
  final _dbPhoneController = TextEditingController();
  final _dbEmailController = TextEditingController();
  final _dbContactController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  // Password visibility states
  bool _obscureRegisterPassword = true;
  bool _obscureConfirmPassword = true;
  bool _obscureLoginPassword = true;

  String _selectedVehicleType = 'Sedan (Car)';
  String _selectedBloodType = 'Not Specified';
  String _selectedCategory = 'personal'; // 'personal' or 'cab_taxi'
  final List<String> _emergencyContacts = [];

  final List<String> _vehicleTypes = [
    'Sedan (Car)',
    'SUV (Car)',
    'Hatchback (Car)',
    'Motorcycle / Scooter',
    'Truck / Lorry',
    'Electric Vehicle (EV)',
    'Other (Custom)',
  ];

  // Custom vehicle model controller (used when 'Other (Custom)' is selected)
  final _customVehicleTypeController = TextEditingController();

  final List<String> _bloodTypes = [
    'Not Specified', 'A+', 'A-', 'B+', 'B-', 'O+', 'O-', 'AB+', 'AB-'
  ];

  late final RegistrationController _controller;
  Worker? _userWorker;
  Worker? _errorWorker;
  Worker? _googleWorker;

  @override
  void initState() {
    super.initState();
    _controller = Get.find<RegistrationController>();

    // Instantly populate values if user session is already active on widget mount
    final initialUser = _controller.loggedInUser.value;
    if (initialUser != null) {
      _dbPhoneController.text = initialUser.ownerPhoneNumber ?? '';
      _dbEmailController.text = initialUser.ownerEmail ?? '';
      _selectedBloodType = initialUser.bloodType ?? 'Not Specified';
      _emergencyContacts.clear();
      _emergencyContacts.addAll(initialUser.emergencyContacts ?? []);
    }

    // Listen to changes in loggedInUser to populate edit fields
    _userWorker = ever(_controller.loggedInUser, (VehicleEntity? user) {
      if (user != null) {
        _dbPhoneController.text = user.ownerPhoneNumber ?? '';
        _dbEmailController.text = user.ownerEmail ?? '';
        setState(() {
          _selectedBloodType = user.bloodType ?? 'Not Specified';
          _emergencyContacts.clear();
          _emergencyContacts.addAll(user.emergencyContacts ?? []);
        });
      }
    });

    // Listen to registration errors
    _errorWorker = ever(_controller.errorMessage, (String? error) {
      if (error != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error),
            backgroundColor: AppColors.alertWrongParking,
          ),
        );
      }
    });

    // Listen to Google authentication pre-fill data
    _googleWorker = ever(_controller.googlePrefilledEmail, (String? email) {
      if (email != null) {
        _emailController.text = email;
        if (_controller.googlePrefilledName.value != null) {
          _ownerNameController.text = _controller.googlePrefilledName.value!;
        }
      }
    });
  }

  @override
  void dispose() {
    _plateController.dispose();
    _contactController.dispose();
    _emailController.dispose();
    _ownerPhoneController.dispose();
    _passwordController.dispose();
    _ownerNameController.dispose();
    _loginEmailOrPhoneController.dispose();
    _loginPasswordController.dispose();
    _dbPhoneController.dispose();
    _dbEmailController.dispose();
    _dbContactController.dispose();
    _confirmPasswordController.dispose();
    _customVehicleTypeController.dispose();
    _userWorker?.dispose();
    _errorWorker?.dispose();
    _googleWorker?.dispose();
    super.dispose();
  }

  void _clearForm() {
    _plateController.clear();
    _contactController.clear();
    _emailController.clear();
    _ownerPhoneController.clear();
    _passwordController.clear();
    _confirmPasswordController.clear();
    _customVehicleTypeController.clear();
    _ownerNameController.clear();
    setState(() {
      _selectedVehicleType = 'Sedan (Car)';
      _selectedBloodType = 'Not Specified';
      _selectedCategory = 'personal';
      _emergencyContacts.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Obx(() {
          final user = _controller.loggedInUser.value;
          if (user != null) {
            return _buildOwnerDashboard(context, user);
          }

          final isLogin = _controller.isLoginMode.value;
          return Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: isLogin ? _buildLoginCard(context) : _buildRegisterCard(context),
              ),
            ),
          );
        }),
      ),
    );
  }

  // --- LOGIN CARD ---
  Widget _buildLoginCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24.0),
      decoration: BoxDecoration(
        gradient: AppColors.cardGradient,
        borderRadius: BorderRadius.circular(24.0),
        border: Border.all(
          color: AppColors.primaryNeon.withOpacity(0.15),
          width: 1.5,
        ),
      ),
      child: Form(
        key: _loginFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Shield Icon Header
            Center(
              child: Container(
                padding: const EdgeInsets.all(16.0),
                decoration: BoxDecoration(
                  color: AppColors.primaryNeon.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.shield_rounded, color: AppColors.secondaryCyan, size: 40),
              ),
            ),
            const SizedBox(height: 16.0),
            Center(
              child: Text(
                'OWNER DASHBOARD LOGIN',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: AppColors.secondaryCyan,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                    ),
              ),
            ),
            const SizedBox(height: 24.0),

            _buildTextField(
              controller: _loginEmailOrPhoneController,
              label: 'EMAIL OR PHONE NUMBER',
              hint: 'e.g. driver@domain.com or +91 98765 43210',
              icon: Icons.person_outline_rounded,
              validator: (val) {
                if (val == null || val.trim().isEmpty) return 'Credential is required';
                return null;
              },
            ),
            const SizedBox(height: 16.0),

            _buildTextField(
              controller: _loginPasswordController,
              label: 'PASSWORD',
              hint: '••••••••',
              icon: Icons.lock_outline_rounded,
              obscureText: _obscureLoginPassword,
              suffixIcon: IconButton(
                icon: Icon(
                  _obscureLoginPassword ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                  color: AppColors.textMuted,
                  size: 20,
                ),
                onPressed: () {
                  setState(() {
                    _obscureLoginPassword = !_obscureLoginPassword;
                  });
                },
              ),
              validator: (val) {
                if (val == null || val.trim().isEmpty) return 'Password is required';
                return null;
              },
            ),
            const SizedBox(height: 24.0),

            ElevatedButton(
              onPressed: () {
                if (_loginFormKey.currentState!.validate()) {
                  _controller.login(
                    _loginEmailOrPhoneController.text.trim(),
                    _loginPasswordController.text.trim(),
                  );
                }
              },
              child: Obx(() {
                return _controller.isSubmitting.value
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                      )
                    : const Text('LOG IN');
              }),
            ),
            const SizedBox(height: 12.0),

            // Google Login Button
            OutlinedButton.icon(
              onPressed: () => _controller.loginWithGoogle(),
              icon: Image.network(
                'https://upload.wikimedia.org/wikipedia/commons/thumb/c/c1/Google_%22G%22_logo.svg/512px-Google_%22G%22_logo.svg.png',
                height: 18,
                errorBuilder: (context, error, stackTrace) => const Icon(Icons.g_mobiledata_rounded, color: Colors.white),
              ),
              label: const Text('SIGN IN WITH GOOGLE', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: AppColors.textMuted.withValues(alpha: 0.3)),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 16.0),

            TextButton(
              onPressed: () => _controller.toggleAuthMode(),
              child: const Text(
                "Don't have an account? Register Vehicle",
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13.0),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- REGISTER CARD ---
  Widget _buildRegisterCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24.0),
      decoration: BoxDecoration(
        gradient: AppColors.cardGradient,
        borderRadius: BorderRadius.circular(24.0),
        border: Border.all(
          color: AppColors.primaryNeon.withOpacity(0.15),
          width: 1.5,
        ),
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'REGISTER NEW VEHICLE',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: AppColors.secondaryCyan,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                  ),
            ),
            const SizedBox(height: 6.0),
            const Text(
              'Configure emergency contact details, secure auth credentials, and pay the ₹100.00 registration fee.',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13, height: 1.4),
            ),
            const SizedBox(height: 20.0),

            // Plate Registration Number
            _buildTextField(
              controller: _plateController,
              label: 'VEHICLE PLATE / REGISTRATION',
              hint: 'e.g. KA-01-PP-8822',
              icon: Icons.badge_outlined,
              textCapitalization: TextCapitalization.characters,
              validator: (val) {
                if (val == null || val.trim().isEmpty) return 'Plate number is required';
                if (val.trim().length < 4) return 'Please enter a valid registration number';
                return null;
              },
            ),
            const SizedBox(height: 16.0),

            // Dropdowns row
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: _buildDropdown(
                    label: 'VEHICLE TYPE',
                    value: _selectedVehicleType,
                    items: _vehicleTypes,
                    onChanged: (val) => setState(() => _selectedVehicleType = val!),
                  ),
                ),
                const SizedBox(width: 16.0),
                Expanded(
                  flex: 1,
                  child: _buildDropdown(
                    label: 'BLOOD TYPE',
                    value: _selectedBloodType,
                    items: _bloodTypes,
                    onChanged: (val) => setState(() => _selectedBloodType = val!),
                  ),
                ),
              ],
            ),
            // Show a custom text field when 'Other (Custom)' is selected
            if (_selectedVehicleType == 'Other (Custom)') ...[
              const SizedBox(height: 12.0),
              _buildTextField(
                controller: _customVehicleTypeController,
                label: 'ENTER VEHICLE MODEL',
                hint: 'e.g. Honda Activa, Tata Nexon, Royal Enfield...',
                icon: Icons.directions_car_outlined,
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Please enter your vehicle model';
                  }
                  return null;
                },
              ),
            ],
            
            // Category Selector (Personal vs Cab/Taxi)
            const SizedBox(height: 16.0),
            const Text(
              'VEHICLE CATEGORY',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 8.0),
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () => setState(() => _selectedCategory = 'personal'),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: _selectedCategory == 'personal'
                            ? AppColors.primaryNeon.withValues(alpha: 0.15)
                            : Colors.black.withOpacity(0.3),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _selectedCategory == 'personal' ? AppColors.primaryNeon : AppColors.textMuted.withValues(alpha: 0.2),
                          width: 1.5,
                        ),
                      ),
                      child: const Column(
                        children: [
                          Icon(Icons.directions_car_rounded, color: Colors.white, size: 20),
                          SizedBox(height: 4),
                          Text('Personal Car', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                          Text('Single QR Sticker', style: TextStyle(color: AppColors.textMuted, fontSize: 9)),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12.0),
                Expanded(
                  child: InkWell(
                    onTap: () => setState(() => _selectedCategory = 'cab_taxi'),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: _selectedCategory == 'cab_taxi'
                            ? AppColors.secondaryCyan.withValues(alpha: 0.15)
                            : Colors.black.withOpacity(0.3),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _selectedCategory == 'cab_taxi' ? AppColors.secondaryCyan : AppColors.textMuted.withValues(alpha: 0.2),
                          width: 1.5,
                        ),
                      ),
                      child: const Column(
                        children: [
                          Icon(Icons.local_taxi_rounded, color: Colors.white, size: 20),
                          SizedBox(height: 4),
                          Text('Cab / Taxi', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                          Text('Dual QR Sticker', style: TextStyle(color: AppColors.textMuted, fontSize: 9)),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),

            if (_selectedCategory == 'cab_taxi') ...[
              const SizedBox(height: 16.0),
              _buildTextField(
                controller: _ownerNameController,
                label: 'DRIVER / REGISTERED OWNER NAME',
                hint: 'e.g. John Doe',
                icon: Icons.person_rounded,
                validator: (val) {
                  if (val == null || val.trim().isEmpty) return 'Driver name is required for commercial cabs';
                  return null;
                },
              ),
            ],
            const SizedBox(height: 16.0),

            // Owner Phone Number
            _buildTextField(
              controller: _ownerPhoneController,
              label: 'OWNER PHONE NUMBER',
              hint: 'e.g. +91 98765 43210',
              icon: Icons.phone_rounded,
              keyboardType: TextInputType.phone,
              validator: (val) {
                if (val == null || val.trim().isEmpty) return 'Owner phone is required';
                final phoneRegex = RegExp(r'^\+?[0-9\-\s\(\)\.]{7,18}$');
                if (!phoneRegex.hasMatch(val.trim())) return 'Please enter a valid number';
                return null;
              },
            ),
            const SizedBox(height: 16.0),

            // Owner Email
            _buildTextField(
              controller: _emailController,
              label: 'OWNER EMAIL',
              hint: 'e.g. owner@privacy.com',
              icon: Icons.alternate_email_rounded,
              keyboardType: TextInputType.emailAddress,
              validator: (val) {
                if (val == null || val.trim().isEmpty) return 'Email is required';
                final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
                if (!emailRegex.hasMatch(val.trim())) return 'Please enter a valid email';
                return null;
              },
            ),
            const SizedBox(height: 16.0),

            // Password
            _buildTextField(
              controller: _passwordController,
              label: 'DASHBOARD PASSWORD',
              hint: '••••••••',
              icon: Icons.lock_outline_rounded,
              obscureText: _obscureRegisterPassword,
              suffixIcon: IconButton(
                icon: Icon(
                  _obscureRegisterPassword ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                  color: AppColors.textMuted,
                  size: 20,
                ),
                onPressed: () {
                  setState(() {
                    _obscureRegisterPassword = !_obscureRegisterPassword;
                  });
                },
              ),
              validator: (val) {
                if (val == null || val.trim().isEmpty) return 'Password is required';
                if (val.trim().length < 6) return 'Password must be at least 6 characters';
                return null;
              },
            ),
            const SizedBox(height: 16.0),

            // Confirm Password
            _buildTextField(
              controller: _confirmPasswordController,
              label: 'CONFIRM PASSWORD',
              hint: '••••••••',
              icon: Icons.lock_rounded,
              obscureText: _obscureConfirmPassword,
              suffixIcon: IconButton(
                icon: Icon(
                  _obscureConfirmPassword ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                  color: AppColors.textMuted,
                  size: 20,
                ),
                onPressed: () {
                  setState(() {
                    _obscureConfirmPassword = !_obscureConfirmPassword;
                  });
                },
              ),
              validator: (val) {
                if (val == null || val.trim().isEmpty) return 'Please confirm your password';
                if (val.trim() != _passwordController.text.trim()) return 'Passwords do not match';
                return null;
              },
            ),
            const SizedBox(height: 16.0),

            // Emergency Contacts list (with Chip representation)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'EMERGENCY CONTACTS (ADD MULTIPLE)',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 6.0),
                TextFormField(
                  controller: _contactController,
                  keyboardType: TextInputType.text,
                  style: const TextStyle(color: Colors.white, fontSize: 14.0),
                  onFieldSubmitted: (val) => _addContact(_contactController, _emergencyContacts),
                  decoration: InputDecoration(
                    hintText: 'Type contact (e.g. Mom: 9876543210) & press Enter',
                    hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 13.0),
                    prefixIcon: IconButton(
                      icon: const Icon(Icons.contact_phone_outlined, color: AppColors.secondaryCyan, size: 20.0),
                      tooltip: 'Pick from Contacts',
                      onPressed: () => _pickContactFromDevice(_emergencyContacts, _contactController),
                    ),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.add_circle_outline_rounded, color: AppColors.secondaryCyan),
                      onPressed: () => _addContact(_contactController, _emergencyContacts),
                    ),
                    filled: true,
                    fillColor: Colors.black.withOpacity(0.3),
                    contentPadding: const EdgeInsets.symmetric(vertical: 16.0),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12.0),
                      borderSide: BorderSide(color: AppColors.textMuted.withOpacity(0.2)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12.0),
                      borderSide: const BorderSide(color: AppColors.primaryNeon),
                    ),
                  ),
                ),
                if (_emergencyContacts.isNotEmpty) ...[
                  const SizedBox(height: 12.0),
                  Wrap(
                    spacing: 8.0,
                    runSpacing: 8.0,
                    children: _emergencyContacts.map((contact) {
                      return InputChip(
                        label: Text(contact, style: const TextStyle(color: Colors.white, fontSize: 12)),
                        backgroundColor: AppColors.primaryNeon.withOpacity(0.15),
                        deleteIcon: const Icon(Icons.cancel_rounded, size: 16, color: AppColors.emergencyRed),
                        onDeleted: () {
                          setState(() {
                            _emergencyContacts.remove(contact);
                          });
                        },
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8.0),
                          side: BorderSide(color: AppColors.primaryNeon.withOpacity(0.4)),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 24.0),

            // Submit / Pay Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  if (_emergencyContacts.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Please add at least one emergency contact'),
                        backgroundColor: AppColors.alertWrongParking,
                      ),
                    );
                    return;
                  }
                  if (_formKey.currentState!.validate()) {
                    _showPaymentGatewayDialog(
                      context, 
                      amount: 100.0, 
                      purpose: 'One-Time Registration Fee',
                      onPaymentSuccess: () {
                        _controller.submitRegistration(
                          vehicleRegistration: _plateController.text.trim(),
                          vehicleType: _selectedVehicleType == 'Other (Custom)'
                              ? _customVehicleTypeController.text.trim()
                              : _selectedVehicleType,
                          bloodType: _selectedBloodType == 'Not Specified' ? null : _selectedBloodType,
                          emergencyContacts: _emergencyContacts,
                          email: _emailController.text.trim(),
                          ownerPhoneNumber: _ownerPhoneController.text.trim(),
                          password: _passwordController.text.trim(),
                          isPaid: true,
                          ownerName: _selectedCategory == 'cab_taxi' ? _ownerNameController.text.trim() : null,
                          vehicleCategory: _selectedCategory,
                        );
                      }
                    );
                  }
                },
                child: const Text('PAY ₹100 & GENERATE CODE'),
              ),
            ),
            const SizedBox(height: 12.0),

            // Google Login inside signup card
            OutlinedButton.icon(
              onPressed: () => _controller.loginWithGoogle(),
              icon: Image.network(
                'https://upload.wikimedia.org/wikipedia/commons/thumb/c/c1/Google_%22G%22_logo.svg/512px-Google_%22G%22_logo.svg.png',
                height: 18,
                errorBuilder: (context, error, stackTrace) => const Icon(Icons.g_mobiledata_rounded, color: Colors.white),
              ),
              label: const Text('LINK WITH GOOGLE ACCOUNT', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: AppColors.textMuted.withValues(alpha: 0.3)),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 12.0),

            Center(
              child: TextButton(
                onPressed: () => _controller.toggleAuthMode(),
                child: const Text(
                  "Already have an account? Log In",
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 13.0),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- OWNER DASHBOARD VIEW ---
  Widget _buildOwnerDashboard(BuildContext context, VehicleEntity user) {
    // Generate scan deep-link
    final qrData = 'https://privacy--first.web.app/?token=${user.qrToken}';

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Dashboard header row (Log out / Dashboard label)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'OWNER PORTAL',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11, letterSpacing: 1.5, color: AppColors.secondaryCyan),
                      ),
                      Text(
                        'Dashboard for ${user.vehicleRegistration}',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20.0, color: Colors.white),
                      ),
                    ],
                  ),
                  OutlinedButton.icon(
                    onPressed: () => _controller.logout(),
                    icon: const Icon(Icons.logout_rounded, size: 16, color: AppColors.emergencyRed),
                    label: const Text('Log Out', style: TextStyle(color: AppColors.emergencyRed)),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.emergencyRed),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24.0),

              LayoutBuilder(
                builder: (context, constraints) {
                  final isWide = constraints.maxWidth > 750;
                  return isWide
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: 4, child: _buildDashboardEditForm(context, user)),
                            const SizedBox(width: 24.0),
                            Expanded(flex: 3, child: _buildDashboardQrCard(context, user, qrData)),
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildDashboardQrCard(context, user, qrData),
                            const SizedBox(height: 24.0),
                            _buildDashboardEditForm(context, user),
                          ],
                        );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- DASHBOARD EDIT DETAILS FORM ---
  Widget _buildDashboardEditForm(BuildContext context, VehicleEntity user) {
    return Container(
      padding: const EdgeInsets.all(20.0),
      decoration: BoxDecoration(
        gradient: AppColors.cardGradient,
        borderRadius: BorderRadius.circular(20.0),
        border: Border.all(
          color: AppColors.primaryNeon.withOpacity(0.15),
          width: 1.5,
        ),
      ),
      child: Form(
        key: _dashboardFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'MANAGE DETAILS',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, letterSpacing: 1.2, color: AppColors.secondaryCyan),
            ),
            const SizedBox(height: 16.0),

            // Locked Vehicle Registration Plate (styled read-only)
            const Text(
              'VEHICLE REGISTRATION (NON-EDITABLE)',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 6.0),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 14.0),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.02),
                borderRadius: BorderRadius.circular(12.0),
                border: Border.all(
                  color: AppColors.textMuted.withOpacity(0.2),
                  width: 1,
                ),
              ),
              child: Row(
                children: [
                  const Icon(Icons.lock_rounded, color: AppColors.textMuted, size: 18),
                  const SizedBox(width: 12),
                  Text(
                    user.vehicleRegistration,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15.0, color: AppColors.textSecondary, letterSpacing: 1.2),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16.0),

            // Editable details: Phone, Email, Blood Type
            _buildTextField(
              controller: _dbPhoneController,
              label: 'OWNER PHONE NUMBER',
              hint: 'e.g. +91 98765 43210',
              icon: Icons.phone_rounded,
              keyboardType: TextInputType.phone,
              validator: (val) {
                if (val == null || val.trim().isEmpty) return 'Owner phone is required';
                return null;
              },
            ),
            const SizedBox(height: 16.0),

            _buildTextField(
              controller: _dbEmailController,
              label: 'OWNER EMAIL',
              hint: 'e.g. owner@privacy.com',
              icon: Icons.alternate_email_rounded,
              keyboardType: TextInputType.emailAddress,
              validator: (val) {
                if (val == null || val.trim().isEmpty) return 'Email is required';
                return null;
              },
            ),
            const SizedBox(height: 16.0),

            _buildDropdown(
              label: 'BLOOD TYPE',
              value: _selectedBloodType,
              items: _bloodTypes,
              onChanged: (val) => setState(() => _selectedBloodType = val!),
            ),
            const SizedBox(height: 20.0),

            // Emergency Contacts tags
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'EMERGENCY CONTACTS',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 6.0),
                TextFormField(
                  controller: _dbContactController,
                  keyboardType: TextInputType.text,
                  style: const TextStyle(color: Colors.white, fontSize: 14.0),
                  onFieldSubmitted: (val) => _addContact(_dbContactController, _emergencyContacts),
                  decoration: InputDecoration(
                    hintText: 'Type contact & press Enter',
                    hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 13.0),
                    prefixIcon: IconButton(
                      icon: const Icon(Icons.contact_phone_outlined, color: AppColors.secondaryCyan, size: 20.0),
                      tooltip: 'Pick from Contacts',
                      onPressed: () => _pickContactFromDevice(_emergencyContacts, _dbContactController),
                    ),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.add_circle_outline_rounded, color: AppColors.secondaryCyan),
                      onPressed: () => _addContact(_dbContactController, _emergencyContacts),
                    ),
                    filled: true,
                    fillColor: Colors.black.withOpacity(0.3),
                    contentPadding: const EdgeInsets.symmetric(vertical: 14.0),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12.0),
                      borderSide: BorderSide(color: AppColors.textMuted.withOpacity(0.2)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12.0),
                      borderSide: const BorderSide(color: AppColors.primaryNeon),
                    ),
                  ),
                ),
                if (_emergencyContacts.isNotEmpty) ...[
                  const SizedBox(height: 12.0),
                  Wrap(
                    spacing: 8.0,
                    runSpacing: 8.0,
                    children: _emergencyContacts.map((contact) {
                      return InputChip(
                        label: Text(contact, style: const TextStyle(color: Colors.white, fontSize: 12)),
                        backgroundColor: AppColors.primaryNeon.withOpacity(0.15),
                        deleteIcon: const Icon(Icons.cancel_rounded, size: 16, color: AppColors.emergencyRed),
                        onDeleted: () {
                          setState(() {
                            _emergencyContacts.remove(contact);
                          });
                        },
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8.0),
                          side: BorderSide(color: AppColors.primaryNeon.withOpacity(0.4)),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 24.0),

            // Save details button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  if (_emergencyContacts.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Please add at least one emergency contact'),
                        backgroundColor: AppColors.alertWrongParking,
                      ),
                    );
                    return;
                  }
                  if (_dashboardFormKey.currentState!.validate()) {
                    _controller.updateProfile(
                      qrToken: user.qrToken,
                      email: _dbEmailController.text.trim(),
                      phoneNumber: _dbPhoneController.text.trim(),
                      emergencyContacts: _emergencyContacts,
                      bloodType: _selectedBloodType == 'Not Specified' ? null : _selectedBloodType,
                    ).then((_) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Profile details updated successfully!'),
                          backgroundColor: AppColors.alertLightsOn,
                        ),
                      );
                    });
                  }
                },
                icon: const Icon(Icons.save_rounded, size: 18),
                label: const Text('SAVE PROFILE CHANGES'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- DASHBOARD QR & PAYMENT CARD ---
  Widget _buildDashboardQrCard(BuildContext context, VehicleEntity user, String qrData) {
    // Check if subscription renewal is due (e.g. less than 5 days remaining)
    bool isDue = false;
    String dueDateStr = 'Active';
    
    if (user.renewalDueDate != null) {
      final diff = user.renewalDueDate!.difference(DateTime.now()).inDays;
      isDue = diff <= 5;
      dueDateStr = '${user.renewalDueDate!.day}/${user.renewalDueDate!.month}/${user.renewalDueDate!.year}';
    }

    final String driverQrData = qrData; // role = driver
    final String passengerQrData = '$qrData&role=passenger';
    final bool isCab = user.vehicleCategory == 'cab_taxi';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Print and Action panel
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
          decoration: BoxDecoration(
            color: AppColors.primaryNeon.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(16.0),
            border: Border.all(color: AppColors.primaryNeon.withValues(alpha: 0.3)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('STICKERS READY', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: AppColors.secondaryCyan)),
                    const SizedBox(height: 2),
                    Text(isCab ? 'Dual Sticker Set (Cab / Taxi)' : 'Single Sticker Set (Personal)', style: const TextStyle(fontSize: 12, color: Colors.white)),
                  ],
                ),
              ),
              ElevatedButton.icon(
                onPressed: () => _showPrintPreviewDialog(context, user, driverQrData, passengerQrData),
                icon: const Icon(Icons.print_rounded, size: 16),
                label: const Text('PRINT STICKERS', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryNeon,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16.0),

        if (!isCab) ...[
          // Single Sticker layout (Personal)
          _buildPhysicalStickerCard(
            context,
            title: 'DRIVER CODE (EXTERIOR)',
            subtitle: 'PUT ON CAR WINDSHIELD',
            qrData: driverQrData,
            accentColor: AppColors.primaryNeon,
            registration: user.vehicleRegistration,
            vehicleType: user.vehicleType,
            instruction: 'Scanning notifies the owner 100% privately during wrong parking or danger.',
          ),
        ] else ...[
          // Dual Sticker layout (Commercial Cab)
          _buildPhysicalStickerCard(
            context,
            title: 'DRIVER CODE (EXTERIOR)',
            subtitle: 'PUT ON WINDSHIELD OUTSIDE',
            qrData: driverQrData,
            accentColor: AppColors.primaryNeon,
            registration: user.vehicleRegistration,
            vehicleType: user.vehicleType,
            instruction: 'Scanning notifies the owner 100% privately during wrong parking or danger.',
          ),
          const SizedBox(height: 16.0),
          _buildPhysicalStickerCard(
            context,
            title: 'PASSENGER CODE (INTERIOR)',
            subtitle: 'PUT ON DASHBOARD INSIDE',
            qrData: passengerQrData,
            accentColor: AppColors.secondaryCyan,
            registration: user.vehicleRegistration,
            vehicleType: '${user.vehicleType} (Cab)',
            extraInfo: 'Driver: ${user.ownerName ?? "Verified"}',
            instruction: 'Scanning allows passengers to view verified driver details & share live tracking path.',
          ),
        ],
        const SizedBox(height: 24.0),

        // Emergency Contacts Summary Card
        Container(
          padding: const EdgeInsets.all(20.0),
          decoration: BoxDecoration(
            gradient: AppColors.cardGradient,
            borderRadius: BorderRadius.circular(20.0),
            border: Border.all(
              color: AppColors.emergencyRed.withValues(alpha: 0.25),
              width: 1.5,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(7.0),
                    decoration: BoxDecoration(
                      color: AppColors.emergencyRed.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.contacts_rounded, color: AppColors.emergencyRed, size: 16),
                  ),
                  const SizedBox(width: 10),
                  const Text(
                    'EMERGENCY CONTACTS',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                      letterSpacing: 1.0,
                      color: AppColors.emergencyRed,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.emergencyRed.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${_emergencyContacts.length} saved',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.emergencyRed,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14.0),
              if (_emergencyContacts.isEmpty)
                Container(
                  padding: const EdgeInsets.all(12.0),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.03),
                    borderRadius: BorderRadius.circular(10.0),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.info_outline_rounded, color: AppColors.textMuted, size: 16),
                      SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          'No emergency contacts saved. Add them in the form on the left.',
                          style: TextStyle(color: AppColors.textMuted, fontSize: 12, height: 1.4),
                        ),
                      ),
                    ],
                  ),
                )
              else
                Column(
                  children: _emergencyContacts.map((contact) {
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8.0),
                      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 10.0),
                      decoration: BoxDecoration(
                        color: AppColors.emergencyRed.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(10.0),
                        border: Border.all(
                          color: AppColors.emergencyRed.withValues(alpha: 0.2),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.phone_rounded, color: AppColors.emergencyRed, size: 16),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              contact,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              const SizedBox(height: 10.0),
              const Text(
                '🔒 These contacts are never visible to scanners. Only the Cloud Function can access them during emergencies.',
                style: TextStyle(color: AppColors.textMuted, fontSize: 11, height: 1.5),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24.0),

        // Subscription & Payment Management Panel
        Container(
          padding: const EdgeInsets.all(20.0),
          decoration: BoxDecoration(
            gradient: AppColors.cardGradient,
            borderRadius: BorderRadius.circular(20.0),
            border: Border.all(
              color: isDue ? AppColors.alertWrongParking.withOpacity(0.4) : AppColors.primaryNeon.withOpacity(0.15),
              width: 1.5,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'SUBSCRIPTION & PLANS',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, letterSpacing: 1.0, color: AppColors.textSecondary),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: isDue ? AppColors.alertWrongParking.withOpacity(0.15) : AppColors.alertLightsOn.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      isDue ? 'RENEWAL DUE' : 'PAID',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: isDue ? AppColors.alertWrongParking : AppColors.alertLightsOn,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16.0),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Plan Details', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                  const Text('Standard Monthly Plan', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 13)),
                ],
              ),
              const SizedBox(height: 8.0),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Renewal Fee', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                  const Text('₹20.00 / month', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 13)),
                ],
              ),
              const SizedBox(height: 8.0),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Due Date', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                  Text(dueDateStr, style: TextStyle(fontWeight: FontWeight.bold, color: isDue ? AppColors.alertWrongParking : Colors.white, fontSize: 13)),
                ],
              ),
              
              if (isDue || user.renewalDueDate != null) ...[
                const SizedBox(height: 16.0),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      _showPaymentGatewayDialog(
                        context, 
                        amount: 20.0, 
                        purpose: 'Monthly Subscription Renewal',
                        onPaymentSuccess: () {
                          _controller.processRenewal(user.qrToken, 20.0).then((_) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Subscription renewed successfully!'),
                                backgroundColor: AppColors.alertLightsOn,
                              ),
                            );
                          });
                        }
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isDue ? AppColors.alertWrongParking : AppColors.secondaryCyan,
                    ),
                    child: Text(isDue ? 'PAY ₹20 RENEWAL NOW' : 'PRE-PAY RENEWAL (₹20)'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPhysicalStickerCard(
    BuildContext context, {
    required String title,
    required String subtitle,
    required String qrData,
    required Color accentColor,
    required String registration,
    required String vehicleType,
    String? extraInfo,
    required String instruction,
  }) {
    return Container(
      padding: const EdgeInsets.all(20.0),
      decoration: BoxDecoration(
        gradient: AppColors.cardGradient,
        borderRadius: BorderRadius.circular(20.0),
        border: Border.all(
          color: accentColor.withValues(alpha: 0.3),
          width: 1.5,
        ),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(Icons.shield_rounded, color: accentColor, size: 18),
                  const SizedBox(width: 8),
                  Text(
                    title,
                    style: TextStyle(
                      color: accentColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                      letterSpacing: 1.0,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  subtitle,
                  style: TextStyle(color: accentColor, fontSize: 8, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16.0),
          Container(
            padding: const EdgeInsets.all(12.0),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16.0),
            ),
            child: QrImageView(
              data: qrData,
              version: QrVersions.auto,
              size: 130.0,
              gapless: false,
            ),
          ),
          const SizedBox(height: 16.0),
          Text(
            registration,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18, letterSpacing: 1.5),
          ),
          Text(
            vehicleType,
            style: const TextStyle(color: AppColors.textSecondary, fontSize: 11),
          ),
          if (extraInfo != null) ...[
            const SizedBox(height: 4),
            Text(
              extraInfo,
              style: TextStyle(color: accentColor, fontSize: 11, fontWeight: FontWeight.bold),
            ),
          ],
          const SizedBox(height: 12.0),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10.0),
            child: Text(
              instruction,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textMuted, fontSize: 10, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }

  void _showPrintPreviewDialog(
    BuildContext context,
    VehicleEntity user,
    String driverQrData,
    String passengerQrData,
  ) {
    final bool isCab = user.vehicleCategory == 'cab_taxi';
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: AppColors.cardBg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24.0),
            side: BorderSide(color: AppColors.primaryNeon.withValues(alpha: 0.5), width: 1.5),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800, maxHeight: 750),
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.print_rounded, color: AppColors.secondaryCyan),
                          SizedBox(width: 12),
                          Text(
                            'STICKERS PRINT PREVIEW',
                            style: TextStyle(color: Colors.white, fontSize: 16.0, fontWeight: FontWeight.bold, letterSpacing: 1.0),
                          ),
                        ],
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded, color: AppColors.textSecondary),
                        onPressed: () => Navigator.of(dialogContext).pop(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8.0),
                  const Text(
                    'These sticker decals are formatted for print on a standard white sheet of paper. Clean cut-lines are generated below.',
                    style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                  ),
                  const SizedBox(height: 16.0),
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      padding: const EdgeInsets.all(20),
                      child: SingleChildScrollView(
                        child: Column(
                          children: [
                            if (!isCab) ...[
                              _buildPrintStickerLayout(
                                title: 'DRIVER CODE (EXTERIOR)',
                                subtitle: 'PLACE OUTSIDE VEHICLE (WINDSHIELD/WINDOW)',
                                qrData: driverQrData,
                                registration: user.vehicleRegistration,
                                vehicleType: user.vehicleType,
                                description: 'SCAN SECURELY TO ALERT DRIVER OF WRONG PARKING / VEHICLE IN DANGER',
                              ),
                            ] else ...[
                              Wrap(
                                spacing: 20,
                                runSpacing: 20,
                                alignment: WrapAlignment.center,
                                children: [
                                  _buildPrintStickerLayout(
                                    title: 'DRIVER CODE (EXTERIOR)',
                                    subtitle: 'PLACE OUTSIDE VEHICLE (WINDSHIELD/WINDOW)',
                                    qrData: driverQrData,
                                    registration: user.vehicleRegistration,
                                    vehicleType: user.vehicleType,
                                    description: 'SCAN SECURELY TO ALERT DRIVER OF WRONG PARKING / VEHICLE IN DANGER',
                                  ),
                                  _buildPrintStickerLayout(
                                    title: 'PASSENGER CODE (INTERIOR)',
                                    subtitle: 'PLACE INSIDE VEHICLE (DASHBOARD/SEATBACK)',
                                    qrData: passengerQrData,
                                    registration: user.vehicleRegistration,
                                    vehicleType: '${user.vehicleType} (Cab)',
                                    extra: 'Driver Name: ${user.ownerName ?? "Verified"}',
                                    description: 'SCAN TO SECURELY VERIFY DRIVER DETAILS & SHARE LIVE TRIP TRACKING',
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20.0),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          '💡 Tip: Print on standard adhesive label sheets for easy peel-off placement.',
                          style: TextStyle(color: AppColors.textSecondary, fontSize: 11),
                        ),
                      ),
                      const SizedBox(width: 12),
                      ElevatedButton.icon(
                        onPressed: () {
                          printPage();
                        },
                        icon: const Icon(Icons.print_rounded),
                        label: const Text('TRIGGER PRINT DIALOG'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryNeon,
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildPrintStickerLayout({
    required String title,
    required String subtitle,
    required String qrData,
    required String registration,
    required String vehicleType,
    String? extra,
    required String description,
  }) {
    return Container(
      width: 250,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Colors.black, width: 1.5, style: BorderStyle.solid),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.security, color: Colors.black, size: 14),
              const SizedBox(width: 4),
              Text(
                title,
                style: const TextStyle(color: Colors.black, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 0.5),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.black54, fontSize: 7, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          Container(
            color: Colors.white,
            child: QrImageView(
              data: qrData,
              version: QrVersions.auto,
              size: 110.0,
              gapless: true,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            registration,
            style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w900, fontSize: 15, letterSpacing: 1.2),
          ),
          Text(
            vehicleType,
            style: const TextStyle(color: Colors.black54, fontSize: 9),
          ),
          if (extra != null)
            Text(
              extra,
              style: const TextStyle(color: Colors.black, fontSize: 9, fontWeight: FontWeight.bold),
            ),
          const SizedBox(height: 8),
          Text(
            description,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.black87, fontSize: 7, fontWeight: FontWeight.w500, height: 1.3),
          ),
          const SizedBox(height: 6),
          const Text(
            'PRIVACY FIRST SECURITY',
            style: TextStyle(color: Colors.black, fontSize: 8, fontWeight: FontWeight.bold, letterSpacing: 1.0),
          ),
        ],
      ),
    );
  }

  // --- HELPER FIELD WIDGETS ---
  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType? keyboardType,
    bool obscureText = false,
    TextCapitalization textCapitalization = TextCapitalization.none,
    String? Function(String?)? validator,
    Widget? suffixIcon,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 6.0),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          obscureText: obscureText,
          textCapitalization: textCapitalization,
          validator: validator,
          style: const TextStyle(color: Colors.white, fontSize: 14.0),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 13.0),
            prefixIcon: Icon(icon, color: AppColors.textMuted, size: 20.0),
            suffixIcon: suffixIcon,
            filled: true,
            fillColor: Colors.black.withOpacity(0.3),
            contentPadding: const EdgeInsets.symmetric(vertical: 16.0),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12.0),
              borderSide: BorderSide(color: AppColors.textMuted.withOpacity(0.2)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12.0),
              borderSide: const BorderSide(color: AppColors.primaryNeon),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12.0),
              borderSide: const BorderSide(color: AppColors.alertWrongParking),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12.0),
              borderSide: const BorderSide(color: AppColors.alertWrongParking, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDropdown({
    required String label,
    required String value,
    required List<String> items,
    required void Function(String?) onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 6.0),
        DropdownButtonFormField<String>(
          value: value,
          isExpanded: true,
          dropdownColor: AppColors.cardBg,
          onChanged: onChanged,
          items: items.map((String item) {
            return DropdownMenuItem<String>(
              value: item,
              child: Text(
                item,
                style: const TextStyle(fontSize: 13.0, color: Colors.white),
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
              ),
            );
          }).toList(),
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.black.withOpacity(0.3),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 14.0),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12.0),
              borderSide: BorderSide(color: AppColors.textMuted.withOpacity(0.2)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12.0),
              borderSide: const BorderSide(color: AppColors.primaryNeon),
            ),
          ),
        ),
      ],
    );
  }

  void _addContact(TextEditingController controller, List<String> list) {
    final text = controller.text.trim();
    if (text.isNotEmpty) {
      // Regex check (allows optional label prefix followed by valid phone format)
      final phoneRegex = RegExp(r'^([a-zA-Z\s]+:)?\s*\+?[0-9\-\s\(\)\.]{7,18}$');
      if (!phoneRegex.hasMatch(text)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Invalid contact format. (e.g. "+91 98765 43210" or "Mom: 9876543210")'),
            backgroundColor: AppColors.alertWrongParking,
          ),
        );
        return;
      }

      if (!list.contains(text)) {
        setState(() {
          list.add(text);
        });
        controller.clear();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Contact already added')),
        );
      }
    }
  }

  /// Attempts to select a contact from the device's native contact book (mobile/web select API).
  /// Falls back to a premium Mock Contact list picker on Desktop/unsupported browsers.
  Future<void> _pickContactFromDevice(List<String> list, TextEditingController controller) async {
    try {
      final result = await js_helper.callSelectMobileContact();
      final bool success = result['success'] ?? false;
      if (success) {
        final String name = result['name'] ?? '';
        final String tel = result['tel'] ?? '';
        
        if (tel.isNotEmpty) {
          final formatted = name.isNotEmpty ? '$name: $tel' : tel;
          setState(() {
            if (!list.contains(formatted)) {
              list.add(formatted);
            }
          });
          controller.clear();
        }
        return;
      }
    } catch (_) {}
    
    // Fallback: display manual actual contact input entry dialog
    if (mounted) {
      _showManualContactEntryDialog(list, controller);
    }
  }

  /// Displays an alert entry dialog to enter name and number manually when device select isn't supported.
  void _showManualContactEntryDialog(List<String> list, TextEditingController controller) {
    final nameController = TextEditingController();
    final phoneController = TextEditingController();
    final entryFormKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.cardBg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20.0),
            side: BorderSide(color: AppColors.primaryNeon.withOpacity(0.3), width: 1.5),
          ),
          title: const Row(
            children: [
              Icon(Icons.add_call, color: AppColors.secondaryCyan),
              SizedBox(width: 12),
              Text(
                'ADD EMERGENCY CONTACT',
                style: TextStyle(color: Colors.white, fontSize: 14.0, fontWeight: FontWeight.bold, letterSpacing: 1.0),
              ),
            ],
          ),
          content: Form(
            key: entryFormKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Enter the contact name and actual mobile number below.',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 12.0, height: 1.4),
                ),
                const SizedBox(height: 16.0),
                TextFormField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'CONTACT NAME / LABEL',
                    hintText: 'e.g. Mom, Dad, Brother, Wife',
                  ),
                  style: const TextStyle(color: Colors.white, fontSize: 13.0),
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) return 'Name is required';
                    return null;
                  },
                ),
                const SizedBox(height: 12.0),
                TextFormField(
                  controller: phoneController,
                  decoration: const InputDecoration(
                    labelText: 'PHONE NUMBER',
                    hintText: 'e.g. +91 98765 43210',
                  ),
                  keyboardType: TextInputType.phone,
                  style: const TextStyle(color: Colors.white, fontSize: 13.0),
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) return 'Phone number is required';
                    final phoneRegex = RegExp(r'^\+?[0-9\-\s\(\)\.]{7,18}$');
                    if (!phoneRegex.hasMatch(val.trim())) return 'Invalid number format';
                    return null;
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('CANCEL', style: TextStyle(color: AppColors.textSecondary, fontSize: 12.0)),
            ),
            ElevatedButton(
              onPressed: () {
                if (entryFormKey.currentState!.validate()) {
                  final formatted = '${nameController.text.trim()}: ${phoneController.text.trim()}';
                  setState(() {
                    if (!list.contains(formatted)) {
                      list.add(formatted);
                    }
                  });
                  controller.clear();
                  Navigator.of(dialogContext).pop();
                }
              },
              child: const Text('ADD'),
            ),
          ],
        );
      },
    );
  }

  // --- INTERACTIVE PAYMENT GATEWAY SIMULATOR ---
  void _showPaymentGatewayDialog(
    BuildContext context, {
    required double amount,
    required String purpose,
    required VoidCallback onPaymentSuccess,
  }) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        int selectedTab = 0; // 0: GPay, 1: UPI QR, 2: Card
        bool processing = false;
        String statusText = 'Initializing secure payment tunnel...';
        
        final cardNoController = TextEditingController();
        final cardExpController = TextEditingController();
        final cardCvvController = TextEditingController();

        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: AppColors.cardBg,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24.0),
                side: BorderSide(color: AppColors.secondaryCyan.withValues(alpha: 0.4), width: 1.5),
              ),
              title: Row(
                children: [
                  const Icon(Icons.security, color: AppColors.secondaryCyan),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'SECURE CHECKOUT',
                      style: TextStyle(color: Colors.white, fontSize: 14.0, fontWeight: FontWeight.bold, letterSpacing: 1.0),
                    ),
                  ),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16.0),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.4),
                      borderRadius: BorderRadius.circular(16.0),
                      border: Border.all(color: AppColors.textMuted.withValues(alpha: 0.1)),
                    ),
                    child: Column(
                      children: [
                        Text(
                          purpose,
                          style: const TextStyle(color: AppColors.textSecondary, fontSize: 11.0),
                        ),
                        const SizedBox(height: 6.0),
                        Text(
                          '₹${amount.toStringAsFixed(2)}',
                          style: const TextStyle(color: AppColors.secondaryCyan, fontSize: 28.0, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16.0),

                  if (processing) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24.0),
                      child: Column(
                        children: [
                          const CircularProgressIndicator(color: AppColors.secondaryCyan),
                          const SizedBox(height: 16),
                          Text(
                            statusText,
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Colors.white, fontSize: 12.0),
                          ),
                        ],
                      ),
                    ),
                  ] else ...[
                    // Tab Selector
                    Row(
                      children: [
                        _buildTabButton(index: 0, activeIndex: selectedTab, label: 'GPay', icon: Icons.payment_rounded, onTap: () => setDialogState(() => selectedTab = 0)),
                        const SizedBox(width: 8),
                        _buildTabButton(index: 1, activeIndex: selectedTab, label: 'UPI QR', icon: Icons.qr_code_scanner_rounded, onTap: () => setDialogState(() => selectedTab = 1)),
                        const SizedBox(width: 8),
                        _buildTabButton(index: 2, activeIndex: selectedTab, label: 'Card', icon: Icons.credit_card_rounded, onTap: () => setDialogState(() => selectedTab = 2)),
                      ],
                    ),
                    const SizedBox(height: 16.0),

                    // Tab contents
                    if (selectedTab == 0) ...[
                      // Google Pay
                      InkWell(
                        onTap: () {
                          setDialogState(() {
                            processing = true;
                            statusText = 'Authorizing via Google Secure Tokens...';
                          });
                          Future.delayed(const Duration(milliseconds: 1000), () {
                            setDialogState(() => statusText = 'Processing payment transaction...');
                          });
                          Future.delayed(const Duration(milliseconds: 2200), () {
                            Navigator.of(dialogContext).pop();
                            onPaymentSuccess();
                          });
                        },
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Image.network(
                                'https://upload.wikimedia.org/wikipedia/commons/thumb/f/f2/Google_Pay_Logo.svg/512px-Google_Pay_Logo.svg.png',
                                height: 22,
                                errorBuilder: (context, error, stackTrace) => const Text('G Pay', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
                              ),
                              const SizedBox(width: 8),
                              const Text(
                                'Pay Instantly',
                                style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 14),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ] else if (selectedTab == 1) ...[
                      // UPI QR
                      Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: QrImageView(
                              data: 'upi://pay?pa=privacypark@ybl&pn=PrivacyFirst&am=$amount&cu=INR',
                              version: QrVersions.auto,
                              size: 110.0,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text('Scan using GPay, PhonePe, or BHIM UPI', style: TextStyle(color: AppColors.textSecondary, fontSize: 10)),
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: () {
                                setDialogState(() {
                                  processing = true;
                                  statusText = 'Verifying UPI dynamic transaction reference...';
                                });
                                Future.delayed(const Duration(milliseconds: 1200), () {
                                  setDialogState(() => statusText = 'Receipt authorized by bank...');
                                });
                                Future.delayed(const Duration(milliseconds: 2400), () {
                                  Navigator.of(dialogContext).pop();
                                  onPaymentSuccess();
                                });
                              },
                              icon: const Icon(Icons.check_circle_outline_rounded, size: 16),
                              label: const Text('CONFIRM MOCK UPI PAY'),
                              style: ElevatedButton.styleFrom(backgroundColor: AppColors.alertLightsOn),
                            ),
                          ),
                        ],
                      ),
                    ] else ...[
                      // Card Inputs
                      Column(
                        children: [
                          TextField(
                            controller: cardNoController,
                            decoration: const InputDecoration(
                              labelText: 'CARD NUMBER',
                              hintText: '4111 2222 3333 4444',
                              prefixIcon: Icon(Icons.credit_card_rounded),
                              contentPadding: EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                            ),
                            keyboardType: TextInputType.number,
                            style: const TextStyle(fontSize: 12.0),
                          ),
                          const SizedBox(height: 10.0),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: cardExpController,
                                  decoration: const InputDecoration(
                                    labelText: 'EXPIRY',
                                    hintText: 'MM/YY',
                                    contentPadding: EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                                  ),
                                  keyboardType: TextInputType.datetime,
                                  style: const TextStyle(fontSize: 12.0),
                                ),
                              ),
                              const SizedBox(width: 10.0),
                              Expanded(
                                child: TextField(
                                  controller: cardCvvController,
                                  decoration: const InputDecoration(
                                    labelText: 'CVV',
                                    hintText: '•••',
                                    contentPadding: EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                                  ),
                                  obscureText: true,
                                  keyboardType: TextInputType.number,
                                  style: const TextStyle(fontSize: 12.0),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16.0),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: () {
                                if (cardNoController.text.trim().isEmpty) return;
                                setDialogState(() {
                                  processing = true;
                                  statusText = 'Contacting payment gateway...';
                                });
                                Future.delayed(const Duration(milliseconds: 1000), () {
                                  setDialogState(() => statusText = 'Authenticating card secure checksum...');
                                });
                                Future.delayed(const Duration(milliseconds: 2000), () {
                                  Navigator.of(dialogContext).pop();
                                  onPaymentSuccess();
                                });
                              },
                              child: Text('PAY ₹${amount.toStringAsFixed(0)}'),
                            ),
                          ),
                        ],
                      ),
                    ],

                    const SizedBox(height: 16.0),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () => Navigator.of(dialogContext).pop(),
                          child: const Text('CANCEL', style: TextStyle(color: AppColors.textSecondary)),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildTabButton({
    required int index,
    required int activeIndex,
    required String label,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    final bool active = index == activeIndex;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: active ? AppColors.secondaryCyan.withValues(alpha: 0.15) : Colors.black.withOpacity(0.3),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: active ? AppColors.secondaryCyan : AppColors.textMuted.withValues(alpha: 0.2),
              width: 1,
            ),
          ),
          child: Column(
            children: [
              Icon(icon, size: 16, color: active ? AppColors.secondaryCyan : AppColors.textSecondary),
              const SizedBox(height: 4),
              Text(label, style: TextStyle(color: active ? Colors.white : AppColors.textSecondary, fontSize: 10, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ),
    );
  }
}
