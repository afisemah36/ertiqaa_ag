import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'dart:async';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/routes/app_routes.dart';
import '../controllers/auth_controller.dart';

/// صفحة التحقق من رمز إعادة تعيين كلمة المرور
class VerifyCodePage extends GetView<AuthController> {
  const VerifyCodePage({super.key});

  @override
  Widget build(BuildContext context) {
    // Start timer when page loads
    WidgetsBinding.instance.addPostFrameCallback((_) {
      controller.startResetTimer();
    });

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios),
          onPressed: () => Get.back(),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 20),
                _buildIcon(),
                const SizedBox(height: 32),
                _buildHeader(),
                const SizedBox(height: 32),
                _buildTimer(),
                const SizedBox(height: 24),
                _buildCodeFields(),
                const SizedBox(height: 32),
                _buildVerifyButton(),
                const SizedBox(height: 24),
                _buildResendButton(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildIcon() {
    return Center(
      child: Container(
        width: 100,
        height: 100,
        decoration: BoxDecoration(
          color: AppTheme.primaryColor.withOpacity(0.1),
          borderRadius: BorderRadius.circular(25),
        ),
        child: const Icon(
          Icons.email_outlined,
          size: 50,
          color: AppTheme.primaryColor,
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Obx(() => Column(
      children: [
        const Text(
          'أدخل رمز التحقق',
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: AppTheme.textPrimary,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 12),
        Text(
          'تم إرسال رمز مكون من 6 أرقام إلى\n${controller.maskedEmail.value}',
          style: TextStyle(
            fontSize: 14,
            color: AppTheme.textSecondary,
            height: 1.5,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    ));
  }

  Widget _buildTimer() {
    return Obx(() {
      final remaining = controller.resetTimerSeconds.value;
      final minutes = remaining ~/ 60;
      final seconds = remaining % 60;
      final isExpired = remaining <= 0;

      return Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 24),
        decoration: BoxDecoration(
          color: isExpired ? Colors.red.shade50 : Colors.blue.shade50,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isExpired ? Icons.timer_off : Icons.timer,
              color: isExpired ? Colors.red : AppTheme.primaryColor,
            ),
            const SizedBox(width: 8),
            Text(
              isExpired 
                  ? 'انتهت صلاحية الرمز'
                  : 'صالح لمدة ${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: isExpired ? Colors.red : AppTheme.primaryColor,
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget _buildCodeFields() {
    // Force LTR direction for code input to prevent reversal in RTL layouts
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: List.generate(6, (index) {
          return SizedBox(
            width: 52,
            height: 64,
            child: TextFormField(
              controller: controller.codeControllers[index],
              focusNode: controller.codeFocusNodes[index],
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center,
              textDirection: TextDirection.ltr,
              maxLength: 1,
              autofocus: index == 0,
              showCursor: true,
              cursorColor: AppTheme.primaryColor,
              cursorWidth: 2,
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
              decoration: InputDecoration(
                counterText: '',
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(vertical: 16),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey.shade400, width: 1.5),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey.shade400, width: 1.5),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppTheme.primaryColor, width: 2.5),
                ),
                hintText: '-',
                hintStyle: TextStyle(
                  fontSize: 24,
                  color: Colors.grey.shade300,
                  fontWeight: FontWeight.w300,
                ),
              ),
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              onChanged: (value) {
                if (value.isNotEmpty && index < 5) {
                  controller.codeFocusNodes[index + 1].requestFocus();
                }
                if (value.isEmpty && index > 0) {
                  controller.codeFocusNodes[index - 1].requestFocus();
                }
              },
            ),
          );
        }),
      ),
    );
  }

  Widget _buildVerifyButton() {
    return Obx(() => SizedBox(
      height: 56,
      child: ElevatedButton(
        onPressed: controller.isLoading.value || controller.resetTimerSeconds.value <= 0
            ? null 
            : controller.verifyResetCode,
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
                  color: Colors.white,
                  strokeWidth: 2,
                ),
              )
            : const Text(
                'تحقق من الرمز',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
      ),
    ));
  }

  Widget _buildResendButton() {
    return Center(
      child: Obx(() => TextButton(
        onPressed: controller.canResendCode.value ? controller.resendResetCode : null,
        child: Text(
          controller.canResendCode.value 
              ? 'إعادة إرسال الرمز'
              : 'يمكنك إعادة الإرسال بعد ${controller.resendCooldown.value} ثانية',
          style: TextStyle(
            color: controller.canResendCode.value 
                ? AppTheme.primaryColor 
                : Colors.grey,
          ),
        ),
      )),
    );
  }
}
