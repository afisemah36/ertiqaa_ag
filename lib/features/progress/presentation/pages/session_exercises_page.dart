import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_windowmanager/flutter_windowmanager.dart';
import 'package:get/get.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/constants/app_strings.dart';
import '../../domain/entities/progress_entities.dart';
import '../controllers/progress_controller.dart';

/// Session Exercises Page - Displays QCM Questions for a session
/// All questions are displayed immediately with single-answer selection and countdown timer
class SessionExercisesPage extends StatefulWidget {
  const SessionExercisesPage({super.key});

  @override
  State<SessionExercisesPage> createState() => _SessionExercisesPageState();
}

class _SessionExercisesPageState extends State<SessionExercisesPage> {
  final ProgressController controller = Get.find<ProgressController>();
  
  // Timer variables
  Timer? _timer;
  int _timeRemaining = 0; // in seconds
  bool _timerStarted = false;
  
  @override
  void initState() {
    super.initState();
    FlutterWindowManager.addFlags(FlutterWindowManager.FLAG_SECURE);
    final sessionId = Get.parameters['sessionId'];
    
    if (sessionId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        print('🔄 [SESSION_EXERCISES] initState sessionId=$sessionId formationId=${controller.currentFormationId.value}');

        // Load questions from session quiz endpoint for display
        await controller.loadSessionQuestions(sessionId);
        print('✅ [SESSION_EXERCISES] loadSessionQuestions done: ${controller.currentSessionQuestions.length} questions');

        await controller.loadSessionExercises(sessionId);
        print('✅ [SESSION_EXERCISES] loadSessionExercises done');

        // Also load via random quiz endpoint to get server-persisted timer (remaining_seconds)
        await controller.loadRandomQuizQuestions('seance', sessionId);
        print('✅ [SESSION_EXERCISES] loadRandomQuizQuestions done: timeLimit=${controller.randomQuizTimeLimit.value}min remaining=${controller.randomQuizRemainingSeconds.value}sec');

        _startTimer();
      });
    }
  }
  
  void _startTimer() {
    if (_timerStarted) return;

    final questionCount = controller.currentSessionQuestions.length;

    // ── DEBUG LOGS ────────────────────────────────────────────────────────
    print('🚀 [TIMER] _startTimer() called:');
    print('   currentSessionQuestions.length  = $questionCount');
    print('   randomQuizQuestions.length      = ${controller.randomQuizQuestions.length}');
    print('   randomQuizTimeLimit.value       = ${controller.randomQuizTimeLimit.value} min');
    print('   randomQuizRemainingSeconds.value= ${controller.randomQuizRemainingSeconds.value} sec');
    // ─────────────────────────────────────────────────────────────────────

    if (questionCount == 0) {
      print('⚠️  [TIMER] ABORT: currentSessionQuestions is empty, timer not started');
      return;
    }

    // Use server-side remaining_seconds for timer persistence (resumes on reconnect)
    final serverSeconds = controller.randomQuizRemainingSeconds.value;
    // Fallback: use time_limit from formation settings (in minutes → seconds)
    final timeLimitSeconds = controller.randomQuizTimeLimit.value > 0
        ? controller.randomQuizTimeLimit.value * 60
        : questionCount * 60;

    final chosenSeconds = serverSeconds > 0 ? serverSeconds : timeLimitSeconds;

    // ── DEBUG LOGS ────────────────────────────────────────────────────────
    print('⏱️  [TIMER] Choosing timer value:');
    print('   serverSeconds    = $serverSeconds');
    print('   timeLimitSeconds = $timeLimitSeconds');
    print('   CHOSEN           = $chosenSeconds sec = ${chosenSeconds ~/ 60}m ${chosenSeconds % 60}s');
    print('   source           = ${serverSeconds > 0 ? "SERVER (remaining_seconds)" : "FALLBACK (timeLimit * 60)"}');
    // ─────────────────────────────────────────────────────────────────────

    setState(() {
      _timeRemaining = chosenSeconds;
      _timerStarted = true;
    });
    
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_timeRemaining > 0) {
        setState(() {
          _timeRemaining--;
        });
      } else {
        _timer?.cancel();
        _showTimeUpDialog();
      }
    });
  }
  
  void _showTimeUpDialog() {
    Get.dialog(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Column(
          children: [
            Icon(Icons.timer_off, size: 60, color: AppTheme.error),
            const SizedBox(height: 12),
            const Text('انتهى الوقت! ⏰', style: TextStyle(fontSize: 22)),
          ],
        ),
        content: const Text(
          'لقد انتهى الوقت المخصص للإجابة على الأسئلة.',
          textAlign: TextAlign.center,
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              Get.back();
              _showResults();
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryColor),
            child: const Text('عرض النتائج', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
      barrierDismissible: false,
    );
  }
  
  String _formatTime(int seconds) {
    final minutes = seconds ~/ 60;
    final secs = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }
  
  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {},
      child: Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text(AppStrings.exercisesQCM),
        centerTitle: true,
        actions: [
          // Timer display
          if (_timerStarted)
            Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: _timeRemaining < 60 
                    ? AppTheme.error.withValues(alpha: 0.1)
                    : AppTheme.primaryColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.timer,
                    size: 16,
                    color: _timeRemaining < 60 ? AppTheme.error : AppTheme.primaryColor,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    _formatTime(_timeRemaining),
                    style: TextStyle(
                      color: _timeRemaining < 60 ? AppTheme.error : AppTheme.primaryColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          // Answered count
          Obx(() {
            final answered = controller.selectedAnswers.length;
            final total = controller.currentSessionQuestions.length;
            if (total > 0) {
              return Container(
                margin: const EdgeInsets.only(right: 16),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.check_circle_outline, size: 16, color: AppTheme.primaryColor),
                    const SizedBox(width: 4),
                    Text(
                      '$answered/$total',
                      style: const TextStyle(
                        color: AppTheme.primaryColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              );
            }
            return const SizedBox.shrink();
          }),
        ],
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }

        final questions = controller.currentSessionQuestions;
        
        if (questions.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.quiz_outlined,
                  size: 80,
                  color: Colors.grey.shade300,
                ),
                const SizedBox(height: 16),
                Text(
                  'لا توجد أسئلة متاحة لهذا المقرر',
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          );
        }

        // Start timer if not started yet
        if (!_timerStarted && questions.isNotEmpty) {
          WidgetsBinding.instance.addPostFrameCallback((_) => _startTimer());
        }

        return Column(
          children: [
            // Header info with timer
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withValues(alpha: 0.05),
                border: Border(
                  bottom: BorderSide(color: Colors.grey.shade200),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'اختبر فهمك للمقرر',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey.shade800,
                          ),
                        ),
                      ),
                      // Large timer display
                      if (_timerStarted)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(
                            color: _timeRemaining < 60
                                ? AppTheme.error.withValues(alpha: 0.1)
                                : Colors.green.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: _timeRemaining < 60 ? AppTheme.error : Colors.green,
                              width: 1.5,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.access_time,
                                size: 20,
                                color: _timeRemaining < 60 ? AppTheme.error : Colors.green,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                _formatTime(_timeRemaining),
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: _timeRemaining < 60 ? AppTheme.error : Colors.green,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'أجب على الأسئلة التالية - كل سؤال له إجابة واحدة صحيحة',
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            // Questions list
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: questions.length,
                itemBuilder: (context, index) {
                  final question = questions[index];
                  return _buildQuestionCard(question, index);
                },
              ),
            ),
            // Submit button
            _buildSubmitButton(),
          ],
        );
      }),
    ));
  }

  Widget _buildQuestionCard(QuizQuestion question, int index) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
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
          // Question header
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withValues(alpha: 0.05),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Center(
                    child: Text(
                      '${index + 1}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    question.question,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      height: 1.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Answer options
          Padding(
            padding: const EdgeInsets.all(16),
            child: _buildAnswerOptions(question),
          ),
        ],
      ),
    );
  }

  Widget _buildAnswerOptions(QuizQuestion question) {
    switch (question.type) {
      case QuestionType.mcq:
        return _buildMCQOptions(question);
      case QuestionType.trueFalse:
        return _buildTrueFalseOptions(question);
      case QuestionType.shortText:
        return _buildTextInput(question);
    }
  }

  Widget _buildMCQOptions(QuizQuestion question) {
    if (question.options == null) return const SizedBox.shrink();

    return Obx(() {
      final selectedAnswer = controller.selectedAnswers[question.id];
      
      return Column(
        children: question.options!.asMap().entries.map((entry) {
          final optionIndex = entry.key;
          final optionText = entry.value;
          final isSelected = selectedAnswer == optionIndex;
          
          return GestureDetector(
            onTap: () => controller.selectAnswer(question.id, optionIndex),
            child: Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isSelected 
                    ? AppTheme.primaryColor.withValues(alpha: 0.1) 
                    : Colors.grey.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSelected 
                      ? AppTheme.primaryColor 
                      : Colors.grey.shade200,
                  width: isSelected ? 2 : 1,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isSelected 
                          ? AppTheme.primaryColor 
                          : Colors.white,
                      border: Border.all(
                        color: isSelected 
                            ? AppTheme.primaryColor 
                            : Colors.grey.shade300,
                        width: 2,
                      ),
                    ),
                    child: isSelected
                        ? const Icon(Icons.check, size: 14, color: Colors.white)
                        : null,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      optionText,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                        color: isSelected 
                            ? AppTheme.primaryColor 
                            : Colors.grey.shade700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      );
    });
  }

  Widget _buildTrueFalseOptions(QuizQuestion question) {
    return Obx(() {
      final selectedAnswer = controller.selectedAnswers[question.id];
      
      return Row(
        children: [
          Expanded(
            child: _buildTrueFalseButton(
              question: question,
              value: true,
              label: 'صحيح',
              icon: Icons.check_circle_outline,
              isSelected: selectedAnswer == true,
              color: AppTheme.success,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: _buildTrueFalseButton(
              question: question,
              value: false,
              label: 'خطأ',
              icon: Icons.cancel_outlined,
              isSelected: selectedAnswer == false,
              color: AppTheme.error,
            ),
          ),
        ],
      );
    });
  }

  Widget _buildTrueFalseButton({
    required QuizQuestion question,
    required bool value,
    required String label,
    required IconData icon,
    required bool isSelected,
    required Color color,
  }) {
    return GestureDetector(
      onTap: () => controller.selectAnswer(question.id, value),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: isSelected ? color.withValues(alpha: 0.1) : Colors.grey.shade50,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? color : Colors.grey.shade200,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              size: 32,
              color: isSelected ? color : Colors.grey.shade400,
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 16,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                color: isSelected ? color : Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextInput(QuizQuestion question) {
    return TextField(
      onChanged: (value) => controller.setTextAnswer(question.id, value),
      decoration: InputDecoration(
        hintText: 'أدخل إجابتك هنا...',
        hintStyle: TextStyle(color: Colors.grey.shade400),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade200),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppTheme.primaryColor, width: 2),
        ),
        filled: true,
        fillColor: Colors.grey.shade50,
        contentPadding: const EdgeInsets.all(16),
      ),
      maxLines: 3,
    );
  }

  Widget _buildSubmitButton() {
    return Obx(() {
      final answered = controller.selectedAnswers.length;
      final total = controller.currentSessionQuestions.length;
      final allAnswered = answered == total && total > 0;
      
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 10,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Progress indicator
              if (total > 0) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: answered / total,
                    backgroundColor: Colors.grey.shade200,
                    valueColor: AlwaysStoppedAnimation(
                      allAnswered ? AppTheme.success : AppTheme.primaryColor,
                    ),
                    minHeight: 6,
                  ),
                ),
                const SizedBox(height: 12),
              ],
              // Submit button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: allAnswered ? _showResults : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: allAnswered ? AppTheme.success : Colors.grey,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: Colors.grey.shade300,
                    disabledForegroundColor: Colors.grey.shade500,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(allAnswered ? Icons.check_circle : Icons.pending),
                      const SizedBox(width: 8),
                      Text(
                        allAnswered 
                            ? 'إرسال الإجابات'
                            : 'أجب على جميع الأسئلة ($answered/$total)',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    });
  }

  void _showResults() async {
    _timer?.cancel(); // Stop the timer
    
    final questions = controller.currentSessionQuestions;
    final sessionId = Get.parameters['sessionId'];
    
    if (sessionId == null || questions.isEmpty) {
      Get.snackbar('خطأ', 'لا يمكن حفظ النتائج');
      return;
    }
    
    // Show loading dialog while submitting to backend
    Get.dialog(
      const Center(child: CircularProgressIndicator()),
      barrierDismissible: false,
    );

    // Submit to backend — backend grades the answers authoritatively
    final quizResult = await controller.submitSessionQuiz(sessionId);

    Get.back(); // Close loading dialog

    // Use backend score (authoritative) — API doesn't return correct_answer to client
    final backendScore = quizResult?.score ?? 0.0;
    final backendCorrect = quizResult?.correctAnswers ?? 0;
    final backendTotal = quizResult?.totalQuestions ?? questions.length;
    final passingScore = controller.randomQuizPassingScore.value;
    final passed = quizResult?.passed ?? (backendScore >= passingScore);
    final score = backendScore;
    final correctCount = backendCorrect;

    // Show final result dialog without retry
    Get.dialog(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Column(
          children: [
            Icon(
              passed ? Icons.celebration : Icons.sentiment_dissatisfied,
              size: 60,
              color: passed ? AppTheme.success : AppTheme.error,
            ),
            const SizedBox(height: 12),
            Text(
              passed ? 'أحسنت! 🎉' : 'للأسف لم تنجح',
              style: const TextStyle(fontSize: 22),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: passed
                    ? AppTheme.success.withValues(alpha: 0.1)
                    : AppTheme.error.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  Text(
                    '${score.toInt()}%',
                    style: TextStyle(
                      fontSize: 40,
                      fontWeight: FontWeight.bold,
                      color: passed ? AppTheme.success : AppTheme.error,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '$correctCount من $backendTotal إجابات صحيحة',
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.info.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.info.withValues(alpha: 0.3)),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.info_outline, color: AppTheme.info, size: 18),
                        SizedBox(width: 8),
                        Text(
                          'لا يمكن إعادة الاختبار',
                          style: TextStyle(
                            color: AppTheme.info,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          // View corrections button
          if (controller.lastQuizResult.value?.questions != null)
            TextButton.icon(
              onPressed: () {
                Get.back(); // Close dialog
                Get.toNamed('/quizzes/${controller.lastQuizResult.value!.quizId}/review');
              },
              icon: const Icon(Icons.assignment_turned_in),
              label: const Text('مراجعة الإجابات'),
            ),
          
          // Next lesson button - Now always available regardless of 'passed'
          ElevatedButton.icon(
            onPressed: () async {
              Get.back(); // Close dialog
              // Mark session complete and navigate to next
              await controller.markSessionComplete(
                sessionId,
                formationId: controller.currentFormationId.value.isNotEmpty
                    ? controller.currentFormationId.value
                    : null,
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: passed ? AppTheme.success : AppTheme.primaryColor,
            ),
            icon: const Icon(Icons.arrow_forward, color: Colors.white),
            label: const Text('المقرر التالي', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
      barrierDismissible: false,
    );
  }
}
