import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/routes/app_routes.dart';
import '../../domain/entities/progress_entities.dart';
import '../controllers/progress_controller.dart';

/// Test Introduction Page - Displays test info before starting
/// Shows: title, type, duration, question count, instructions
/// Timer starts only after user clicks "Start Test"
class TestIntroPage extends StatefulWidget {
  const TestIntroPage({super.key});

  @override
  State<TestIntroPage> createState() => _TestIntroPageState();
}

class _TestIntroPageState extends State<TestIntroPage> {
  late final ProgressController controller;
  Session? testSession;
  bool isLoading = true;
  int questionCount = 0; // Store locally to avoid Obx during build
  int _attemptCount = 0; // 0 = unlimited (غير محدود), >0 = actual count
  
  @override
  void initState() {
    super.initState();
    controller = Get.find<ProgressController>();
    // Delay loading to avoid setState during build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadTestData();
    });
  }
  
  Future<void> _loadTestData() async {
    final testId = Get.parameters['id'];
    final formationId = Get.parameters['formationId'];
    if (testId != null) {
      // Use loadSessionData instead of openSession to avoid navigation
      await controller.loadSessionData(testId, formationId: formationId);
      await controller.loadSessionQuestions(testId);
      if (mounted) {
        setState(() {
          testSession = controller.currentSession.value;
          questionCount = controller.currentSessionQuestions.length;
          isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 16),
              Text(
                'جاري تحميل الاختبار...',
                style: TextStyle(color: Colors.grey.shade600),
              ),
            ],
          ),
        ),
      );
    }

    if (testSession == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('خطأ')),
        body: const Center(child: Text('لم يتم العثور على الاختبار')),
      );
    }

    // Check if test already attempted (passed or failed)
    if (testSession!.quizPassed || testSession!.quizScore != null) {
      return _buildAlreadyTakenView();
    }

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    _buildHeader(),
                    _buildTestInfo(),
                    _buildInstructions(),
                    _buildTips(),
                  ],
                ),
              ),
            ),
            _buildStartButton(),
          ],
        ),
      ),
    );
  }

  /// View shown when test has already been attempted (passed or failed)
  Widget _buildAlreadyTakenView() {
    final testType = _getTestTypeInfo(testSession!.type);
    final bool passed = testSession!.quizPassed;
    final double? score = testSession!.quizScore;
    final Color headerColor = passed ? AppTheme.success : Colors.orange.shade700;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Header with gradient based on result
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [headerColor, headerColor.withValues(alpha: 0.8)],
                ),
              ),
              child: Column(
                children: [
                  // Back button
                  Align(
                    alignment: Alignment.centerRight,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        shape: BoxShape.circle,
                      ),
                      child: IconButton(
                        icon: const Icon(Icons.arrow_back, color: Colors.white),
                        onPressed: () => Get.back(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Icon(
                    passed ? Icons.check_circle : Icons.info_outline,
                    size: 80,
                    color: Colors.white,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    passed ? 'تم اجتياز الاختبار! ✓' : 'نتيجة الاختبار',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    testSession!.title,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.9),
                      fontSize: 16,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  if (score != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.25),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'النتيجة: ${score.toInt()}%',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),

            // Info card
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.1),
                            blurRadius: 20,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          Icon(
                            testType.icon,
                            size: 48,
                            color: headerColor,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            passed
                                ? 'لقد أتممت هذا الاختبار بنجاح'
                                : 'لقد أكملت هذا الاختبار',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'لا يمكن إعادة الاختبار مرة أخرى',
                            style: TextStyle(
                              color: Colors.grey.shade600,
                              fontSize: 14,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          if (testSession!.validatedAt != null) ...[
                            const SizedBox(height: 16),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              decoration: BoxDecoration(
                                color: headerColor.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.calendar_today, size: 16, color: headerColor),
                                  const SizedBox(width: 8),
                                  Text(
                                    'تم بتاريخ: ${_formatDate(testSession!.validatedAt!)}',
                                    style: TextStyle(
                                      color: headerColor,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            
            // Back button
            Padding(
              padding: const EdgeInsets.all(20),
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
                    'العودة',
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
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  Widget _buildHeader() {
    final testType = _getTestTypeInfo(testSession!.type);
    
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: testType.gradient,
      ),
      child: Column(
        children: [
          // Back button
          Align(
            alignment: Alignment.centerRight,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: IconButton(
                onPressed: () => Get.back(),
                icon: const Icon(Icons.close, color: Colors.white),
              ),
            ),
          ),
          const SizedBox(height: 16),
          // Test type icon
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withOpacity(0.3), width: 3),
            ),
            child: Icon(testType.icon, color: Colors.white, size: 40),
          ),
          const SizedBox(height: 20),
          // Test type badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              testType.label,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
          ),
          const SizedBox(height: 16),
          // Test title
          Text(
            testSession!.title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
          if (testSession!.description != null) ...[
            const SizedBox(height: 8),
            Text(
              testSession!.description!,
              style: TextStyle(
                color: Colors.white.withOpacity(0.9),
                fontSize: 14,
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTestInfo() {
    final duration = testSession!.durationMinutes;
    
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: _InfoTile(
                    icon: Icons.quiz_outlined,
                    label: 'عدد الأسئلة',
                    value: '$questionCount سؤال',
                    color: AppTheme.primaryColor,
                  ),
                ),
                Container(
                  height: 60,
                  width: 1,
                  color: Colors.grey.shade200,
                ),
                Expanded(
                  child: _InfoTile(
                    icon: Icons.timer_outlined,
                    label: 'المدة',
                    value: '$duration دقيقة',
                    color: AppTheme.warning,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _InfoTile(
                    icon: Icons.check_circle_outline,
                    label: 'نسبة النجاح',
                    value: '60%',
                    color: AppTheme.success,
                  ),
                ),
                Container(
                  height: 60,
                  width: 1,
                  color: Colors.grey.shade200,
                ),
                Expanded(
                  child: _InfoTile(
                    icon: Icons.replay,
                    label: 'المحاولات',
                    value: _attemptCount > 0 ? '$_attemptCount' : 'غير محدود',
                    color: AppTheme.secondaryColor,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInstructions() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppTheme.infoBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.primaryColor.withOpacity(0.2)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.info_outline, color: AppTheme.primaryColor),
                const SizedBox(width: 12),
                const Text(
                  'تعليمات الاختبار',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _InstructionItem(text: 'اقرأ كل سؤال بعناية قبل الإجابة'),
            _InstructionItem(text: 'لكل سؤال إجابة واحدة صحيحة فقط'),
            _InstructionItem(text: 'يمكنك تغيير إجابتك قبل الإرسال'),
            _InstructionItem(text: 'سينتهي الاختبار تلقائياً عند انتهاء الوقت'),
          ],
        ),
      ),
    );
  }

  Widget _buildTips() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.warningBg,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(Icons.lightbulb_outline, color: AppTheme.warning),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'تأكد من اتصالك بالإنترنت واستعد قبل البدء',
                style: TextStyle(
                  color: Colors.grey.shade700,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStartButton() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: SafeArea(
        child: SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _startTest,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.success,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 18),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              elevation: 4,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.play_arrow, size: 24),
                const SizedBox(width: 8),
                const Text(
                  'ابدأ الاختبار',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _startTest() {
    // Navigate to exercises page which will start the timer
    Get.offNamed(
      AppRoutes.sessionExercises.replaceFirst(':sessionId', testSession!.id),
    );
  }

  _TestTypeInfo _getTestTypeInfo(String type) {
    switch (type) {
      case 'session_quiz':
      case 'quiz':
        return _TestTypeInfo(
          label: 'اختبار المقرر',
          icon: Icons.quiz_outlined,
          gradient: AppTheme.primaryGradient,
        );
      case 'phase_test':
        return _TestTypeInfo(
          label: 'اختبار المرحلة',
          icon: Icons.assignment,
          gradient: const LinearGradient(
            colors: [Color(0xFFFF6B35), Color(0xFFD4380D)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        );
      case 'level_test':
        return _TestTypeInfo(
          label: 'اختبار المستوى',
          icon: Icons.workspace_premium,
          gradient: const LinearGradient(
            colors: [Color(0xFFD4A855), Color(0xFFB8860B)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        );
      case 'final_test':
        return _TestTypeInfo(
          label: 'الاختبار النهائي',
          icon: Icons.emoji_events,
          gradient: const LinearGradient(
            colors: [Color(0xFF52C41A), Color(0xFF389E0D)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        );
      case 'lesson_test':
        return _TestTypeInfo(
          label: 'اختبار الدرس',
          icon: Icons.menu_book,
          gradient: const LinearGradient(
            colors: [Color(0xFF1890FF), Color(0xFF096DD9)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        );
      case 'exercise':
      default:
        return _TestTypeInfo(
          label: 'تمرين',
          icon: Icons.edit_note,
          gradient: AppTheme.accentGradient,
        );
    }
  }
}

class _TestTypeInfo {
  final String label;
  final IconData icon;
  final LinearGradient gradient;

  _TestTypeInfo({
    required this.label,
    required this.icon,
    required this.gradient,
  });
}

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color, size: 24),
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey.shade600,
          ),
        ),
      ],
    );
  }
}

class _InstructionItem extends StatelessWidget {
  final String text;

  const _InstructionItem({required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 6),
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: AppTheme.primaryColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade700,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
