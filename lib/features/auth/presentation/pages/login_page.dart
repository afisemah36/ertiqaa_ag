import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/utils/responsive_helper.dart';
import '../../../../core/utils/responsive_layout.dart';
import '../controllers/auth_controller.dart';

/// صفحة تسجيل الدخول
class LoginPage extends GetView<AuthController> {
  const LoginPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          child: ResponsiveFormBox(
            child: Padding(
              padding: ResponsiveHelper.scaledAllPadding(context, 24),
              child: Form(
                key: controller.loginFormKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(height: ResponsiveHelper.wp(context, 40)),
                    _buildHeader(context),
                    SizedBox(height: ResponsiveHelper.wp(context, 48)),
                    _buildEmailField(context),
                    SizedBox(height: ResponsiveHelper.wp(context, 16)),
                    _buildPasswordField(context),
                    SizedBox(height: ResponsiveHelper.wp(context, 8)),
                    _buildRememberMeCheckbox(context),
                    SizedBox(height: ResponsiveHelper.wp(context, 4)),
                    _buildForgotPassword(context),
                    SizedBox(height: ResponsiveHelper.wp(context, 32)),
                    _buildLoginButton(context),
                    SizedBox(height: ResponsiveHelper.wp(context, 24)),
                    _buildDivider(context),
                    SizedBox(height: ResponsiveHelper.wp(context, 24)),
                    _buildRegisterLink(context),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final logoSize = ResponsiveHelper.value<double>(context, phone: 80, tablet7: 100, tablet10: 120);
    final logoInnerSize = ResponsiveHelper.value<double>(context, phone: 50, tablet7: 65, tablet10: 80);

    return Column(
      children: [
        Container(
          width: logoSize,
          height: logoSize,
          decoration: BoxDecoration(
            gradient: AppTheme.primaryGradient,
            borderRadius: BorderRadius.circular(ResponsiveHelper.wp(context, 20)),
            boxShadow: [
              BoxShadow(
                color: AppTheme.primaryColor.withOpacity(0.3),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(ResponsiveHelper.wp(context, 20)),
            child: Image.asset(
              'assets/images/logo.png',
              width: logoInnerSize,
              height: logoInnerSize,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) {
                return Icon(
                  Icons.school_rounded,
                  size: ResponsiveHelper.iconSize(context, 40),
                  color: AppTheme.surfaceColor,
                );
              },
            ),
          ),
        ),
        SizedBox(height: ResponsiveHelper.wp(context, 24)),
        Text(
          AppStrings.welcomeBack,
          style: TextStyle(
            fontSize: ResponsiveHelper.sp(context, 28),
            fontWeight: FontWeight.bold,
            color: AppTheme.textPrimary,
          ),
        ),
        SizedBox(height: ResponsiveHelper.wp(context, 8)),
        Text(
          AppStrings.enterCredentials,
          style: TextStyle(
            fontSize: ResponsiveHelper.sp(context, 14),
            color: AppTheme.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildEmailField(BuildContext context) {
    return TextFormField(
      controller: controller.emailController,
      keyboardType: TextInputType.emailAddress,
      validator: controller.validateEmail,
      textDirection: TextDirection.ltr,
      style: TextStyle(fontSize: ResponsiveHelper.sp(context, 14)),
      decoration: InputDecoration(
        labelText: AppStrings.email,
        hintText: 'example@email.com',
        prefixIcon: const Icon(Icons.email_outlined),
        filled: true,
        fillColor: AppTheme.inputFillColor,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppTheme.borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppTheme.primaryColor, width: 2),
        ),
      ),
    );
  }

  Widget _buildPasswordField(BuildContext context) {
    return Obx(() => TextFormField(
          controller: controller.passwordController,
          obscureText: !controller.isPasswordVisible.value,
          validator: controller.validatePassword,
          textDirection: TextDirection.ltr,
          style: TextStyle(fontSize: ResponsiveHelper.sp(context, 14)),
          decoration: InputDecoration(
            labelText: AppStrings.password,
            hintText: '••••••••',
            prefixIcon: const Icon(Icons.lock_outline),
            suffixIcon: IconButton(
              icon: Icon(
                controller.isPasswordVisible.value
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
              ),
              onPressed: controller.togglePasswordVisibility,
            ),
            filled: true,
            fillColor: AppTheme.inputFillColor,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppTheme.borderColor),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppTheme.primaryColor, width: 2),
            ),
          ),
        ));
  }

  Widget _buildForgotPassword(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: TextButton(
        onPressed: controller.goToForgotPassword,
        child: Text(
          AppStrings.forgotPassword,
          style: TextStyle(
            color: AppTheme.primaryColor,
            fontWeight: FontWeight.w600,
            fontSize: ResponsiveHelper.sp(context, 14),
          ),
        ),
      ),
    );
  }

  Widget _buildRememberMeCheckbox(BuildContext context) {
    return Obx(() => Row(
          children: [
            Checkbox(
              value: controller.rememberMe.value,
              onChanged: (_) => controller.toggleRememberMe(),
              activeColor: AppTheme.primaryColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            GestureDetector(
              onTap: controller.toggleRememberMe,
              child: Text(
                AppStrings.rememberMe,
                style: TextStyle(
                  color: AppTheme.textSecondary,
                  fontWeight: FontWeight.w500,
                  fontSize: ResponsiveHelper.sp(context, 14),
                ),
              ),
            ),
          ],
        ));
  }

  Widget _buildLoginButton(BuildContext context) {
    return Obx(() => SizedBox(
          height: ResponsiveHelper.value<double>(context, phone: 56, tablet7: 60, tablet10: 64),
          child: ElevatedButton(
            onPressed: controller.isLoading.value ? null : controller.login,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 2,
            ),
            child: controller.isLoading.value
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      color: AppTheme.surfaceColor,
                      strokeWidth: 2,
                    ),
                  )
                : Text(
                    AppStrings.login,
                    style: TextStyle(
                      fontSize: ResponsiveHelper.sp(context, 16),
                      fontWeight: FontWeight.w600,
                      color: AppTheme.surfaceColor,
                    ),
                  ),
          ),
        ));
  }

  Widget _buildDivider(BuildContext context) {
    return Row(
      children: [
        const Expanded(child: Divider(color: AppTheme.dividerColor)),
        Padding(
          padding: ResponsiveHelper.scaledSymmetricPadding(context, horizontal: 16),
          child: Text(
            'أو',
            style: TextStyle(
              color: AppTheme.textLight,
              fontWeight: FontWeight.w500,
              fontSize: ResponsiveHelper.sp(context, 14),
            ),
          ),
        ),
        const Expanded(child: Divider(color: AppTheme.dividerColor)),
      ],
    );
  }

  Widget _buildRegisterLink(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          AppStrings.dontHaveAccount,
          style: TextStyle(
            color: AppTheme.textSecondary,
            fontSize: ResponsiveHelper.sp(context, 14),
          ),
        ),
        TextButton(
          onPressed: controller.goToRegister,
          child: Text(
            AppStrings.registerNow,
            style: TextStyle(
              color: AppTheme.primaryColor,
              fontWeight: FontWeight.bold,
              fontSize: ResponsiveHelper.sp(context, 14),
            ),
          ),
        ),
      ],
    );
  }
}
