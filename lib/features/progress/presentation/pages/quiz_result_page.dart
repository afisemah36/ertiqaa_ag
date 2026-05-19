import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/arabic_number_utils.dart';
import '../controllers/progress_controller.dart';

class QuizResultPage extends GetView<ProgressController> {
  const QuizResultPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Obx(() {
          final result = controller.lastQuizResult.value;
          if (result == null) {
            return const Center(child: CircularProgressIndicator());
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const SizedBox(height: 40),
                _buildResultIcon(result.passed),
                const SizedBox(height: 32),
                _buildResultTitle(result.passed),
                const SizedBox(height: 24),
                _buildScoreCircle(result),
                const SizedBox(height: 32),
                _buildStatsCard(result),
                const SizedBox(height: 24),
                _buildDetailsCard(result),
                const SizedBox(height: 40),
                _buildActions(result),
              ],
            ),
          );
        }),
      ),
    );
  }

  Widget _buildResultIcon(bool passed) {
    return Container(
      width: 120,
      height: 120,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: passed ? AppTheme.success.withOpacity(0.1) : AppTheme.error.withOpacity(0.1),
        boxShadow: [
          BoxShadow(
            color: (passed ? AppTheme.success : AppTheme.error).withOpacity(0.3),
            blurRadius: 30,
            spreadRadius: 10,
          ),
        ],
      ),
      child: Icon(
        passed ? Icons.emoji_events : Icons.refresh,
        size: 60,
        color: passed ? AppTheme.success : AppTheme.error,
      ),
    );
  }

  Widget _buildResultTitle(bool passed) {
    return Column(
      children: [
        Text(
          passed ? 'تهانينا!' : 'لم توفق هذه المرة...',
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: passed ? AppTheme.success : AppTheme.error,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          passed
              ? 'لقد نجحت في الاختبار!'
              : 'انتهى الاختبار، استمر في التعلم.',
          style: TextStyle(
            fontSize: 16,
            color: Colors.grey.shade600,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildScoreCircle(result) {
    final percentage = result.score.toStringAsFixed(0);
    final correct = result.correctAnswers;
    final total = result.totalQuestions;
    return Column(
      children: [
        Container(
          width: 180,
          height: 180,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: (result.passed ? AppTheme.success : AppTheme.error).withOpacity(0.07),
            border: Border.all(
              color: result.passed ? AppTheme.success : AppTheme.error,
              width: 8,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '${percentage.toArabicNumbers}%',
                style: TextStyle(
                  fontSize: 48,
                  fontWeight: FontWeight.bold,
                  color: result.passed ? AppTheme.success : AppTheme.error,
                ),
              ),
              Text(
                'النتيجة النهائية',
                style: TextStyle(color: Colors.grey.shade600),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        // X/Y (P%) summary line
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          decoration: BoxDecoration(
            color: (result.passed ? AppTheme.success : AppTheme.error).withOpacity(0.08),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(
              color: (result.passed ? AppTheme.success : AppTheme.error).withOpacity(0.3),
            ),
          ),
          child: Text(
            'النتيجة: ${correct.toString().toArabicNumbers}/${total.toString().toArabicNumbers} (${'$percentage'.toArabicNumbers}%)',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: result.passed ? AppTheme.success : AppTheme.error,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStatsCard(result) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 15)],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _StatItem(
            value: '${result.correctAnswers.toString().toArabicNumbers}/${result.totalQuestions.toString().toArabicNumbers}',
            label: 'صحيحة',
            color: AppTheme.success,
          ),
          Container(width: 1, height: 50, color: Colors.grey.shade200),
          _StatItem(
            value: (result.totalQuestions - result.correctAnswers).arabic,
            label: 'خاطئة',
            color: AppTheme.error,
          ),
          Container(width: 1, height: 50, color: Colors.grey.shade200),
          _StatItem(
            value: controller.formatTime(result.timeSpentSeconds),
            label: 'الوقت',
            color: AppTheme.info,
          ),
        ],
      ),
    );
  }

  Widget _buildDetailsCard(result) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: result.passed ? AppTheme.success.withOpacity(0.05) : AppTheme.warning.withOpacity(0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: result.passed ? AppTheme.success.withOpacity(0.2) : AppTheme.warning.withOpacity(0.2),
        ),
      ),
      child: Row(
        children: [
          Icon(
            result.passed ? Icons.verified : Icons.info_outline,
            color: result.passed ? AppTheme.success : AppTheme.warning,
            size: 32,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  result.passed ? 'اختبار ناجح' : 'الحد الأدنى للنجاح: 60%',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: result.passed ? AppTheme.success : AppTheme.warning,
                  ),
                ),
                Text(
                  result.passed
                      ? 'تم تسجيل هذه النتيجة.'
                      : 'تم تسجيل مشاركتك في هذا الاختبار.',
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActions(result) {
    return Column(
      children: [
        // Review Corrections Button
        if (result.questions != null && result.questions!.isNotEmpty) ...[
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => Get.toNamed('/quizzes/${result.quizId}/review'),
              icon: const Icon(Icons.assignment_turned_in, color: Colors.white),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.secondaryColor,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              label: const Text(
                'مراجعة الإجابات',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: () => Get.offAllNamed('/home'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryColor,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text(
              'العودة للرئيسية',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
        ),
        // Note: Quiz can only be taken once - no retry button
      ],
    );
  }
}

class _StatItem extends StatelessWidget {
  final String value;
  final String label;
  final Color color;

  const _StatItem({required this.value, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: color),
        ),
        const SizedBox(height: 4),
        Text(label, style: TextStyle(color: Colors.grey.shade600)),
      ],
    );
  }
}
