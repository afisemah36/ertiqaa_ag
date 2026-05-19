import 'package:flutter/material.dart';
import 'package:flutter_windowmanager/flutter_windowmanager.dart';
import 'package:get/get.dart';
import '../../../../core/theme/app_theme.dart';
import '../controllers/progress_controller.dart';
import '../widgets/exam_timer_widget.dart';

/// Page de quiz aléatoire pour les séances
/// Affiche les questions assignées et permet de soumettre les réponses
/// Après soumission, affiche les résultats avec corrections
class RandomQuizPage extends StatefulWidget {
  const RandomQuizPage({super.key});

  @override
  State<RandomQuizPage> createState() => _RandomQuizPageState();
}

class _RandomQuizPageState extends State<RandomQuizPage> {
  final ProgressController controller = Get.find<ProgressController>();
  int currentIndex = 0;

  late String type;
  late String sourceId;
  late String formationId;

  // Local flag — avoids touching any GetX observable during the build phase,
  // which would trigger "setState during build" errors during route transitions.
  bool _isInitializing = true;

  @override
  void initState() {
    super.initState();
    FlutterWindowManager.addFlags(FlutterWindowManager.FLAG_SECURE);
    type = Get.parameters['type'] ?? 'seance';
    sourceId = Get.parameters['id'] ?? '';
    // Lire le formationId depuis les paramètres de route (passé par session_detail_page)
    // Sinon on utilise currentFormationId.value du controller comme fallback
    formationId = Get.parameters['formation_id']
        ?? (controller.currentFormationId.value.isNotEmpty
            ? controller.currentFormationId.value
            : '');

    // All reactive writes happen AFTER the first frame to avoid
    // "markNeedsBuild called during build" from GetX Obx widgets.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      // Reset stale state from any previous quiz before loading new data.
      controller.resetRandomQuiz();
      if (sourceId.isNotEmpty) {
        await controller.loadRandomQuizQuestions(
          type,
          sourceId,
          formationId: formationId.isNotEmpty ? formationId : null,
        );
      }
      if (mounted) setState(() => _isInitializing = false);
    });
  }

  void _onTimerExpired() {
    // Auto-submit when timer expires
    Get.snackbar(
      'انتهى الوقت',
      'تم إرسال إجاباتك تلقائياً',
      backgroundColor: Colors.orange.shade100,
      colorText: Colors.orange.shade900,
    );
    controller.submitRandomQuiz(
      type,
      sourceId,
      formationId: formationId.isNotEmpty ? formationId : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {},
      child: Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(type == 'seance' ? 'أسئلة المقرر' : 'أسئلة الاختبار'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        actions: [
          // Timer widget in app bar - uses remaining_seconds from server
          // This ensures timer continues from where it was after app restart
          Obx(() {
            final remainingSeconds = controller.randomQuizRemainingSeconds.value;
            if (remainingSeconds > 0 && controller.randomQuizStatus.value != 'submitted') {
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ExamTimerWidget(
                  totalSeconds: remainingSeconds,
                  onExpired: _onTimerExpired,
                  primaryColor: Colors.white,
                  warningThreshold: 60,
                ),
              );
            }
            return const SizedBox.shrink();
          }),
        ],
      ),
      body: _isInitializing
          ? const Center(child: CircularProgressIndicator())
          : Obx(() {
              if (controller.isLoading.value) {
                return const Center(child: CircularProgressIndicator());
              }

              // Si le quiz est déjà soumis, rediriger vers la page de résultats
              if (controller.randomQuizStatus.value == 'submitted') {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  Get.offNamed('/random-quiz-results/$type/$sourceId');
                });
                return const Center(child: CircularProgressIndicator());
              }

              // Si pas de questions
              if (controller.randomQuizQuestions.isEmpty) {
                return _buildNoQuestionsView();
              }

              // Afficher le quiz
              return _buildQuizView();
            }),
    ));
  }

  Widget _buildNoQuestionsView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.quiz_outlined, size: 80, color: Colors.grey.shade400),
          const SizedBox(height: 16),
          Text(
            'لا توجد أسئلة متاحة',
            style: TextStyle(
              fontSize: 18,
              color: Colors.grey.shade600,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () => Get.back(),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryColor,
              foregroundColor: Colors.white,
            ),
            child: const Text('العودة'),
          ),
        ],
      ),
    );
  }

  Widget _buildQuizView() {
    final questions = controller.randomQuizQuestions;
    final currentQuestion = questions[currentIndex];
    final totalQuestions = questions.length;
    final answeredCount = controller.randomQuizAnswers.length;

    return Column(
      children: [
        // Progress bar
        Container(
          padding: const EdgeInsets.all(16),
          color: Colors.white,
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'السؤال ${currentIndex + 1} من $totalQuestions',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text(
                    'تم الإجابة: $answeredCount / $totalQuestions',
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: (currentIndex + 1) / totalQuestions,
                backgroundColor: Colors.grey.shade200,
                valueColor: AlwaysStoppedAnimation(AppTheme.primaryColor),
              ),
            ],
          ),
        ),

        // Question
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Question text
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 10,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        currentQuestion['question_text'] ?? '',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // Options
                _buildOptions(currentQuestion),
              ],
            ),
          ),
        ),

        // Navigation buttons
        _buildNavigationBar(totalQuestions, answeredCount),
      ],
    );
  }

  Widget _buildOptions(Map<String, dynamic> question) {
    final questionId = question['id'] as String? ?? '';
    final options = question['options'] as Map<String, dynamic>? ?? {};
    final selectedAnswer = controller.randomQuizAnswers[questionId];

    // Use shuffled keys for randomized display order
    final optionKeys = (question['_shuffled_keys'] as List<dynamic>?)
        ?.map((k) => k.toString()).toList()
        ?? ['a', 'b', 'c', 'd'];

    final displayLetters = ['a', 'b', 'c', 'd']; // For Arabic letter display by position
    int posIndex = 0;

    return Column(
      children: optionKeys.where((key) => options[key] != null).map((key) {
        final optionText = options[key] as String? ?? '';
        final isSelected = selectedAnswer == key;
        final displayLetter = posIndex < displayLetters.length ? displayLetters[posIndex] : key;
        posIndex++;

        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: InkWell(
            onTap: () {
              setState(() {
                controller.selectRandomQuizAnswer(questionId, key);
              });
            },
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isSelected ? AppTheme.primaryColor.withOpacity(0.1) : Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSelected ? AppTheme.primaryColor : Colors.grey.shade300,
                  width: isSelected ? 2 : 1,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: isSelected ? AppTheme.primaryColor : Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Center(
                      child: Text(
                        _getArabicLetter(displayLetter),
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: isSelected ? Colors.white : Colors.grey.shade700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      optionText,
                      style: TextStyle(
                        fontSize: 16,
                        color: isSelected ? AppTheme.primaryColor : Colors.black87,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  String _getArabicLetter(String key) {
    switch (key) {
      case 'a': return 'أ';
      case 'b': return 'ب';
      case 'c': return 'ج';
      case 'd': return 'د';
      default: return key;
    }
  }

  Widget _buildNavigationBar(int totalQuestions, int answeredCount) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Previous button
          if (currentIndex > 0)
            ElevatedButton.icon(
              onPressed: () => setState(() => currentIndex--),
              icon: const Icon(Icons.arrow_back),
              label: const Text('السابق'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.grey.shade200,
                foregroundColor: Colors.grey.shade800,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
            ),

          const Spacer(),

          // Submit button (only show when all answered or on last question)
          if (currentIndex == totalQuestions - 1 || answeredCount == totalQuestions)
            ElevatedButton.icon(
              onPressed: answeredCount > 0 ? () => _showSubmitDialog() : null,
              icon: const Icon(Icons.send),
              label: const Text('إرسال الإجابات'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
            )
          else
            ElevatedButton.icon(
              onPressed: () => setState(() => currentIndex++),
              icon: const Icon(Icons.arrow_forward),
              label: const Text('التالي'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
            ),
        ],
      ),
    );
  }

  void _showSubmitDialog() {
    final answeredCount = controller.randomQuizAnswers.length;
    final totalQuestions = controller.randomQuizQuestions.length;

    Get.dialog(
      AlertDialog(
        title: const Text('تأكيد الإرسال'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              answeredCount == totalQuestions ? Icons.check_circle : Icons.warning,
              size: 48,
              color: answeredCount == totalQuestions ? Colors.green : Colors.orange,
            ),
            const SizedBox(height: 16),
            Text(
              'لقد أجبت على $answeredCount من $totalQuestions سؤال.',
              textAlign: TextAlign.center,
            ),
            if (answeredCount < totalQuestions) ...[
              const SizedBox(height: 8),
              const Text(
                'هل تريد المتابعة؟',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text('مراجعة'),
          ),
          ElevatedButton(
            onPressed: () {
              Get.back();
              controller.submitRandomQuiz(
                type,
                sourceId,
                formationId: formationId.isNotEmpty ? formationId : null,
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
            ),
            child: const Text('إرسال'),
          ),
        ],
      ),
    );
  }
}
