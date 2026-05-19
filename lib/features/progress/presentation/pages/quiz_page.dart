import 'package:flutter/material.dart';
import 'package:flutter_windowmanager/flutter_windowmanager.dart';
import 'package:get/get.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/utils/responsive_helper.dart';
import '../../../../core/utils/responsive_layout.dart';
import '../../domain/entities/progress_entities.dart';
import '../controllers/progress_controller.dart';

class QuizPage extends GetView<ProgressController> {
  const QuizPage({super.key});

  @override
  Widget build(BuildContext context) {
    FlutterWindowManager.addFlags(FlutterWindowManager.FLAG_SECURE);
    return WillPopScope(
      onWillPop: () async {
        if (controller.isQuizActive.value) {
          final shouldLeave = await _showExitDialog(context);
          return shouldLeave ?? false;
        }
        return true;
      },
      child: Scaffold(
        body: SafeArea(
          child: Obx(() {
            final quiz = controller.currentQuiz.value;
            if (quiz == null || quiz.questions.isEmpty) {
              return const Center(child: CircularProgressIndicator());
            }

            final currentQuestion = quiz.questions[controller.currentQuestionIndex.value];

            return Column(
              children: [
                _buildHeader(context, quiz),
                _buildProgressIndicator(context, quiz),
                Expanded(
                  child: SingleChildScrollView(
                    padding: ResponsiveHelper.scaledAllPadding(context, 20),
                    child: ResponsiveConstrainedBox(
                      maxWidth: ResponsiveHelper.value<double?>(context, phone: null, tablet7: 650, tablet10: 750),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildQuestionCard(context, currentQuestion),
                          SizedBox(height: ResponsiveHelper.wp(context, 24)),
                          // Render appropriate answer widget based on question type
                          _buildAnswerWidget(context, currentQuestion),
                        ],
                      ),
                    ),
                  ),
                ),
                _buildNavigationBar(context, quiz),
              ],
            );
          }),
        ),
      ),
    );
  }

  // Build the appropriate answer widget based on question type
  Widget _buildAnswerWidget(BuildContext context, QuizQuestion question) {
    switch (question.type) {
      case QuestionType.mcq:
        return Column(
          children: question.options!.asMap().entries.map(
            (entry) => _buildOptionCard(context, question.id, entry.key, entry.value),
          ).toList(),
        );
      case QuestionType.trueFalse:
        return _buildTrueFalseOptions(context, question.id);
      case QuestionType.shortText:
        return _buildShortTextInput(context, question.id);
    }
  }

  // True/False answer options
  Widget _buildTrueFalseOptions(BuildContext context, String questionId) {
    return Obx(() {
      final selectedAnswer = controller.selectedAnswers[questionId];
      return Row(
        children: [
          Expanded(
            child: _buildTrueFalseButton(
              context: context,
              questionId: questionId,
              label: AppStrings.trueOption,
              value: true,
              isSelected: selectedAnswer == true,
              icon: Icons.check_circle,
              color: AppTheme.success,
            ),
          ),
          SizedBox(width: ResponsiveHelper.wp(context, 16)),
          Expanded(
            child: _buildTrueFalseButton(
              context: context,
              questionId: questionId,
              label: AppStrings.falseOption,
              value: false,
              isSelected: selectedAnswer == false,
              icon: Icons.cancel,
              color: AppTheme.error,
            ),
          ),
        ],
      );
    });
  }

  Widget _buildTrueFalseButton({
    required BuildContext context,
    required String questionId,
    required String label,
    required bool value,
    required bool isSelected,
    required IconData icon,
    required Color color,
  }) {
    return GestureDetector(
      onTap: () => controller.selectAnswer(questionId, value),
      child: Container(
        padding: ResponsiveHelper.scaledSymmetricPadding(context, vertical: 24),
        decoration: BoxDecoration(
          color: isSelected ? color.withOpacity(0.15) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? color : Colors.grey.shade300,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            Icon(icon, color: isSelected ? color : Colors.grey, size: ResponsiveHelper.iconSize(context, 40)),
            SizedBox(height: ResponsiveHelper.wp(context, 8)),
            Text(
              label,
              style: TextStyle(
                fontSize: ResponsiveHelper.sp(context, 18),
                fontWeight: FontWeight.bold,
                color: isSelected ? color : Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Short text input field
  Widget _buildShortTextInput(BuildContext context, String questionId) {
    return Obx(() {
      final currentAnswer = controller.textAnswers[questionId] ?? '';
      return Container(
        padding: ResponsiveHelper.scaledAllPadding(context, 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              AppStrings.yourAnswer,
              style: TextStyle(
                fontSize: ResponsiveHelper.sp(context, 14),
                color: Colors.grey.shade600,
                fontWeight: FontWeight.w500,
              ),
            ),
            SizedBox(height: ResponsiveHelper.wp(context, 12)),
            TextField(
              onChanged: (value) => controller.setTextAnswer(questionId, value),
              style: TextStyle(fontSize: ResponsiveHelper.sp(context, 14)),
              decoration: InputDecoration(
                hintText: AppStrings.typeAnswer,
                filled: true,
                fillColor: Colors.grey.shade50,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppTheme.primaryColor, width: 2),
                ),
              ),
            ),
            if (currentAnswer.isNotEmpty) ...[
              SizedBox(height: ResponsiveHelper.wp(context, 8)),
              Row(
                children: [
                  Icon(Icons.edit, size: ResponsiveHelper.iconSize(context, 16), color: AppTheme.primaryColor),
                  SizedBox(width: ResponsiveHelper.wp(context, 4)),
                  Text(
                    AppStrings.answerSaved,
                    style: TextStyle(
                      color: AppTheme.primaryColor,
                      fontSize: ResponsiveHelper.sp(context, 12),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      );
    });
  }

  Widget _buildHeader(BuildContext context, quiz) {
    return Container(
      padding: ResponsiveHelper.scaledAllPadding(context, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
      ),
      child: Row(
        children: [
          SizedBox(width: ResponsiveHelper.wp(context, 12)),
          Expanded(
            child: Text(
              quiz.title,
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: ResponsiveHelper.sp(context, 16)),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Obx(() => Container(
            padding: ResponsiveHelper.scaledSymmetricPadding(context, horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: controller.timeRemaining.value < 60
                  ? AppTheme.error.withOpacity(0.1)
                  : AppTheme.warning.withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.timer,
                  size: ResponsiveHelper.iconSize(context, 18),
                  color: controller.timeRemaining.value < 60 ? AppTheme.error : AppTheme.warning,
                ),
                SizedBox(width: ResponsiveHelper.wp(context, 6)),
                Text(
                  controller.formatTime(controller.timeRemaining.value),
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: ResponsiveHelper.sp(context, 14),
                    color: controller.timeRemaining.value < 60 ? AppTheme.error : AppTheme.warning,
                  ),
                ),
              ],
            ),
          )),
        ],
      ),
    );
  }

  Widget _buildProgressIndicator(BuildContext context, quiz) {
    return Obx(() => Container(
      padding: ResponsiveHelper.scaledSymmetricPadding(context, horizontal: 20, vertical: 16),
      child: ResponsiveConstrainedBox(
        maxWidth: ResponsiveHelper.value<double?>(context, phone: null, tablet7: 650, tablet10: 750),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Question ${controller.currentQuestionIndex.value + 1}/${quiz.questions.length}',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: ResponsiveHelper.sp(context, 14)),
                ),
                Text(
                  '${controller.answeredCount}/${controller.totalQuestions} تمت الإجابة',
                  style: TextStyle(color: Colors.grey.shade600, fontSize: ResponsiveHelper.sp(context, 13)),
                ),
              ],
            ),
            SizedBox(height: ResponsiveHelper.wp(context, 12)),
            // Question dots
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: List.generate(
                  quiz.questions.length,
                  (index) => GestureDetector(
                    onTap: () => controller.goToQuestion(index),
                    child: Container(
                      width: ResponsiveHelper.value<double>(context, phone: 32, tablet7: 36, tablet10: 40),
                      height: ResponsiveHelper.value<double>(context, phone: 32, tablet7: 36, tablet10: 40),
                      margin: EdgeInsets.only(right: ResponsiveHelper.wp(context, 8)),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: controller.currentQuestionIndex.value == index
                            ? AppTheme.primaryColor
                            : controller.isQuestionAnswered(index)
                                ? AppTheme.success
                                : Colors.grey.shade200,
                      ),
                      child: Center(
                        child: Text(
                          '${index + 1}',
                          style: TextStyle(
                            color: controller.currentQuestionIndex.value == index ||
                                    controller.isQuestionAnswered(index)
                                ? Colors.white
                                : Colors.grey.shade600,
                            fontWeight: FontWeight.bold,
                            fontSize: ResponsiveHelper.sp(context, 12),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ));
  }

  Widget _buildQuestionCard(BuildContext context, question) {
    return Container(
      padding: ResponsiveHelper.scaledAllPadding(context, 24),
      decoration: BoxDecoration(
        color: AppTheme.primaryColor.withOpacity(0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.primaryColor.withOpacity(0.2)),
      ),
      child: Text(
        question.question,
        style: TextStyle(
          fontSize: ResponsiveHelper.sp(context, 18),
          fontWeight: FontWeight.w600,
          height: 1.5,
        ),
      ),
    );
  }

  Widget _buildOptionCard(BuildContext context, String questionId, int index, String option) {
    return Obx(() {
      final isSelected = controller.selectedAnswers[questionId] == index;
      return GestureDetector(
        onTap: () => controller.selectAnswer(questionId, index),
        child: Container(
          margin: EdgeInsets.only(bottom: ResponsiveHelper.wp(context, 12)),
          padding: ResponsiveHelper.scaledAllPadding(context, 16),
          decoration: BoxDecoration(
            color: isSelected ? AppTheme.primaryColor.withOpacity(0.1) : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isSelected ? AppTheme.primaryColor : Colors.grey.shade300,
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: ResponsiveHelper.value<double>(context, phone: 32, tablet7: 36, tablet10: 40),
                height: ResponsiveHelper.value<double>(context, phone: 32, tablet7: 36, tablet10: 40),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isSelected ? AppTheme.primaryColor : Colors.grey.shade200,
                ),
                child: Center(
                  child: Text(
                    String.fromCharCode(65 + index), // A, B, C, D
                    style: TextStyle(
                      color: isSelected ? Colors.white : Colors.grey.shade600,
                      fontWeight: FontWeight.bold,
                      fontSize: ResponsiveHelper.sp(context, 14),
                    ),
                  ),
                ),
              ),
              SizedBox(width: ResponsiveHelper.wp(context, 16)),
              Expanded(
                child: Text(
                  option,
                  style: TextStyle(
                    fontSize: ResponsiveHelper.sp(context, 16),
                    color: isSelected ? AppTheme.primaryColor : AppTheme.textPrimary,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
              ),
              if (isSelected)
                Icon(Icons.check_circle, color: AppTheme.primaryColor, size: ResponsiveHelper.iconSize(context, 24)),
            ],
          ),
        ),
      );
    });
  }

  Widget _buildNavigationBar(BuildContext context, quiz) {
    return Obx(() => Container(
      padding: ResponsiveHelper.scaledAllPadding(context, 20),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 10, offset: const Offset(0, -5))],
      ),
      child: ResponsiveConstrainedBox(
        maxWidth: ResponsiveHelper.value<double?>(context, phone: null, tablet7: 650, tablet10: 750),
        child: Row(
          children: [
            if (controller.currentQuestionIndex.value > 0)
              Expanded(
                child: OutlinedButton(
                  onPressed: controller.previousQuestion,
                  style: OutlinedButton.styleFrom(
                    padding: ResponsiveHelper.scaledSymmetricPadding(context, vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(
                    AppStrings.previous,
                    style: TextStyle(fontSize: ResponsiveHelper.sp(context, 14)),
                  ),
                ),
              ),
            if (controller.currentQuestionIndex.value > 0) SizedBox(width: ResponsiveHelper.wp(context, 16)),
            Expanded(
              flex: 2,
              child: ElevatedButton(
                onPressed: controller.currentQuestionIndex.value < quiz.questions.length - 1
                    ? controller.nextQuestion
                    : () => _showSubmitDialog(Get.context!),
                style: ElevatedButton.styleFrom(
                  backgroundColor: controller.currentQuestionIndex.value < quiz.questions.length - 1
                      ? AppTheme.primaryColor
                      : AppTheme.success,
                  padding: ResponsiveHelper.scaledSymmetricPadding(context, vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: Text(
                  controller.currentQuestionIndex.value < quiz.questions.length - 1
                      ? AppStrings.next
                      : AppStrings.submitQuiz,
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: ResponsiveHelper.sp(context, 15)),
                ),
              ),
            ),
          ],
        ),
      ),
    ));
  }

  Future<bool?> _showExitDialog(BuildContext context) {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('الخروج من الاختبار؟', style: TextStyle(fontSize: ResponsiveHelper.sp(context, 18))),
        content: Text('سيتم فقدان تقدمك.', style: TextStyle(fontSize: ResponsiveHelper.sp(context, 14))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
          ElevatedButton(
            onPressed: () {
              controller.isQuizActive.value = false;
              Navigator.pop(context, true);
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.error),
            child: const Text('خروج', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showSubmitDialog(BuildContext context) {
    final unanswered = controller.totalQuestions - controller.answeredCount;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('إرسال الاختبار؟', style: TextStyle(fontSize: ResponsiveHelper.sp(context, 18))),
        content: unanswered > 0
            ? Text('لديك $unanswered سؤال بدون إجابة.', style: TextStyle(fontSize: ResponsiveHelper.sp(context, 14)))
            : Text('هل أنت متأكد من الإرسال؟', style: TextStyle(fontSize: ResponsiveHelper.sp(context, 14))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('مراجعة')),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              controller.submitQuiz();
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.success),
            child: const Text('إرسال', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}
