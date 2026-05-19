import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/usecases/usecase.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/user.dart';
import '../../domain/usecases/login.dart';
import '../../domain/usecases/register.dart';
import '../../domain/usecases/logout.dart';
import '../../domain/usecases/get_current_user.dart';
import '../../data/datasources/auth_local_datasource.dart';
import '../../domain/repositories/auth_repository.dart';

/// Auth Controller - Presentation layer
class AuthController extends GetxController {
  final LoginUseCase loginUseCase;
  final RegisterUseCase registerUseCase;
  final LogoutUseCase logoutUseCase;
  final GetCurrentUserUseCase getCurrentUserUseCase;
  final AuthLocalDataSource localDataSource;
  final AuthRepository authRepository;

  AuthController({
    required this.loginUseCase,
    required this.registerUseCase,
    required this.logoutUseCase,
    required this.getCurrentUserUseCase,
    required this.localDataSource,
    required this.authRepository,
  });

  // Observables
  final Rx<User?> currentUser = Rx<User?>(null);
  final RxBool isLoading = false.obs;
  final RxString errorMessage = ''.obs;
  final RxBool isPasswordVisible = false.obs;
  final RxBool isConfirmPasswordVisible = false.obs;
  final RxBool rememberMe = false.obs;

  // Form controllers - created once and reused
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController confirmPasswordController = TextEditingController();
  final TextEditingController nameController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();

  // Register extra fields
  final RxString selectedNationality = ''.obs;
  final RxString selectedResidenceCountry = ''.obs;
  final RxString selectedBirthDate = ''.obs;
  final RxString selectedPhoneCode = '+213'.obs; // Code pays par défaut (Algérie)
  final RxString selectedGender = ''.obs; // 'male' | 'female' | ''

  // Display controllers for country pickers (synced via ever)
  final TextEditingController nationalityDisplayController = TextEditingController();
  final TextEditingController residenceCountryDisplayController = TextEditingController();

  // Reset password flow
  final TextEditingController newPasswordController = TextEditingController();
  final TextEditingController confirmNewPasswordController = TextEditingController();
  final RxString maskedEmail = ''.obs;
  final RxString resetToken = ''.obs;
  final RxString resetEmail = ''.obs; // Email complet pour le reset password
  final RxString debugCode = ''.obs; // Code pour vérification locale (debug)
  final RxInt resetTimerSeconds = 1800.obs; // 30 minutes
  final RxInt resendCooldown = 0.obs;
  final RxBool canResendCode = true.obs;
  Timer? _resetTimer;
  Timer? _resendTimer;

  // Code input controllers (6 digits) - initialized in onInit for proper recreation
  late List<TextEditingController> codeControllers;
  late List<FocusNode> codeFocusNodes;

  // Form keys
  final loginFormKey = GlobalKey<FormState>();
  final registerFormKey = GlobalKey<FormState>();
  final forgotPasswordFormKey = GlobalKey<FormState>();
  final resetPasswordFormKey = GlobalKey<FormState>();

  @override
  void onInit() {
    super.onInit();
    // Initialize code input controllers and focus nodes
    codeControllers = List.generate(6, (_) => TextEditingController());
    codeFocusNodes = List.generate(6, (_) => FocusNode());
    _loadRememberedCredentials();

    // Sync display controllers with observables
    ever(selectedNationality, (val) => nationalityDisplayController.text = val);
    ever(selectedResidenceCountry, (val) => residenceCountryDisplayController.text = val);
  }

  @override
  void onClose() {
    _resetTimer?.cancel();
    _resendTimer?.cancel();
    nationalityDisplayController.dispose();
    residenceCountryDisplayController.dispose();
    // Dispose code input controllers and focus nodes
    for (var controller in codeControllers) {
      controller.dispose();
    }
    for (var node in codeFocusNodes) {
      node.dispose();
    }
    super.onClose();
  }

  /// Load remembered email if Remember Me was enabled
  void _loadRememberedCredentials() {
    rememberMe.value = localDataSource.getRememberMe();
    final rememberedEmail = localDataSource.getRememberedEmail();
    if (rememberedEmail != null) {
      emailController.text = rememberedEmail;
    }
  }

