import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../core/theme/app_theme.dart';
import '../controllers/progress_controller.dart';

/// Page de résultats du quiz — récupère toujours les corrections depuis le serveur
class RandomQuizResultsPage extends StatefulWidget {
  const RandomQuizResultsPage({super.key});

  @override
  State<RandomQuizResultsPage> createState() => _RandomQuizResultsPageState();
}

class _RandomQuizResultsPageState extends State<RandomQuizResultsPage> {
  final ProgressController controller = Get.find<ProgressController>();

  late String type;
  late String sourceId;
  late String formationId;

  @override
  void initState() {
    super.initState();
    type = Get.parameters['type'] ?? 'seance';
    sourceId = Get.parameters['id'] ?? '';
    formationId = Get.parameters['formation_id']
        ?? (controller.currentFormationId.value.isNotEmpty
            ? controller.currentFormationId.value
            : '');

    if (sourceId.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        // Only re-fetch if result data is not already loaded (e.g. navigated directly)
        if (controller.randomQuizResult.isEmpty || controller.randomQuizQuestions.isEmpty) {
          controller.loadRandomQuizQuestions(
            type,
            sourceId,
            formationId: formationId.isNotEmpty ? formationId : null,
          );
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('نتائج الاختبار'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            // Recharger les séances et la progression avant de revenir
            // pour que l'état (quiz soumis, séance complète) soit à jour
            if (formationId.isNotEmpty) {
              controller.loadSessions(formationId);
            }
            Get.back();
          },
        ),
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }

        final result = controller.randomQuizResult;
        final questions = controller.randomQuizQuestions;

        if (questions.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.error_outline, size: 64, color: Colors.grey.shade400),
                const SizedBox(height: 16),
                const Text('لم يتم العثور على النتائج', style: TextStyle(fontSize: 18)),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () => Get.back(),
                  child: const Text('العودة'),
                ),
              ],
            ),
          );
        }

        final score = result['score_percentage'] ?? result['score'] ?? 0;
        final correct = result['correct_count'] ?? result['correct_answers'] ?? 0;
        final total = result['total_questions'] ?? questions.length;
        // Utiliser le champ passed retourné par le backend (respecte le passing_score de la formation)
        final isPassed = result['passed'] == true;

        return Column(
          children: [
            // Score header
            Container(
              padding: const EdgeInsets.all(24),
              color: isPassed ? Colors.green.shade50 : Colors.orange.shade50,
              child: Column(
                children: [
                  Text(
                    isPassed ? 'أحسنت! 🎉' : 'انتهى الاختبار 📝',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: isPassed ? Colors.green.shade900 : AppTheme.primaryColor,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'نتيجتك: $correct من $total ($score%)',
                    style: TextStyle(
                      fontSize: 18,
                      color: isPassed ? Colors.green.shade700 : Colors.orange.shade700,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ElevatedButton(
                        onPressed: () {
                          if (formationId.isNotEmpty) {
                            controller.loadSessions(formationId);
                          }
                          Get.back();
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: AppTheme.primaryColor,
                          side: BorderSide(color: AppTheme.primaryColor),
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: const Text('العودة'),
                      ),
                      if (formationId.isNotEmpty) ...[
                        const SizedBox(width: 12),
                        ElevatedButton.icon(
                          onPressed: () {
                            controller.loadSessions(formationId);
                            Get.offAllNamed('/my-formations/$formationId');
                          },
                          icon: const Icon(Icons.home_outlined, size: 18),
                          label: const Text('صفحة الدورة'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primaryColor,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),

            // Questions review
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: questions.length,
                itemBuilder: (context, index) {
                  final question = questions[index];
                  return _buildResultCard(question, index);
                },
              ),
            ),
          ],
        );
      }),
    );
  }

  Widget _buildResultCard(Map<String, dynamic> question, int index) {
    final isCorrect = question['is_correct'] == true;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isCorrect ? Colors.green.shade200 : Colors.red.shade200,
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isCorrect ? Colors.green.shade50 : Colors.red.shade50,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 12,
                  backgroundColor: isCorrect ? Colors.green : Colors.red,
                  child: Icon(
                    isCorrect ? Icons.check : Icons.close,
                    size: 16,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  'السؤال ${index + 1}',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: isCorrect ? Colors.green.shade900 : Colors.red.shade900,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  question['question_text'] ?? '',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 16),
                _buildResultOptions(question),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResultOptions(Map<String, dynamic> question) {
    // Options may come as Map<String, dynamic> OR as List<Map> from returnCompletedQuizResults
    Map<String, String> optionsMap = {};
    final rawOptions = question['options'];

    if (rawOptions is Map) {
      // Map format: {'a': 'text', 'b': 'text', ...}
      rawOptions.forEach((key, value) {
        final text = value?.toString() ?? '';
        if (text.isNotEmpty) optionsMap[key.toString()] = text;
      });
    } else if (rawOptions is List) {
      // List format from returnCompletedQuizResults: [{'key': 'a', 'text': '...'}, ...]
      for (var opt in rawOptions) {
        if (opt is Map && opt['key'] != null) {
          final text = opt['text']?.toString() ?? '';
          if (text.isNotEmpty) optionsMap[opt['key'].toString()] = text;
        }
      }
    }

    final userAnswer = question['user_answer']?.toString()
        ?? question['selected_answer']?.toString();
    final correctAnswer = question['correct_answer']?.toString();

    // Resolve answer values to letter keys (a, b, c, d)
    // Backend may return the full text instead of a letter key
    String? resolveToKey(String? answer) {
      if (answer == null) return null;
      final lower = answer.toLowerCase().trim();
      if (['a', 'b', 'c', 'd'].contains(lower)) return lower;
      // Find matching option by text
      for (var entry in optionsMap.entries) {
        if (entry.value.toLowerCase().trim() == lower) {
          return entry.key;
        }
      }
      return answer;
    }

    final correctKey = resolveToKey(correctAnswer);
    final userKey = resolveToKey(userAnswer);

    final optionKeys = optionsMap.keys.toList();

    return Column(
      children: optionKeys.map((key) {
        final optionText = optionsMap[key] ?? '';
        final isUserAnswer = userKey == key;
        final isCorrectAnswer = correctKey == key;

        Color bgColor = Colors.grey.shade50;
        Color borderColor = Colors.grey.shade200;

        if (isCorrectAnswer) {
          bgColor = Colors.green.shade50;
          borderColor = Colors.green;
        } else if (isUserAnswer && !isCorrectAnswer) {
          bgColor = Colors.red.shade50;
          borderColor = Colors.red;
        }

        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: borderColor),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  optionText,
                  style: TextStyle(
                    color: isCorrectAnswer
                        ? Colors.green.shade900
                        : (isUserAnswer ? Colors.red.shade900 : Colors.black87),
                    fontWeight: (isUserAnswer || isCorrectAnswer) ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ),
              if (isCorrectAnswer)
                const Icon(Icons.check_circle, color: Colors.green, size: 20),
              if (isUserAnswer && !isCorrectAnswer)
                const Icon(Icons.cancel, color: Colors.red, size: 20),
            ],
          ),
        );
      }).toList(),
    );
  }
}
