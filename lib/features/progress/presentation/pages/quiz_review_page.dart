import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/progress_entities.dart';
import '../controllers/progress_controller.dart';

/// Quiz Review Page - Affiche les corrections après soumission
class QuizReviewPage extends StatelessWidget {
  const QuizReviewPage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<ProgressController>();
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('مراجعة الإجابات'),
        centerTitle: true,
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
      ),
      body: Obx(() {
        final result = controller.lastQuizResult.value;
        if (result == null || result.questions == null) {
          return const Center(
            child: Text('لا توجد نتائج للمراجعة'),
          );
        }

        return Column(
          children: [
            // Score Summary
            _buildScoreSummary(result),
            
            // Questions List
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: result.questions!.length,
                itemBuilder: (context, index) {
                  return _buildQuestionCard(result.questions![index], index + 1);
                },
              ),
            ),
            
            // Back Button
            Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Get.back(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'رجوع',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      }),
    );
  }

  Widget _buildScoreSummary(QuizResult result) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: result.passed
              ? [AppTheme.success, AppTheme.success.withValues(alpha: 0.8)]
              : [AppTheme.error, AppTheme.error.withValues(alpha: 0.8)],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Icon(
                result.passed ? Icons.check_circle : Icons.cancel,
                color: Colors.white,
                size: 36,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  result.passed ? 'ناجح!' : 'لم تنجح',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${result.correctAnswers}/${result.totalQuestions} إجابات صحيحة',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.9),
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '${result.score.toStringAsFixed(0)}%',
              style: TextStyle(
                color: result.passed ? AppTheme.success : AppTheme.error,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuestionCard(QuizQuestionCorrection question, int index) {
    final isCorrect = question.isCorrect;
    
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isCorrect ? AppTheme.success.withValues(alpha: 0.3) : AppTheme.error.withValues(alpha: 0.3),
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Question Header
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isCorrect 
                  ? AppTheme.success.withValues(alpha: 0.1)
                  : AppTheme.error.withValues(alpha: 0.1),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
            ),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: isCorrect ? AppTheme.success : AppTheme.error,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Icon(
                      isCorrect ? Icons.check : Icons.close,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'السؤال $index',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: isCorrect ? AppTheme.success : AppTheme.error,
                    ),
                  ),
                ),
                Text(
                  isCorrect ? 'صحيح' : 'خطأ',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: isCorrect ? AppTheme.success : AppTheme.error,
                  ),
                ),
              ],
            ),
          ),
          
          // Question Text
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              question.question,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                height: 1.5,
              ),
            ),
          ),
          
          // Answers
          if (question.type == 'mcq' && question.options != null)
            _buildMCQAnswers(question)
          else if (question.type == 'trueFalse')
            _buildTrueFalseAnswers(question)
          else
            _buildTextAnswer(question),
            
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _buildMCQAnswers(QuizQuestionCorrection question) {
    // Helper to convert letter answer to index ('a' -> 0, 'b' -> 1, etc.)
    int? letterToIndex(dynamic answer) {
      if (answer == null) return null;
      if (answer is int) return answer;
      if (answer is String && answer.isNotEmpty) {
        final letter = answer.toLowerCase();
        if (letter.length == 1 && letter.codeUnitAt(0) >= 97 && letter.codeUnitAt(0) <= 100) {
          return letter.codeUnitAt(0) - 97; // 'a' = 0, 'b' = 1, etc.
        }
        // Try parsing as integer string
        return int.tryParse(answer);
      }
      return null;
    }
    
    final userAnswerIndex = letterToIndex(question.userAnswer);
    final correctAnswerIndex = letterToIndex(question.correctAnswer);
    
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: question.options!.asMap().entries.map((entry) {
          final optionIndex = entry.key;
          final optionText = entry.value;
          final isUserAnswer = userAnswerIndex == optionIndex;
          final isCorrectAnswer = correctAnswerIndex == optionIndex;
          
          Color? backgroundColor;
          Color? borderColor;
          IconData? icon;
          
          if (isCorrectAnswer) {
            backgroundColor = AppTheme.success.withValues(alpha: 0.1);
            borderColor = AppTheme.success;
            icon = Icons.check_circle;
          } else if (isUserAnswer && !question.isCorrect) {
            backgroundColor = AppTheme.error.withValues(alpha: 0.1);
            borderColor = AppTheme.error;
            icon = Icons.cancel;
          }
          
          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: backgroundColor ?? Colors.grey.shade50,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: borderColor ?? Colors.grey.shade200,
                width: borderColor != null ? 2 : 1,
              ),
            ),
            child: Row(
              children: [
                if (icon != null)
                  Icon(icon, color: borderColor, size: 20)
                else
                  Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                  ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    optionText,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: isCorrectAnswer || isUserAnswer ? FontWeight.w600 : FontWeight.normal,
                      color: isCorrectAnswer 
                          ? AppTheme.success 
                          : (isUserAnswer && !question.isCorrect ? AppTheme.error : Colors.grey.shade700),
                    ),
                  ),
                ),
                if (isUserAnswer && !isCorrectAnswer)
                  const Text('إجابتك', style: TextStyle(color: AppTheme.error, fontSize: 12)),
                if (isCorrectAnswer)
                  const Text('الإجابة الصحيحة', style: TextStyle(color: AppTheme.success, fontSize: 12)),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildTrueFalseAnswers(QuizQuestionCorrection question) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(
            child: _buildTFOption(
              label: 'صحيح',
              value: true,
              question: question,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _buildTFOption(
              label: 'خطأ',
              value: false,
              question: question,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTFOption({
    required String label,
    required bool value,
    required QuizQuestionCorrection question,
  }) {
    // Helper to convert answer to boolean (handles string 'true'/'false')
    bool? toBool(dynamic answer) {
      if (answer == null) return null;
      if (answer is bool) return answer;
      if (answer is String) {
        return answer.toLowerCase() == 'true';
      }
      return null;
    }
    
    final userAnswerBool = toBool(question.userAnswer);
    final correctAnswerBool = toBool(question.correctAnswer);
    
    final isUserAnswer = userAnswerBool == value;
    final isCorrectAnswer = correctAnswerBool == value;
    
    Color? backgroundColor;
    Color? borderColor;
    
    if (isCorrectAnswer) {
      backgroundColor = AppTheme.success.withValues(alpha: 0.1);
      borderColor = AppTheme.success;
    } else if (isUserAnswer && !question.isCorrect) {
      backgroundColor = AppTheme.error.withValues(alpha: 0.1);
      borderColor = AppTheme.error;
    }
    
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: backgroundColor ?? Colors.grey.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: borderColor ?? Colors.grey.shade200,
          width: borderColor != null ? 2 : 1,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            isCorrectAnswer ? Icons.check_circle : (isUserAnswer ? Icons.cancel : Icons.circle_outlined),
            color: isCorrectAnswer ? AppTheme.success : (isUserAnswer ? AppTheme.error : Colors.grey),
            size: 20,
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: isCorrectAnswer ? AppTheme.success : (isUserAnswer ? AppTheme.error : Colors.grey.shade700),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextAnswer(QuizQuestionCorrection question) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'إجابتك: ${question.userAnswer ?? "—"}',
            style: TextStyle(
              color: question.isCorrect ? AppTheme.success : AppTheme.error,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (!question.isCorrect) ...[
            const SizedBox(height: 8),
            Text(
              'الإجابة الصحيحة: ${question.correctAnswer}',
              style: const TextStyle(
                color: AppTheme.success,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