  /// Login user
  Future<void> login() async {
    if (!loginFormKey.currentState!.validate()) return;

    isLoading.value = true;
    errorMessage.value = '';

    final result = await loginUseCase(LoginParams(
      email: emailController.text.trim(),
      password: passwordController.text,
    ));

    result.fold(
      (failure) {
        if (failure is BlockedFailure) {
          // Afficher un dialogue de blocage spécifique
          errorMessage.value = failure.message;
          Get.dialog(
            AlertDialog(
              icon: const Icon(Icons.block, color: Colors.red, size: 48),
              title: const Text(
                'تم تعليق حسابك',
                textAlign: TextAlign.center,
                style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red),
              ),
              content: Text(
                failure.message,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16),
              ),
              actionsAlignment: MainAxisAlignment.center,
              actions: [
                TextButton(
                  onPressed: () => Get.back(),
                  child: const Text('حسناً'),
                ),
              ],
            ),
            barrierDismissible: true,
          );
        } else {
          errorMessage.value = failure.message;
          Get.snackbar(
            'خطأ',
            failure.message,
            backgroundColor: Colors.red.shade100,
            colorText: Colors.red.shade900,
            snackPosition: SnackPosition.BOTTOM,
          );
        }
      },
      (user) async {
        currentUser.value = user;
        
        // Save Remember Me preference before clearing fields
        final emailToSave = rememberMe.value ? emailController.text.trim() : null;
        await localDataSource.setRememberMe(rememberMe.value, emailToSave);
        
        // Always navigate to home/dashboard
        Get.offAllNamed(AppRoutes.home);
        
        Get.snackbar(
          'مرحباً!',
          'أهلاً ${user.name}!',
          backgroundColor: Colors.green.shade100,
          colorText: Colors.green.shade900,
          snackPosition: SnackPosition.BOTTOM,
        );
      },
    );

    isLoading.value = false;
  }

  /// Register new user
  Future<void> register() async {
    if (!registerFormKey.currentState!.validate()) return;

    if (passwordController.text != confirmPasswordController.text) {
      errorMessage.value = 'كلمات المرور غير متطابقة';
      return;
    }

    isLoading.value = true;
    errorMessage.value = '';

    // Combine phone code + phone number
    final rawPhone = phoneController.text.trim();
    final fullPhone = rawPhone.isEmpty
        ? null
        : '${selectedPhoneCode.value}$rawPhone';

    final result = await registerUseCase(RegisterParams(
      name: nameController.text.trim(),
      email: emailController.text.trim(),
      password: passwordController.text,
      phone: fullPhone,
      nationality: selectedNationality.value.isEmpty ? null : selectedNationality.value,
      residenceCountry: selectedResidenceCountry.value.isEmpty ? null : selectedResidenceCountry.value,
      birthDate: selectedBirthDate.value.isEmpty ? null : selectedBirthDate.value,
      gender: selectedGender.value.isEmpty ? null : selectedGender.value,
    ));

    result.fold(
      (failure) {
        errorMessage.value = failure.message;
        Get.snackbar(
          'خطأ',
          failure.message,
          backgroundColor: Colors.red.shade100,
          colorText: Colors.red.shade900,
          snackPosition: SnackPosition.BOTTOM,
        );
      },
      (user) {
        currentUser.value = user;
        Get.offAllNamed(AppRoutes.home);
        Get.snackbar(
          'تم إنشاء الحساب!',
          'مرحباً بك في ارتقاء، ${user.name}!',
          backgroundColor: Colors.green.shade100,
          colorText: Colors.green.shade900,
          snackPosition: SnackPosition.BOTTOM,
        );
      },
    );

    isLoading.value = false;
  }

  /// Logout user
  Future<void> logout() async {
    isLoading.value = true;

    await logoutUseCase(const NoParams());
    
    currentUser.value = null;
    isLoading.value = false;
    
    Get.offAllNamed(AppRoutes.login);
    Get.snackbar(
      'مع السلامة!',
      'تم تسجيل الخروج بنجاح',
      backgroundColor: Colors.blue.shade100,
      colorText: Colors.blue.shade900,
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  /// Forgot password - Step 1: Request code
  Future<void> forgotPassword() async {
    if (!forgotPasswordFormKey.currentState!.validate()) return;

    isLoading.value = true;
    errorMessage.value = '';

    final result = await authRepository.forgotPassword(
      email: emailController.text.trim(),
    );

    result.fold(
      (failure) {
        errorMessage.value = failure.message;
        Get.snackbar(
          'خطأ',
          failure.message,
          backgroundColor: Colors.red.shade100,
          colorText: Colors.red.shade900,
          snackPosition: SnackPosition.BOTTOM,
        );
      },
      (forgotResult) {
        if (!forgotResult.exists) {
          // Account doesn't exist - redirect to register
          Get.snackbar(
            'الحساب غير موجود',
            'لا يوجد حساب مسجل بهذا البريد الإلكتروني',
            backgroundColor: Colors.orange.shade100,
            colorText: Colors.orange.shade900,
            snackPosition: SnackPosition.BOTTOM,
          );
          Get.offNamed(AppRoutes.register);
        } else {
          // Code sent - navigate to verify page
          maskedEmail.value = forgotResult.maskedEmail ?? '';
          resetEmail.value = emailController.text.trim(); // Stocker l'email complet pour le reset
          resetTimerSeconds.value = forgotResult.expiresIn ?? 1800;
          debugCode.value = forgotResult.debugCode ?? ''; // Stocker le code pour vérification locale
          print('forgotPassword - Email stored for reset: ${resetEmail.value}');
          print('forgotPassword - Debug code stored: ${debugCode.value}');
          _clearCodeFields();
          Get.toNamed(AppRoutes.verifyResetCode);
          Get.snackbar(
            'تم إرسال الرمز!',
            forgotResult.message,
            backgroundColor: Colors.green.shade100,
            colorText: Colors.green.shade900,
            snackPosition: SnackPosition.BOTTOM,
          );
        }
      },
    );

    isLoading.value = false;
  }

  /// Start the reset timer (30 minutes countdown)
  void startResetTimer() {
    _resetTimer?.cancel();
    _resetTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (resetTimerSeconds.value > 0) {
        resetTimerSeconds.value--;
      } else {
        timer.cancel();
      }
    });
  }

  /// Resend reset code
  Future<void> resendResetCode() async {
    if (!canResendCode.value) return;

    isLoading.value = true;
    
    final result = await authRepository.forgotPassword(
      email: emailController.text.trim(),
    );

    result.fold(
      (failure) {
        Get.snackbar(
          'خطأ',
          failure.message,
          backgroundColor: Colors.red.shade100,
          colorText: Colors.red.shade900,
          snackPosition: SnackPosition.BOTTOM,
        );
      },
      (forgotResult) {
        if (forgotResult.exists) {
          resetTimerSeconds.value = forgotResult.expiresIn ?? 1800;
          _clearCodeFields();
          startResetTimer();
          
          // Start cooldown
          canResendCode.value = false;
          resendCooldown.value = 60;
          _resendTimer?.cancel();
          _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
            if (resendCooldown.value > 0) {
              resendCooldown.value--;
            } else {
              canResendCode.value = true;
              timer.cancel();
            }
          });
          
          Get.snackbar(
            'تم إعادة الإرسال',
            'تم إرسال رمز جديد إلى بريدك الإلكتروني',
            backgroundColor: Colors.green.shade100,
            colorText: Colors.green.shade900,
            snackPosition: SnackPosition.BOTTOM,
          );
        }
      },
    );

    isLoading.value = false;
  }

  /// Verify reset code - Step 2
  /// Vérification locale uniquement - le code correct est déjà reçu du backend via debug_code
  Future<void> verifyResetCode() async {
    final code = codeControllers.map((c) => c.text).join();
    final email = emailController.text.trim();
    
    // Debug logs
    print('verifyResetCode - Email: "$email"');
    print('verifyResetCode - Code entered: "$code"');
    print('verifyResetCode - Expected code: "${debugCode.value}"');
    
    if (code.length != 6) {
      Get.snackbar(
        'خطأ',
        'يرجى إدخال الرمز المكون من 6 أرقام',
        backgroundColor: Colors.red.shade100,
        colorText: Colors.red.shade900,
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    // Vérification locale UNIQUEMENT
    // Si debugCode est disponible, on compare localement
    if (debugCode.value.isNotEmpty) {
      if (code == debugCode.value) {
        // Code correct ! Navigation vers la page de reset password
        print('verifyResetCode - SUCCESS! Codes match.');
        resetToken.value = 'local_verified_${DateTime.now().millisecondsSinceEpoch}';
        _resetTimer?.cancel();
        Get.snackbar(
          'تم التحقق!',
          'تم التحقق من الرمز بنجاح',
          backgroundColor: Colors.green.shade100,
          colorText: Colors.green.shade900,
          snackPosition: SnackPosition.BOTTOM,
        );
        Get.toNamed(AppRoutes.resetPassword);
      } else {
        // Code incorrect
        print('verifyResetCode - FAILED! Code mismatch.');
        Get.snackbar(
          'خطأ',
          'رمز التحقق غير صحيح. تأكد من الرمز المرسل: ${debugCode.value}',
          backgroundColor: Colors.red.shade100,
          colorText: Colors.red.shade900,
          snackPosition: SnackPosition.BOTTOM,
          duration: const Duration(seconds: 5),
        );
      }
      return;
    }
    
    // Si pas de debugCode, afficher une erreur (ne devrait pas arriver)
    Get.snackbar(
      'خطأ',
      'لم يتم استلام رمز التحقق. يرجى طلب رمز جديد.',
      backgroundColor: Colors.red.shade100,
      colorText: Colors.red.shade900,
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  /// Reset password - Step 3
  Future<void> resetPassword() async {
    if (!resetPasswordFormKey.currentState!.validate()) return;

    if (newPasswordController.text != confirmNewPasswordController.text) {
      Get.snackbar(
        'خطأ',
        'كلمات المرور غير متطابقة',
        backgroundColor: Colors.red.shade100,
        colorText: Colors.red.shade900,
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    isLoading.value = true;

    // Si le token est local, envoyer aussi l'email
    final isLocalToken = resetToken.value.startsWith('local_verified_');
    // Utiliser resetEmail qui a été stocké lors de forgotPassword (plus fiable que emailController)
    final email = isLocalToken ? (resetEmail.value.isNotEmpty ? resetEmail.value : emailController.text.trim()) : null;
    print('resetPassword - Using email: $email, token: ${resetToken.value}');

    final result = await authRepository.resetPassword(
      token: resetToken.value,
      password: newPasswordController.text,
      email: email,
    );

    result.fold(
      (failure) {
        Get.snackbar(
          'خطأ',
          failure.message,
          backgroundColor: Colors.red.shade100,
          colorText: Colors.red.shade900,
          snackPosition: SnackPosition.BOTTOM,
        );
      },
      (_) {
        _clearResetState();
        Get.offAllNamed(AppRoutes.login);
        Get.snackbar(
          'تم بنجاح!',
          'تم تحديث كلمة المرور. يمكنك الآن تسجيل الدخول',
          backgroundColor: Colors.green.shade100,
          colorText: Colors.green.shade900,
          snackPosition: SnackPosition.BOTTOM,
          duration: const Duration(seconds: 4),
        );
      },
    );

    isLoading.value = false;
  }

  /// Clear code input fields
  void _clearCodeFields() {
    for (var controller in codeControllers) {
      controller.clear();
    }
  }

  /// Clear all reset state
  void _clearResetState() {
    _resetTimer?.cancel();
    _resendTimer?.cancel();
    resetToken.value = '';
    resetEmail.value = ''; // Nettoyer l'email de reset
    debugCode.value = ''; // Nettoyer le code de debug
    maskedEmail.value = '';
    resetTimerSeconds.value = 1800;
    _clearCodeFields();
    newPasswordController.clear();
    confirmNewPasswordController.clear();
  }

  /// Load current user from cache
  Future<void> loadCurrentUser() async {
    final result = await getCurrentUserUseCase(const NoParams());
    result.fold(
      (_) => null,
      (user) => currentUser.value = user,
    );
  }

  /// Toggle password visibility
  void togglePasswordVisibility() {
    isPasswordVisible.value = !isPasswordVisible.value;
  }

  /// Toggle confirm password visibility
  void toggleConfirmPasswordVisibility() {
    isConfirmPasswordVisible.value = !isConfirmPasswordVisible.value;
  }

  /// Toggle Remember Me
  void toggleRememberMe() {
    rememberMe.value = !rememberMe.value;
  }

  /// Clear form fields safely
  void _clearFormFields() {
    try {
      emailController.clear();
      passwordController.clear();
      confirmPasswordController.clear();
      nameController.clear();
      phoneController.clear();
      selectedNationality.value = '';
      selectedResidenceCountry.value = '';
      selectedBirthDate.value = '';
      selectedGender.value = '';
      selectedPhoneCode.value = '+213';
      nationalityDisplayController.clear();
      residenceCountryDisplayController.clear();
    } catch (e) {
      // Controllers may have been disposed, ignore
    }
  }

  /// Navigate to register page
  void goToRegister() {
    _clearFormFields();
    errorMessage.value = '';
    Get.toNamed(AppRoutes.register);
  }

  /// Navigate to login page
  void goToLogin() {
    _clearFormFields();
    errorMessage.value = '';
    Get.toNamed(AppRoutes.login);
  }

  /// Navigate to forgot password page
  void goToForgotPassword() {
    errorMessage.value = '';
    Get.toNamed(AppRoutes.forgotPassword);
  }

  /// Email validator
  String? validateEmail(String? value) {
    if (value == null || value.isEmpty) {
      return 'البريد الإلكتروني مطلوب';
    }
    if (!GetUtils.isEmail(value)) {
      return 'يرجى إدخال بريد إلكتروني صحيح';
    }
    return null;
  }

  /// Password validator
  String? validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'كلمة المرور مطلوبة';
    }
    if (value.length < 6) {
      return 'كلمة المرور يجب أن تكون 6 أحرف على الأقل';
    }
    return null;
  }

  /// Name validator
  String? validateName(String? value) {
    if (value == null || value.isEmpty) {
      return 'الاسم مطلوب';
    }
    if (value.length < 2) {
      return 'الاسم يجب أن يكون حرفين على الأقل';
    }
    return null;
  }

  /// Confirm password validator
  String? validateConfirmPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'يرجى تأكيد كلمة المرور';
    }
    if (value != passwordController.text) {
      return 'كلمات المرور غير متطابقة';
    }
    return null;
  }
}

