import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../controllers/formations_controller.dart';

/// Tests List Page - Shows all tests for a formation with their dates
class FormationTestsPage extends StatefulWidget {
  const FormationTestsPage({super.key});

  @override
  State<FormationTestsPage> createState() => _FormationTestsPageState();
}

class _FormationTestsPageState extends State<FormationTestsPage> {
  late final FormationsController formationsController;
  List<Map<String, dynamic>> _tests = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    formationsController = Get.find<FormationsController>();
    
    final formationId = Get.parameters['id'] ?? '';
    if (formationId.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _loadTests(formationId);
      });
    }
  }

  Future<void> _loadTests(String formationId) async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final apiClient = ApiClient();
      
      // Check formation type to use the correct data source
      final formation = formationsController.selectedFormation.value;
      final isIndividuals = formation?.type.name == 'individuals';
      
      if (isIndividuals) {
        // For individual formations, use formationTests endpoint (training tests)
        final responses = await Future.wait([
          apiClient.get(ApiEndpoints.formationTests(formationId)),
          apiClient.get(ApiEndpoints.assessmentHistory),
        ]);
        final testsResponse = responses[0];
        final historyResponse = responses[1];
        
        // Parse completed assessments
        final completedAssessments = <String, Map<String, dynamic>>{};
        if (historyResponse.data != null && historyResponse.data['success'] == true) {
          final assessments = historyResponse.data['data']?['assessments'] as List<dynamic>? ?? [];
          for (final assessment in assessments) {
            final a = assessment as Map<String, dynamic>;
            if (a['status'] == 'completed') {
              final type = a['assessment_type']?.toString() ?? '';
              String key = '';
              if (type == 'phase_test' && a['phase_id'] != null) {
                key = 'phase_${a['phase_id']}';
              } else if (type == 'level_test' && a['level_id'] != null) {
                key = 'level_${a['level_id']}';
              } else if (type == 'final_exam' && a['formation_id'] != null) {
                key = 'final_${a['formation_id']}';
              }
              if (key.isNotEmpty) {
                completedAssessments[key] = a;
              }
            }
          }
        }
        
        if (testsResponse.data != null && testsResponse.data['success'] == true) {
          final testsList = testsResponse.data['data']?['tests'] as List<dynamic>? ?? [];
          setState(() {
            _tests = testsList.map((t) {
              final test = t as Map<String, dynamic>;
              final rawType = test['type']?.toString() ?? '';
              final status = test['status']?.toString() ?? 'locked';
              // For lesson_test, event_type is 'lesson_test'; others use 'training_test'
              final eventType = rawType == 'lesson_test' ? 'lesson_test' : 'training_test';
              return <String, dynamic>{
                'event_type': eventType,
                'type': rawType,
                'id': test['id']?.toString() ?? '',
                'title': test['title']?.toString() ?? '',
                'is_completed': status == 'passed' || status == 'failed',
                'passed': status == 'passed',
                'status_raw': status,
                'score': test['last_score'],
                'phase_id': test['phase_id'],
                'level_id': test['level_id'],
                'formation_id': formationId,
                'is_individuals': true, // flag: no date-based status
              };
            }).toList();
          });
        }
      } else {
        // For calendar-based formations (batches/sessions), use calendar endpoint
        final calendarFuture = apiClient.get(ApiEndpoints.formationCalendar(formationId));
        final historyFuture = apiClient.get(ApiEndpoints.assessmentHistory);
        
        final responses = await Future.wait([calendarFuture, historyFuture]);
        final calendarResponse = responses[0];
        final historyResponse = responses[1];
        
        // Parser l'historique des assessments complétés
        final completedAssessments = <String, Map<String, dynamic>>{};
        if (historyResponse.data != null && historyResponse.data['success'] == true) {
          final assessments = historyResponse.data['data']?['assessments'] as List<dynamic>? ?? [];
          for (final assessment in assessments) {
            final a = assessment as Map<String, dynamic>;
            if (a['status'] == 'completed') {
              final type = a['assessment_type']?.toString() ?? '';
              String key = '';
              if (type == 'phase_test' && a['phase_id'] != null) {
                key = 'phase_${a['phase_id']}';
              } else if (type == 'level_test' && a['level_id'] != null) {
                key = 'level_${a['level_id']}';
              } else if (type == 'final_exam' && a['formation_id'] != null) {
                key = 'final_${a['formation_id']}';
              }
              if (key.isNotEmpty) {
                completedAssessments[key] = a;
              }
            }
          }
        }
        
        if (calendarResponse.data != null && calendarResponse.data['success'] == true) {
          final eventsData = calendarResponse.data['data']?['events'] as List<dynamic>? ?? [];
          
          // Filter only test events (phase_test, level_test, final_exam)
          final testEvents = eventsData
              .where((e) {
                final type = e['event_type']?.toString() ?? '';
                return type == 'phase_test' || type == 'level_test' || type == 'final_exam';
              })
              .map((e) => e as Map<String, dynamic>)
              .toList();
          
          // Group by unique test (remove duplicates based on phase_id/level_id)
          final uniqueTests = <String, Map<String, dynamic>>{};
          for (final test in testEvents) {
            final type = test['event_type']?.toString() ?? '';
            String key;
            if (type == 'phase_test') {
              key = 'phase_${test['phase_id']}';
            } else if (type == 'level_test') {
              key = 'level_${test['level_id']}';
            } else {
              key = 'final_${test['formation_id']}';
            }
            
            // Keep only the first occurrence (earliest date)
            if (!uniqueTests.containsKey(key)) {
              // Fusionner avec les données de l'historique si disponibles
              final completedData = completedAssessments[key];
              if (completedData != null) {
                test['is_completed'] = true;
                test['passed'] = completedData['passed'] == true || completedData['passed'] == 1;
                test['score'] = completedData['score'];
                test['completed_at'] = completedData['completed_at'];
              }
              uniqueTests[key] = test;
            }
          }
          
          setState(() {
            _tests = uniqueTests.values.toList();
            // Sort by date
            _tests.sort((a, b) {
              final dateA = DateTime.tryParse(a['date'] ?? '') ?? DateTime.now();
              final dateB = DateTime.tryParse(b['date'] ?? '') ?? DateTime.now();
              return dateA.compareTo(dateB);
            });
          });
        }
      }
    } catch (e) {
      setState(() => _error = 'حدث خطأ في تحميل الاختبارات');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _navigateToTest(Map<String, dynamic> test) {
    final type = test['event_type']?.toString() ?? '';
    String testType;
    String testId;
    
    switch (type) {
      case 'phase_test':
        testType = 'phase_test';
        testId = test['phase_id']?.toString() ?? '';
        break;
      case 'level_test':
        testType = 'level_test';
        testId = test['level_id']?.toString() ?? '';
        break;
      case 'final_exam':
        testType = 'final_exam';
        testId = test['formation_id']?.toString() ?? '';
        break;
      case 'lesson_test':
        testType = 'lesson_test';
        testId = test['lesson_id']?.toString() ?? test['id']?.toString() ?? '';
        break;
      case 'training_test':
        // For individual mode training tests, use the sub-type
        final subType = test['type']?.toString() ?? 'phase_test';
        testType = subType;
        if (subType == 'lesson_test') {
          testId = test['lesson_id']?.toString() ?? test['id']?.toString() ?? '';
        } else if (subType == 'phase_test') {
          testId = test['phase_id']?.toString() ?? test['id']?.toString() ?? '';
        } else if (subType == 'level_test') {
          testId = test['level_id']?.toString() ?? test['id']?.toString() ?? '';
        } else if (subType == 'final_exam') {
          testId = test['formation_id']?.toString() ?? test['id']?.toString() ?? '';
        } else {
          testId = test['id']?.toString() ?? '';
        }
        break;
      default:
        return;
    }
    
    if (testId.isEmpty) {
      Get.snackbar('خطأ', 'معرف الاختبار غير متوفر');
      return;
    }
    
    final fId = test['formation_id']?.toString() ?? '';
    Get.toNamed(
      '/random-quiz/$testType/$testId',
      parameters: fId.isNotEmpty ? {'formation_id': fId} : {},
    );
  }

  @override
  Widget build(BuildContext context) {
    final formation = formationsController.selectedFormation.value;
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('الاختبارات'),
        centerTitle: true,
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            Text(_error!, style: TextStyle(color: Colors.grey.shade600)),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () {
                final formationId = Get.parameters['id'] ?? '';
                if (formationId.isNotEmpty) _loadTests(formationId);
              },
              child: const Text('إعادة المحاولة'),
            ),
          ],
        ),
      );
    }

    if (_tests.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.quiz_outlined, size: 64, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            Text(
              'لا توجد اختبارات متاحة',
              style: TextStyle(fontSize: 18, color: Colors.grey.shade600),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _tests.length,
      itemBuilder: (context, index) => _buildTestCard(_tests[index]),
    );
  }

  Widget _buildTestCard(Map<String, dynamic> test) {
    final eventType = test['event_type']?.toString() ?? '';
    final subType   = test['type']?.toString() ?? eventType;
    final title = test['title']?.toString() ?? '';
    final dateStr = test['date']?.toString() ?? '';
    final isCompleted = test['is_completed'] == true || test['is_completed'] == 1;
    final passed = test['passed'] == true || test['passed'] == 1;
    final isIndividuals = test['is_individuals'] == true;
    final statusRaw = test['status_raw']?.toString() ?? '';
    final scoreValue = test['score'];
    final score = scoreValue != null
        ? (scoreValue is String ? double.tryParse(scoreValue) : (scoreValue as num?)?.toDouble())
        : null;

    DateTime? date;
    if (!isIndividuals) {
      try { date = DateTime.parse(dateStr); } catch (_) {}
    }

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final testDate = date != null ? DateTime(date.year, date.month, date.day) : null;

    // Determine status
    String statusText;
    Color statusColor;
    IconData statusIcon;

    if (isCompleted) {
      if (passed) {
        statusText = score != null ? 'ناجح ${score.toStringAsFixed(0)}%' : 'ناجح ✓';
        statusColor = AppTheme.success;
        statusIcon = Icons.check_circle;
      } else {
        statusText = score != null ? 'راسب ${score.toStringAsFixed(0)}%' : 'راسب';
        statusColor = Colors.red;
        statusIcon = Icons.cancel;
      }
    } else if (isIndividuals) {
      // Individual formations: no dates, show availability status
      if (statusRaw == 'locked') {
        statusText = 'مقفل';
        statusColor = Colors.grey.shade500;
        statusIcon = Icons.lock_outline;
      } else {
        statusText = 'متاح للأداء';
        statusColor = AppTheme.primaryColor;
        statusIcon = Icons.play_circle_outline;
      }
    } else if (testDate != null && testDate.isBefore(today)) {
      statusText = 'فات الموعد';
      statusColor = Colors.red;
      statusIcon = Icons.warning;
    } else if (testDate != null && testDate.isAtSameMomentAs(today)) {
      statusText = 'اليوم';
      statusColor = Colors.amber.shade700;
      statusIcon = Icons.today;
    } else {
      statusText = 'قادم';
      statusColor = AppTheme.primaryColor;
      statusIcon = Icons.schedule;
    }

    // Test type info — use subType for training_test entries
    final displayType = eventType == 'training_test' ? subType : eventType;
    IconData typeIcon;
    String typeLabel;
    Color typeColor;

    switch (displayType) {
      case 'phase_test':
        typeIcon = Icons.assignment;
        typeLabel = 'اختبار المرحلة';
        typeColor = Colors.orange;
        break;
      case 'level_test':
        typeIcon = Icons.workspace_premium;
        typeLabel = 'اختبار المستوى';
        typeColor = Colors.amber.shade700;
        break;
      case 'final_exam':
      case 'final_test':
        typeIcon = Icons.emoji_events;
        typeLabel = 'الامتحان النهائي';
        typeColor = Colors.green;
        break;
      case 'lesson_test':
        typeIcon = Icons.quiz;
        typeLabel = 'اختبار الدرس';
        typeColor = Colors.teal;
        break;
      default:
        typeIcon = Icons.quiz;
        typeLabel = 'اختبار';
        typeColor = AppTheme.primaryColor;
    }

    final isLocked = isIndividuals && statusRaw == 'locked' && !isCompleted;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isCompleted
              ? (passed ? AppTheme.success.withOpacity(0.3) : Colors.red.withOpacity(0.2))
              : Colors.grey.shade200,
          width: 1,
        ),
      ),
      child: InkWell(
        onTap: isLocked ? null : () => _navigateToTest(test),
        borderRadius: BorderRadius.circular(16),
        child: Opacity(
          opacity: isLocked ? 0.55 : 1.0,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header row
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: typeColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(typeIcon, color: typeColor, size: 24),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            typeLabel,
                            style: TextStyle(
                              color: typeColor,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Status badge
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: statusColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(statusIcon, size: 14, color: statusColor),
                          const SizedBox(width: 4),
                          Text(
                            statusText,
                            style: TextStyle(
                              color: statusColor,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                // Date row — only for calendar-based formations
                if (date != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.calendar_today, size: 16, color: Colors.grey.shade600),
                        const SizedBox(width: 8),
                        Text(
                          DateFormat('EEEE d MMMM yyyy', 'ar').format(date),
                          style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
                        ),
                        const Spacer(),
                        Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey.shade400),
                      ],
                    ),
                  ),
                ],

                // For individual formations: show "ابدأ الاختبار" action hint when available
                if (isIndividuals && !isLocked && !isCompleted) ...[
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton.icon(
                        onPressed: () => _navigateToTest(test),
                        icon: const Icon(Icons.play_arrow, size: 16),
                        label: const Text('ابدأ الاختبار', style: TextStyle(fontSize: 13)),
                        style: TextButton.styleFrom(
                          foregroundColor: typeColor,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
