import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/network/api_client.dart';

/// صفحة إحصائيات التكوين - Formation Statistics Detail Page
/// Shows session quiz scores, test results, and summary stats
class FormationStatsPage extends StatefulWidget {
  const FormationStatsPage({super.key});

  @override
  State<FormationStatsPage> createState() => _FormationStatsPageState();
}

class _FormationStatsPageState extends State<FormationStatsPage> {
  bool isLoading = true;
  String? error;
  Map<String, dynamic>? formation;
  List<Map<String, dynamic>> sessions = [];
  List<Map<String, dynamic>> tests = [];
  Map<String, dynamic> summary = {};
  final Set<String> _expandedPhases = {};

  @override
  void initState() {
    super.initState();
    final formationId = Get.parameters['id'] ?? '';
    if (formationId.isNotEmpty) {
      _loadStats(formationId);
    }
  }

  Future<void> _loadStats(String formationId) async {
    try {
      setState(() {
        isLoading = true;
        error = null;
      });
      final response = await ApiClient().get('/progress/formation/$formationId/stats');
      if (response.statusCode == 200 && response.data['success'] == true) {
        final data = response.data['data'] ?? {};
        setState(() {
          formation = data['formation'] as Map<String, dynamic>?;
          sessions = (data['sessions'] as List? ?? [])
              .map((s) => s as Map<String, dynamic>)
              .toList();
          tests = (data['tests'] as List? ?? [])
              .map((t) => t as Map<String, dynamic>)
              .toList();
          summary = data['summary'] as Map<String, dynamic>? ?? {};
          isLoading = false;
        });
      } else {
        setState(() {
          error = 'فشل في تحميل الإحصائيات';
          isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        error = 'فشل في تحميل الإحصائيات';
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(formation?['title'] ?? 'إحصائيات الدورة'),
        centerTitle: true,
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : error != null
              ? _buildError()
              : RefreshIndicator(
                  onRefresh: () => _loadStats(Get.parameters['id'] ?? ''),
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: Column(
                      children: [
                        _buildHeader(),
                        _buildSummaryCards(),
                        _buildSessionsList(),
                        _buildQuizzesList(),
                        _buildTestsList(),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, size: 64, color: Colors.grey.shade400),
          const SizedBox(height: 16),
          Text(error!, style: TextStyle(color: Colors.grey.shade600)),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () => _loadStats(Get.parameters['id'] ?? ''),
            icon: const Icon(Icons.refresh),
            label: const Text('إعادة المحاولة'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryColor,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    if (formation == null) return const SizedBox.shrink();

    final progress = (formation!['progress'] ?? 0).toDouble();
    final isCompleted = formation!['is_completed'] == true;
    final enrolledAt = DateTime.tryParse(formation!['enrolled_at']?.toString() ?? '');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      decoration: BoxDecoration(
        color: AppTheme.primaryColor,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
      ),
      child: Column(
        children: [
          // Progress circle
          SizedBox(
            width: 100,
            height: 100,
            child: Stack(
              children: [
                Center(
                  child: SizedBox(
                    width: 100,
                    height: 100,
                    child: CircularProgressIndicator(
                      value: progress / 100,
                      strokeWidth: 8,
                      backgroundColor: Colors.white24,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        isCompleted ? Colors.greenAccent : Colors.white,
                      ),
                    ),
                  ),
                ),
                Center(
                  child: Text(
                    '${progress.toStringAsFixed(0)}%',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (isCompleted)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.greenAccent.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(
                '✓ مكتمل',
                style: TextStyle(
                  color: Colors.greenAccent,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ),
          if (enrolledAt != null) ...[
            const SizedBox(height: 8),
            Text(
              'تاريخ التسجيل: ${DateFormat('d MMM yyyy', 'ar').format(enrolledAt)}',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.8),
                fontSize: 13,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSummaryCards() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(
            child: _buildSummaryCard(
              '${summary['completed_steps'] ?? summary['completed_sessions'] ?? 0}/${summary['total_steps'] ?? summary['total_sessions'] ?? 0}',
              'الخطوات المكتملة',
              Icons.book_outlined,
              AppTheme.primaryColor,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _buildSummaryCard(
              '${(summary['quiz_average'] ?? 0).toStringAsFixed(0)}%',
              'معدل الاختبارات',
              Icons.quiz_outlined,
              Colors.orange.shade700,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _buildSummaryCard(
              '${summary['test_count'] ?? 0}',
              'الاختبارات',
              Icons.assignment_outlined,
              Colors.blue.shade700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(String value, String label, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildSessionsList() {
    if (sessions.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: Text(
            'لا توجد مقررات',
            style: TextStyle(color: Colors.grey.shade500),
          ),
        ),
      );
    }

    // Group sessions by phase
    final Map<String, List<Map<String, dynamic>>> phaseGroups = {};
    for (final session in sessions) {
      final phase = session['phase']?.toString() ?? 'بدون مرحلة';
      phaseGroups.putIfAbsent(phase, () => []);
      phaseGroups[phase]!.add(session);
    }

    // Group tests by phase name for inline display
    final Map<String, List<Map<String, dynamic>>> phaseTests = {};
    for (final test in tests) {
      final testType = test['type']?.toString() ?? '';
      if (testType == 'phase_test') {
        final testName = test['name']?.toString() ?? '';
        phaseTests.putIfAbsent(testName, () => []);
        phaseTests[testName]!.add(test);
      }
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.list_alt, color: AppTheme.primaryColor, size: 20),
              const SizedBox(width: 8),
              const Text(
                'المقررات والاختبارات',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...phaseGroups.entries.map((phaseEntry) {
            final phaseName = phaseEntry.key;
            final phaseSessions = phaseEntry.value;
            final completedInPhase = phaseSessions
                .where((s) => s['is_completed'] == true)
                .length;
            final isExpanded = _expandedPhases.contains(phaseName);
            final relatedTests = phaseTests[phaseName] ?? [];

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Clickable phase header
                GestureDetector(
                  onTap: () {
                    setState(() {
                      if (isExpanded) {
                        _expandedPhases.remove(phaseName);
                      } else {
                        _expandedPhases.add(phaseName);
                      }
                    });
                  },
                  child: Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 8, top: 4),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppTheme.primaryColor.withValues(alpha: 0.12),
                          AppTheme.primaryColor.withValues(alpha: 0.04),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(12),
                      border: Border(
                        right: BorderSide(
                          color: AppTheme.primaryColor,
                          width: 3,
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        AnimatedRotation(
                          turns: isExpanded ? 0.25 : 0,
                          duration: const Duration(milliseconds: 200),
                          child: Icon(Icons.chevron_left,
                              color: AppTheme.primaryColor, size: 20),
                        ),
                        const SizedBox(width: 6),
                        Icon(
                          isExpanded ? Icons.folder_open : Icons.folder_outlined,
                          color: AppTheme.primaryColor,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            phaseName,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.primaryColor,
                            ),
                          ),
                        ),
                        // Phase test badge
                        if (relatedTests.isNotEmpty) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            margin: const EdgeInsets.only(left: 6),
                            decoration: BoxDecoration(
                              color: relatedTests.any((t) => t['passed'] == true)
                                  ? Colors.green.shade50
                                  : Colors.orange.shade50,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  relatedTests.any((t) => t['passed'] == true)
                                      ? Icons.check_circle
                                      : Icons.pending,
                                  size: 12,
                                  color: relatedTests.any((t) => t['passed'] == true)
                                      ? Colors.green
                                      : Colors.orange,
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  'اختبار',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: relatedTests.any((t) => t['passed'] == true)
                                        ? Colors.green.shade700
                                        : Colors.orange.shade700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: completedInPhase == phaseSessions.length
                                ? Colors.green.shade100
                                : Colors.grey.shade200,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '$completedInPhase/${phaseSessions.length}',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: completedInPhase == phaseSessions.length
                                  ? Colors.green.shade700
                                  : Colors.grey.shade600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                // Animated expand/collapse for sessions
                AnimatedCrossFade(
                  firstChild: const SizedBox.shrink(),
                  secondChild: Column(
                    children: [
                      ...phaseSessions.asMap().entries.map((entry) {
                        return _buildSessionRow(entry.value, entry.key + 1);
                      }),
                      // Show phase test inline if exists
                      ...relatedTests.map((test) => _buildInlineTestRow(test)),
                    ],
                  ),
                  crossFadeState: isExpanded
                      ? CrossFadeState.showSecond
                      : CrossFadeState.showFirst,
                  duration: const Duration(milliseconds: 250),
                ),
                const SizedBox(height: 4),
              ],
            );
          }),
        ],
      ),
    );
  }

  /// Renders a circular percentage badge
  Widget _buildPercentBadge(double score, Color passColor, Color failColor) {
    final passed = score >= 60;
    final color = passed ? passColor : failColor;
    return Stack(
      alignment: Alignment.center,
      children: [
        SizedBox(
          width: 44,
          height: 44,
          child: CircularProgressIndicator(
            value: score / 100,
            strokeWidth: 4,
            backgroundColor: color.withValues(alpha: 0.15),
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
        Text(
          '${score.toStringAsFixed(0)}%',
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }

  /// Inline test result row shown within a phase group
  Widget _buildInlineTestRow(Map<String, dynamic> test) {
    final score = (test['score'] ?? 0).toDouble();
    final passed = test['passed'] == true;
    final correct = test['correct'];
    final total = test['total'];
    final hasFraction = correct != null && total != null && (total as int) > 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: passed ? Colors.green.shade50 : Colors.orange.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: passed ? Colors.green.shade300 : Colors.orange.shade300,
          width: 1.5,
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.assignment_turned_in,
            color: passed ? Colors.green : Colors.orange,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  test['type_label']?.toString() ?? 'اختبار المرحلة',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: passed ? Colors.green.shade800 : Colors.orange.shade800,
                  ),
                ),
                if (hasFraction)
                  Text(
                    '$correct/$total إجابة صحيحة',
                    style: TextStyle(fontSize: 10, color: Colors.grey.shade600),
                  ),
              ],
            ),
          ),
          _buildPercentBadge(
            score,
            Colors.green.shade600,
            Colors.orange.shade600,
          ),
        ],
      ),
    );
  }

  /// Separate quizzes section listing all session quiz attempts with percentages
  Widget _buildQuizzesList() {
    // Collect sessions that have a quiz score
    final quizzedSessions = sessions.where((s) => s['quiz_score'] != null).toList();
    if (quizzedSessions.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.quiz_outlined, color: Colors.deepPurple.shade600, size: 20),
              const SizedBox(width: 8),
              const Text(
                'نتائج تمارين الحصص',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...quizzedSessions.map((s) {
            final score = (s['quiz_score'] as num).toDouble();
            final passed = score >= 60;
            final correct = s['quiz_correct'];
            final total = s['quiz_total'];
            final hasFraction = correct != null && total != null && (total as int) > 0;

            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: passed ? Colors.green.shade200 : Colors.orange.shade200,
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: passed
                              ? Colors.green.shade50
                              : Colors.orange.shade50,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          Icons.quiz,
                          color: passed ? Colors.green.shade600 : Colors.orange.shade600,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s['title']?.toString() ?? 'تمرين',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              s['phase']?.toString() ?? '',
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.grey.shade500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      _buildPercentBadge(
                        score,
                        Colors.green.shade600,
                        Colors.orange.shade600,
                      ),
                    ],
                  ),
                  if (hasFraction) ...[
                    const SizedBox(height: 8),
                    // Score progress bar
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: score / 100,
                        minHeight: 6,
                        backgroundColor: Colors.grey.shade200,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          passed ? Colors.green.shade400 : Colors.orange.shade400,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '$correct من $total إجابة صحيحة',
                          style: TextStyle(
                            fontSize: 11,
                            color: passed
                                ? Colors.green.shade700
                                : Colors.orange.shade700,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Text(
                          passed ? '✓ ناجح' : '✗ لم يُجتز',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: passed
                                ? Colors.green.shade700
                                : Colors.orange.shade700,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildSessionRow(Map<String, dynamic> session, int index) {
    final isCompleted = session['is_completed'] == true;
    final quizScore = session['quiz_score'];
    final quizCorrect = session['quiz_correct'];
    final quizTotal = session['quiz_total'];
    final hasQuiz = quizScore != null;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isCompleted
              ? Colors.green.shade200
              : Colors.grey.shade200,
          width: 1,
        ),
      ),
      child: Row(
        children: [
          // Index
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: isCompleted
                  ? Colors.green.shade50
                  : Colors.grey.shade100,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Center(
              child: isCompleted
                  ? Icon(Icons.check, size: 18, color: Colors.green.shade600)
                  : Text(
                      '$index',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.grey.shade600,
                        fontSize: 13,
                      ),
                    ),
            ),
          ),
          const SizedBox(width: 12),
          // Title
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  session['title']?.toString() ?? 'مقرر',
                  style: TextStyle(
                    fontWeight: FontWeight.w500,
                    fontSize: 14,
                    color: isCompleted ? Colors.black87 : Colors.grey.shade700,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),

              ],
            ),
          ),
          // Quiz score
          if (hasQuiz) ...[
            const SizedBox(width: 8),
            Builder(builder: (_) {
              final scoreNum = (quizScore is num) ? quizScore : 0.0;
              final passed = scoreNum >= 60;
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: passed
                      ? Colors.green.shade50
                      : Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: passed
                        ? Colors.green.shade300
                        : Colors.orange.shade300,
                  ),
                ),
                child: Column(
                  children: [
                    Text(
                      '${scoreNum.toStringAsFixed(0)}%',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: passed
                            ? Colors.green.shade700
                            : Colors.orange.shade700,
                      ),
                    ),
                    if (quizCorrect != null && quizTotal != null)
                      Text(
                        '$quizCorrect/$quizTotal',
                        style: TextStyle(
                          fontSize: 10,
                          color: Colors.grey.shade600,
                        ),
                      ),
                  ],
                ),
              );
            }),
          ] else if (!isCompleted) ...[
            Text(
              '—',
              style: TextStyle(color: Colors.grey.shade400, fontSize: 16),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTestsList() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.assignment, color: Colors.orange.shade700, size: 20),
              const SizedBox(width: 8),
              const Text(
                'نتائج الاختبارات',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...tests.map((test) => _buildTestRow(test)),
        ],
      ),
    );
  }

  Widget _buildTestRow(Map<String, dynamic> test) {
    final score = (test['score'] ?? 0).toDouble();
    final passed = test['passed'] == true;
    final submittedAt = DateTime.tryParse(test['submitted_at']?.toString() ?? '');
    final correct = test['correct'];
    final total = test['total'];
    final hasFraction = correct != null && total != null && (total as int) > 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: passed ? Colors.green.shade200 : Colors.red.shade200,
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Type icon
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: passed ? Colors.green.shade50 : Colors.red.shade50,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  passed ? Icons.check_circle : Icons.cancel,
                  color: passed ? Colors.green : Colors.red,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              // Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      test['type_label']?.toString() ?? 'اختبار',
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                    ),
                    if (test['name'] != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          test['name'].toString(),
                          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                        ),
                      ),
                    if (submittedAt != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          DateFormat('d MMM yyyy', 'ar').format(submittedAt),
                          style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                        ),
                      ),
                  ],
                ),
              ),
              // Circular score badge
              _buildPercentBadge(
                score,
                Colors.green.shade600,
                Colors.red.shade600,
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Progress bar
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: score / 100,
              minHeight: 6,
              backgroundColor: Colors.grey.shade200,
              valueColor: AlwaysStoppedAnimation<Color>(
                passed ? Colors.green.shade400 : Colors.red.shade400,
              ),
            ),
          ),
          if (hasFraction) ...[
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '$correct من $total إجابة صحيحة',
                  style: TextStyle(
                    fontSize: 11,
                    color: passed ? Colors.green.shade700 : Colors.red.shade700,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  passed ? '✓ ناجح' : '✗ راسب',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: passed ? Colors.green.shade700 : Colors.red.shade700,
                  ),
                ),
              ],
            ),
          ] else ...[
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                passed ? '✓ ناجح' : '✗ راسب',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: passed ? Colors.green.shade700 : Colors.red.shade700,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
