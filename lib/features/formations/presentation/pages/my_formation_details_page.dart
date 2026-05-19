import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/utils/session_navigation_helper.dart';
import '../../../../core/utils/hijri_date_converter.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../progress/presentation/controllers/progress_controller.dart';
import '../../../progress/domain/entities/progress_entities.dart';
import '../../../certificates/presentation/controllers/certificates_controller.dart';
import '../controllers/formations_controller.dart';

/// My Formation Details Page - Shows formation info for enrolled students
class MyFormationDetailsPage extends StatefulWidget {
  const MyFormationDetailsPage({super.key});

  @override
  State<MyFormationDetailsPage> createState() => _MyFormationDetailsPageState();
}

class _MyFormationDetailsPageState extends State<MyFormationDetailsPage> {
  late final FormationsController formationsController;
  late final ProgressController progressController;
  bool _hasError = false;
  List<Map<String, dynamic>> _tests = [];
  bool _testsLoading = true;
  // Phases for individuals type formations (ordered list of phases)
  List<Map<String, dynamic>> _phases = [];
  
  @override
  void initState() {
    super.initState();
    formationsController = Get.find<FormationsController>();
    progressController = Get.find<ProgressController>();
    
    final formationId = Get.parameters['id'];
    if (formationId == null || formationId.isEmpty) {
      _hasError = true;
    } else {
      _loadData(formationId);
    }
  }

  Future<void> _loadData(String formationId) async {
    // Wait for frame to avoid setState during build
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await formationsController.loadFormationDetails(formationId);
      await progressController.loadSessions(formationId);
      await progressController.loadCourses(formationId);
      await progressController.loadTodaySession(formationId);

      // Propagate formation type to progress controller
      final formation = formationsController.selectedFormation.value;
      final formationType = formation?.type.name ?? '';
      progressController.currentFormationType.value = formationType;

      final isIndividuals = formationType == 'individuals';
      if (!isIndividuals) {
        await _loadTests(formationId);
      } else {
        await _loadIndividualsData(formationId);
      }
    });
  }

  /// Load tests from calendar API
  Future<void> _loadTests(String formationId) async {
    try {
      final apiClient = ApiClient();
      
      // Load calendar events AND assessment history in parallel
      final calendarFuture = apiClient.get(ApiEndpoints.formationCalendar(formationId));
      final historyFuture = apiClient.get(ApiEndpoints.assessmentHistory);
      
      final responses = await Future.wait([calendarFuture, historyFuture]);
      final calendarResponse = responses[0];
      final historyResponse = responses[1];
      
      // Parse completed assessments history
      final completedAssessments = <String, Map<String, dynamic>>{};
      if (historyResponse.data != null && historyResponse.data['success'] == true) {
        final assessments = historyResponse.data['data']?['assessments'] as List<dynamic>? ?? [];
        for (final assessment in assessments) {
          final a = assessment as Map<String, dynamic>;
          // Only count assessments that belong to THIS formation to avoid cross-formation contamination
          if (a['status'] == 'completed' && a['formation_id']?.toString() == formationId) {
            final type = a['assessment_type']?.toString() ?? '';
            String key = '';
            if (type == 'phase_test' && a['phase_id'] != null) {
              key = 'phase_${a['phase_id']}';
            } else if (type == 'level_test' && a['level_id'] != null) {
              key = 'level_${a['level_id']}';
            } else if (type == 'final_exam' && a['formation_id'] != null) {
              key = 'final_${a['formation_id']}';
            } else if (type == 'lesson_test' && a['lesson_id'] != null) {
              key = 'lesson_${a['lesson_id']}';
            }
            if (key.isNotEmpty) {
              completedAssessments[key] = a;
            }
          }
        }
      }
      
      if (calendarResponse.data != null && calendarResponse.data['success'] == true) {
        final eventsData = calendarResponse.data['data']?['events'] as List<dynamic>? ?? [];
        
        // Filter only test events
        final testEvents = eventsData
            .where((e) {
              final type = e['event_type']?.toString() ?? '';
              return type == 'phase_test' || type == 'level_test' || type == 'final_exam' || type == 'lesson_test';
            })
            .map((e) => e as Map<String, dynamic>)
            .toList();
        
        // Group by unique test
        final uniqueTests = <String, Map<String, dynamic>>{};
        for (final test in testEvents) {
          final type = test['event_type']?.toString() ?? '';
          String key;
          if (type == 'phase_test') {
            key = 'phase_${test['phase_id']}';
          } else if (type == 'level_test') {
            key = 'level_${test['level_id']}';
          } else if (type == 'lesson_test') {
            key = 'lesson_${test['lesson_id'] ?? test['id']}';
          } else {
            key = 'final_${test['formation_id']}';
          }
          
          if (!uniqueTests.containsKey(key)) {
            final completedData = completedAssessments[key];
            if (completedData != null) {
              test['is_completed'] = true;
              test['passed'] = completedData['passed'] == true || completedData['passed'] == 1;
              test['score'] = completedData['score'];
            }
            uniqueTests[key] = test;
          }
        }
        
        if (mounted) {
          setState(() {
            _tests = uniqueTests.values.toList();
            _testsLoading = false;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _testsLoading = false);
      }
    }
  }

  /// Load phases + tests + history for 'individuals' type formations in parallel
  Future<void> _loadIndividualsData(String formationId) async {
    try {
      final apiClient = ApiClient();

      // Load phases, tests and assessment history in parallel
      final results = await Future.wait([
        apiClient.get(ApiEndpoints.formationPhases(formationId)),
        apiClient.get(ApiEndpoints.formationTests(formationId)),
        apiClient.get(ApiEndpoints.assessmentHistory),
      ], eagerError: false);

      final phasesResponse  = results[0];
      final testsResponse   = results[1];
      final historyResponse = results[2];

      // ── Parse phases ─────────────────────────────────────────────────────
      List<Map<String, dynamic>> phases = [];
      if (phasesResponse.data?['success'] == true) {
        final raw = phasesResponse.data['data']?['phases'] as List<dynamic>? ?? [];
        phases = raw
            .map((p) => Map<String, dynamic>.from(p as Map))
            .toList()
          ..sort((a, b) =>
              ((a['order_index'] as num?)?.toInt() ?? 0)
                  .compareTo((b['order_index'] as num?)?.toInt() ?? 0));
      }

      // ── Parse completed assessments ───────────────────────────────────────
      final completedAssessments = <String, Map<String, dynamic>>{};
      if (historyResponse.data?['success'] == true) {
        final assessments =
            historyResponse.data['data']?['assessments'] as List<dynamic>? ?? [];
        for (final a in assessments) {
          final m = a as Map<String, dynamic>;
          if (m['status'] == 'completed') {
            final type = m['assessment_type']?.toString() ?? '';
            String key = '';
            if (type == 'phase_test' && m['phase_id'] != null) {
              key = 'phase_${m['phase_id']}';
            } else if (type == 'level_test' && m['level_id'] != null) {
              key = 'level_${m['level_id']}';
            } else if (type == 'final_exam' && m['formation_id'] != null) {
              key = 'final_${m['formation_id']}';
            }
            if (key.isNotEmpty) completedAssessments[key] = m;
          }
        }
      }

      // ── Parse tests (phase_test, level_test, final_exam) ─────────────────
      List<Map<String, dynamic>> tests = [];
      if (testsResponse.data?['success'] == true) {
        final raw = testsResponse.data['data']?['tests'] as List<dynamic>? ?? [];
        tests = raw.map((t) {
          final test   = Map<String, dynamic>.from(t as Map);
          final rawType = test['type']?.toString() ?? '';
          final phaseId = test['phase_id']?.toString();
          final levelId = test['level_id']?.toString();

          // Determine completion from history
          String key = '';
          if (rawType == 'phase_test' && phaseId != null)  key = 'phase_$phaseId';
          if (rawType == 'level_test' && levelId != null)  key = 'level_$levelId';
          if ((rawType == 'final_exam' || rawType == 'final_test')) {
            key = 'final_$formationId';
          }

          final historyEntry = completedAssessments[key];
          final statusRaw    = test['status']?.toString() ?? 'locked';
          final isCompleted  = historyEntry != null ||
              statusRaw == 'passed' || statusRaw == 'failed';
          final passed       = historyEntry?['passed'] == true ||
              historyEntry?['passed'] == 1 || statusRaw == 'passed';
          final score        = historyEntry?['score'] ?? test['last_score'];

          final eventType = rawType == 'lesson_test' ? 'lesson_test' : 'training_test';
          return <String, dynamic>{
            'event_type'  : eventType,
            'type'        : rawType,
            'id'          : test['id']?.toString() ?? '',
            'title'       : test['title']?.toString() ?? '',
            'is_completed': isCompleted,
            'passed'      : passed,
            'status_raw'  : statusRaw,
            'score'       : score,
            'phase_id'    : phaseId,
            'level_id'    : levelId,
            'formation_id': test['formation_id']?.toString() ?? formationId,
            'question_count': test['question_count'] ?? test['questions_count'],
            'time_minutes'  : test['time_limit_minutes'] ?? test['time_minutes'],
          };
        }).toList();
      }

      if (mounted) {
        setState(() {
          _phases       = phases;
          _tests        = tests;
          _testsLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _testsLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Show error if no formation ID provided
    if (_hasError) {
      return Scaffold(
        appBar: AppBar(title: const Text('تفاصيل الدورة')),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error_outline, size: 64, color: Colors.grey.shade400),
              const SizedBox(height: 16),
              Text(
                'لم يتم تحديد الدورة',
                style: TextStyle(fontSize: 18, color: Colors.grey.shade600),
              ),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: () => Get.back(),
                child: const Text('العودة'),
              ),
            ],
          ),
        ),
      );
    }
    
    return Scaffold(
      body: Obx(() {
        final formation = formationsController.selectedFormation.value;
        if (formation == null || progressController.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }

        return CustomScrollView(
          slivers: [
            _buildAppBar(formation),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildProgressSection(),
                    const SizedBox(height: 24),
                    // Calendar section only for batches & sessions
                    if (formation.type.name != 'individuals') ...[
                      // الواجب المتأخر — delayed lessons shown BEFORE درس اليوم
                      _buildDelayedLessonsSection(),
                      // درس اليوم
                      _buildTodaySessionSection(),
                    ] else
                      _buildFreePaceSection(),
                    const SizedBox(height: 24),
                    _buildDescriptionSection(formation),
                    const SizedBox(height: 24),
                    if (formation.teacher.name.isNotEmpty)
                      _buildTeacherSection(formation),
                    if (formation.teacher.name.isNotEmpty)
                      const SizedBox(height: 24),
                    _buildPlanSection(),
                    const SizedBox(height: 24),
                    _buildQuickActions(),
                    const SizedBox(height: 100),
                  ],
                ),
              ),
            ),
          ],
        );
      }),
      bottomSheet: _buildBottomBar(),
    );
  }

  Widget _buildTeacherSection(formation) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 30,
            backgroundImage: (formation.teacher.avatar != null && formation.teacher.avatar!.isNotEmpty)
                ? CachedNetworkImageProvider(formation.teacher.avatar!)
                : null,
            child: (formation.teacher.avatar == null || formation.teacher.avatar!.isEmpty)
                ? Text(formation.teacher.name.isNotEmpty 
                    ? formation.teacher.name[0] 
                    : '')
                : null,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  formation.teacher.name,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (formation.teacher.bio != null)
                  Text(
                    formation.teacher.bio!,
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontSize: 13,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.amber.withOpacity(0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                const Icon(Icons.star, color: Colors.amber, size: 16),
                const SizedBox(width: 4),
                Text(
                  formation.teacher.rating.toStringAsFixed(1),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAppBar(formation) {
    return SliverAppBar(
      expandedHeight: 250,
      pinned: true,
      actions: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Image.asset(
            'assets/images/logo.png',
            height: 30,
            fit: BoxFit.contain,
          ),
        ),
      ],
      leading: Container(
        margin: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 8,
            ),
          ],
        ),
        child: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 18),
          onPressed: () => Get.back(),
        ),
      ),
      flexibleSpace: FlexibleSpaceBar(
        background: Stack(
          fit: StackFit.expand,
          children: [
            // Formation thumbnail image
            if (formation.thumbnail != null)
              CachedNetworkImage(
                imageUrl: formation.thumbnail!,
                fit: BoxFit.cover,
                placeholder: (_, __) => Container(
                  decoration: const BoxDecoration(
                    gradient: AppTheme.primaryGradient,
                  ),
                  child: const Center(child: CircularProgressIndicator(color: Colors.white)),
                ),
                errorWidget: (_, __, ___) => Container(
                  decoration: const BoxDecoration(
                    gradient: AppTheme.primaryGradient,
                  ),
                  child: const Icon(Icons.school, size: 60, color: Colors.white),
                ),
              )
            else
              Container(
                decoration: const BoxDecoration(
                  gradient: AppTheme.primaryGradient,
                ),
                child: const Icon(Icons.school, size: 60, color: Colors.white70),
              ),
            // Dark gradient overlay
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.black.withOpacity(0.7),
                  ],
                ),
              ),
            ),
            // Title and category overlay
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        formation.category,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      formation.title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressSection() {
    return Obx(() {
      final progress = progressController.courseProgress.value;
      final percentage = progressController.progressPercentage;
      final sessions = progressController.sessions;
      
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              AppTheme.primaryColor.withOpacity(0.1),
              AppTheme.secondaryColor.withOpacity(0.1),
            ],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.primaryColor.withOpacity(0.2)),
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'تقدمك',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${percentage.toStringAsFixed(0)}%',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Segmented progress bar - one segment per step
            if (sessions.isNotEmpty)
              _buildSegmentedProgressBar(sessions)
            else
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: LinearProgressIndicator(
                  value: percentage / 100,
                  minHeight: 12,
                  backgroundColor: Colors.grey.shade200,
                  valueColor: const AlwaysStoppedAnimation(AppTheme.primaryColor),
                ),
              ),
            const SizedBox(height: 12),
            // Legend for segments
            if (sessions.isNotEmpty)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildLegendItem(AppTheme.success, 'مكتملة'),
                  const SizedBox(width: 16),
                  _buildLegendItem(AppTheme.primaryColor, 'جارية'),
                  const SizedBox(width: 16),
                  _buildLegendItem(Colors.grey.shade300, 'متبقية'),
                ],
              ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _ProgressStat(
                  icon: Icons.check_circle,
                  value: '${progress?.completedSessions ?? 0}',
                  label: 'مكتملة',
                  color: AppTheme.success,
                ),
                _ProgressStat(
                  icon: Icons.pending_outlined,
                  value: '${(progress?.totalSessions ?? 0) - (progress?.completedSessions ?? 0)}',
                  label: 'متبقية',
                  color: Colors.orange,
                ),
                _ProgressStat(
                  icon: Icons.menu_book,
                  value: '${progressController.courses.length}',
                  label: 'فصول',
                  color: AppTheme.primaryColor,
                ),
              ],
            ),
          ],
        ),
      );
    });
  }

  /// Segmented progress bar - shows each step as a segment
  Widget _buildSegmentedProgressBar(List<Session> sessions) {
    final totalSteps = sessions.length;
    if (totalSteps == 0) return const SizedBox.shrink();
    
    return Column(
      children: [
        // Segmented bar
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Row(
            children: sessions.asMap().entries.map((entry) {
              final index = entry.key;
              final session = entry.value;
              final isFirst = index == 0;
              final isLast = index == totalSteps - 1;
              
              // Determine segment color based on status
              Color segmentColor;
              if (session.isCompleted) {
                segmentColor = AppTheme.success;
              } else if (session.status == SessionStatus.inProgress) {
                segmentColor = AppTheme.primaryColor;
              } else {
                segmentColor = Colors.grey.shade300;
              }
              
              return Expanded(
                child: Container(
                  height: 14,
                  margin: EdgeInsets.only(
                    left: isFirst ? 0 : 1,
                    right: isLast ? 0 : 1,
                  ),
                  decoration: BoxDecoration(
                    color: segmentColor,
                    borderRadius: BorderRadius.horizontal(
                      left: isFirst ? const Radius.circular(10) : Radius.zero,
                      right: isLast ? const Radius.circular(10) : Radius.zero,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 8),
        // Step indicators below bar
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '1',
              style: TextStyle(fontSize: 10, color: Colors.grey.shade600),
            ),
            if (totalSteps > 2)
              Text(
                '${(totalSteps / 2).ceil()}',
                style: TextStyle(fontSize: 10, color: Colors.grey.shade600),
              ),
            Text(
              '$totalSteps',
              style: TextStyle(fontSize: 10, color: Colors.grey.shade600),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildLegendItem(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: Colors.grey.shade600,
          ),
        ),
      ],
    );
  }

  /// Delayed lessons - الدروس المتأخرة
  /// Shows sessions whose scheduled date has passed and are NOT yet completed.
  Widget _buildDelayedLessonsSection() {
    return Obx(() {
      final now = DateTime.now();
      final delayed = progressController.sessions.where((s) {
        if (s.isCompleted) return false;
        if (s.scheduledDate == null) return false;
        // Past the scheduled date but not completed
        return s.scheduledDate!.isBefore(DateTime(now.year, now.month, now.day));
      }).toList();

      if (delayed.isEmpty) return const SizedBox.shrink();

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with count badge
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.red.shade50,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.red.shade200),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.red.shade100,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(Icons.warning_amber_rounded,
                          color: Colors.red.shade700, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'الواجب المتأخر',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                              color: Colors.red.shade800,
                            ),
                          ),
                          Text(
                            '${delayed.length} ${delayed.length == 1 ? 'درس متأخر' : 'دروس متأخرة'}',
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.red.shade600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                // List of delayed sessions (max 3 shown)
                ...delayed.take(3).map((s) => InkWell(
                  onTap: () => SessionNavigationHelper.navigateToSession(
                    sessionId: s.id,
                    sessionType: s.type,
                  ),
                  child: Container(
                    margin: const EdgeInsets.only(top: 6),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.red.shade100),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.event_busy,
                            size: 16, color: Colors.red.shade400),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            s.title,
                            style: const TextStyle(
                                fontWeight: FontWeight.w600, fontSize: 13),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (s.scheduledDate != null)
                          Text(
                            HijriDateConverter.formatDualDate(s.scheduledDate!),
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.red.shade500,
                            ),
                          ),
                      ],
                    ),
                  ),
                )),
                if (delayed.length > 3)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      '+${delayed.length - 3} دروس إضافية متأخرة',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.red.shade500,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
        ],
      );
    });
  }

  Widget _buildTodaySessionSection() {
    return Obx(() {
      final session = progressController.todaySession.value;
      
      return GestureDetector(
        onTap: session != null 
            ? () => progressController.goToTodaysCourse()
            : null,
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: session != null 
                ? AppTheme.secondaryColor.withOpacity(0.1)
                : Colors.grey.shade100,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: session != null 
                  ? AppTheme.secondaryColor.withOpacity(0.3)
                  : Colors.grey.shade300,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: session != null ? AppTheme.secondaryColor : Colors.grey,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      session != null ? Icons.today : Icons.event_busy,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          session != null ? 'مقرر اليوم' : 'لا يوجد مقرر اليوم',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        Text(
                          HijriDateConverter.formatDualDateWithDay(DateTime.now()),
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (session != null)
                    Icon(
                      Icons.arrow_forward_ios,
                      size: 18,
                      color: AppTheme.secondaryColor,
                    ),
                ],
              ),
              if (session != null) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      _getSessionTypeIcon(session.type),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              session.title,
                              style: const TextStyle(fontWeight: FontWeight.w600),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (session.description != null)
                              Text(
                                session.description!,
                                style: TextStyle(
                                  color: Colors.grey.shade600,
                                  fontSize: 12,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                          ],
                        ),
                      ),
                      Column(
                        children: [
                          Icon(Icons.access_time, size: 14, color: Colors.grey.shade600),
                          Text(
                            '${session.durationMinutes} min',
                            style: TextStyle(
                              color: Colors.grey.shade600,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ] else ...[
                const SizedBox(height: 12),
                Text(
                  'تابع تقدمك بالوصول إلى المقررات المتاحة.',
                  style: TextStyle(color: Colors.grey.shade600),
                ),
              ],
            ],
          ),
        ),
      );
    });
  }

  /// Free-pace section for 'individuals' type formations
  /// Replaces the calendar-based "today's session" section
  Widget _buildFreePaceSection() {
    return Obx(() {
      final sessions = progressController.sessions;
      final completed = sessions.where((s) => s.isCompleted).length;
      final total = sessions.length;

      Session? nextSession;
      try {
        nextSession = sessions.firstWhere(
          (s) => s.status != SessionStatus.completed && s.status != SessionStatus.locked,
        );
      } catch (_) {}

      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              AppTheme.primaryColor.withOpacity(0.08),
              AppTheme.accentColor.withOpacity(0.08),
            ],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.primaryColor.withOpacity(0.2)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.auto_stories, color: Colors.white),
                ),
                const SizedBox(width: 16),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'تعلم بوتيرتك الخاصة',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      Text(
                        'لا يوجد جدول ثابت — تقدم متى تشاء',
                        style: TextStyle(color: Colors.grey, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (nextSession != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.primaryColor.withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.play_circle_fill,
                          color: AppTheme.primaryColor, size: 24),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('المقرر التالي',
                              style: TextStyle(fontSize: 11, color: Colors.grey)),
                          Text(
                            nextSession.title,
                            style: const TextStyle(
                                fontWeight: FontWeight.w600, fontSize: 14),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    if (total > 0)
                      Text(
                        '$completed/$total',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primaryColor,
                          fontSize: 13,
                        ),
                      ),
                    const SizedBox(width: 4),
                    const Icon(Icons.arrow_forward_ios,
                        size: 16, color: AppTheme.primaryColor),
                  ],
                ),
              ),
            ],
          ],
        ),
      );
    });
  }

  Widget _getSessionTypeIcon(String type) {

    IconData icon;
    Color color;
    switch (type) {
      case 'video':
        icon = Icons.play_circle_filled;
        color = AppTheme.primaryColor;
        break;
      case 'pdf':
        icon = Icons.picture_as_pdf;
        color = Colors.red;
        break;
      case 'audio':
        icon = Icons.audiotrack;
        color = Colors.purple;
        break;
      default:
        icon = Icons.article;
        color = Colors.orange;
    }
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(icon, color: color, size: 24),
    );
  }

  Widget _buildDescriptionSection(formation) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'حول هذه الدورة',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          formation.description,
          style: TextStyle(
            color: Colors.grey.shade700,
            height: 1.6,
          ),
        ),
      ],
    );
  }

  /// Build Plan Section - الخطة - Shows ordered list of all lessons AND tests
  Widget _buildPlanSection() {
    return Obx(() {
      final sessions = progressController.sessions;
      final isIndividuals =
          formationsController.selectedFormation.value?.type.name == 'individuals';

      if (sessions.isEmpty && _tests.isEmpty) {
        return const SizedBox.shrink();
      }

      // Individuals → phase-grouped curriculum (no dates, self-paced)
      if (isIndividuals) {
        return _buildIndividualsCurriculum(sessions);
      }

      // ── For batches/sessions: sort by scheduled date ──────────────────────
      final List<_PlanItem> planItems = [];
      for (final session in sessions) {
        planItems.add(_PlanItem(
          id: session.id,
          title: session.title,
          scheduledDate: session.scheduledDate,
          isTest: false,
          session: session,
        ));
      }
      for (final test in _tests) {
        DateTime? testDate;
        try {
          testDate = DateTime.parse(test['date'] ?? '');
        } catch (_) {}
        planItems.add(_PlanItem(
          id: test['id']?.toString() ?? '',
          title: test['title']?.toString() ?? '',
          scheduledDate: testDate,
          isTest: true,
          testType: test['event_type']?.toString(),
          test: test,
        ));
      }
      planItems.sort((a, b) {
        final dateA = a.scheduledDate ?? DateTime(2099);
        final dateB = b.scheduledDate ?? DateTime(2099);
        return dateA.compareTo(dateB);
      });

      final totalCount = planItems.length;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.list_alt, color: AppTheme.primaryColor, size: 22),
              const SizedBox(width: 8),
              const Text(
                'الخطة',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '$totalCount عنصر',
                  style: TextStyle(
                    color: AppTheme.primaryColor,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Unified list
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Column(
              children: planItems.asMap().entries.map((entry) {
                final index = entry.key;
                final item = entry.value;
                final isLast = index == planItems.length - 1;
                
                if (item.isTest) {
                  return _buildTestPlanItem(
                    test: item.test!,
                    index: index + 1,
                    isLast: isLast,
                  );
                } else {
                  // Get previous session for validation check
                  Session? previousSession;
                  if (index > 0) {
                    final prevItems = planItems.take(index).where((i) => !i.isTest);
                    if (prevItems.isNotEmpty) {
                      previousSession = prevItems.last.session;
                    }
                  }
                  
                  return _buildPlanItem(
                    session: item.session!,
                    index: index + 1,
                    isLast: isLast,
                    previousSession: previousSession,
                    onTap: () => SessionNavigationHelper.navigateToSession(
                      sessionId: item.session!.id,
                      sessionType: item.session!.type,
                    ),
                  );
                }
              }).toList(),
            ),
          ),
        ],
      );
    });
  }

  /// Phase-grouped curriculum for 'individuals' type formations (self-paced, no dates)
  Widget _buildIndividualsCurriculum(List<Session> sessions) {
    // Group sessions by phaseId
    final Map<String, List<Session>> sessionsByPhase = {};
    for (final session in sessions) {
      final phaseId = session.phaseId ?? '';
      sessionsByPhase.putIfAbsent(phaseId, () => []).add(session);
    }

    // Group tests by type
    final Map<String, Map<String, dynamic>> phaseTestByPhaseId = {};
    final List<Map<String, dynamic>> levelTests = [];
    final List<Map<String, dynamic>> finalExams = [];
    for (final test in _tests) {
      final rawType = test['type']?.toString() ?? '';
      final phaseId = test['phase_id']?.toString() ?? '';
      if (rawType == 'phase_test' && phaseId.isNotEmpty) {
        phaseTestByPhaseId[phaseId] = test;
      } else if (rawType == 'level_test') {
        levelTests.add(test);
      } else if (rawType == 'final_exam' || rawType == 'final_test') {
        finalExams.add(test);
      }
    }

    final int totalItems = sessions.length + _tests.length;
    final List<Widget> phaseWidgets = [];
    int sessionIndex = 0;
    Session? lastSessionOfPreviousPhase; // cross-phase sequential lock

    for (int p = 0; p < _phases.length; p++) {
      final phase = _phases[p];
      final phaseId = phase['id']?.toString() ?? '';
      final phaseSessions = sessionsByPhase[phaseId] ?? [];
      final phaseTest = phaseTestByPhaseId[phaseId];

      phaseWidgets.add(
        _buildPhaseCard(
          phase, p + 1, phaseSessions, phaseTest, sessionIndex,
          entrySession: lastSessionOfPreviousPhase,
        ),
      );
      phaseWidgets.add(const SizedBox(height: 12));
      sessionIndex += phaseSessions.length;
      // The entry session for the next phase is the last session of this phase
      if (phaseSessions.isNotEmpty) {
        lastSessionOfPreviousPhase = phaseSessions.last;
      }
    }

    // Sessions not linked to any known phase (fallback)
    final knownPhaseIds = _phases.map((p) => p['id']?.toString() ?? '').toSet();
    final orphanSessions = sessions
        .where((s) => !knownPhaseIds.contains(s.phaseId ?? ''))
        .toList();
    if (orphanSessions.isNotEmpty) {
      phaseWidgets.add(
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Column(
            children: orphanSessions.asMap().entries.map((e) {
              final i = e.key;
              final session = e.value;
              final prev = i > 0 ? orphanSessions[i - 1] : null;
              return _buildPlanItem(
                session: session,
                index: sessionIndex + i + 1,
                isLast: i == orphanSessions.length - 1,
                previousSession: prev,
                onTap: () => SessionNavigationHelper.navigateToSession(
                  sessionId: session.id,
                  sessionType: session.type,
                ),
              );
            }).toList(),
          ),
        ),
      );
      phaseWidgets.add(const SizedBox(height: 12));
    }

    // Level tests + final exam cards at the bottom
    final endTests = [...levelTests, ...finalExams];
    if (endTests.isNotEmpty) {
      phaseWidgets.add(
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Column(
            children: endTests.asMap().entries.map((e) {
              return _buildTestPlanItem(
                test: e.value,
                index: sessions.length + e.key + 1,
                isLast: e.key == endTests.length - 1,
              );
            }).toList(),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.list_alt, color: AppTheme.primaryColor, size: 22),
            const SizedBox(width: 8),
            const Text(
              'الخطة',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '$totalItems عنصر',
                style: const TextStyle(
                  color: AppTheme.primaryColor,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        ...phaseWidgets,
      ],
    );
  }

  /// Single phase card: header + sessions + phase test
  /// [entrySession] is the last session of the previous phase (for cross-phase locking)
  Widget _buildPhaseCard(
    Map<String, dynamic> phase,
    int phaseNumber,
    List<Session> phaseSessions,
    Map<String, dynamic>? phaseTest,
    int startIndex, {
    Session? entrySession,
  }) {
    final phaseTitle = phase['title']?.toString() ?? 'المرحلة $phaseNumber';
    final allSessionsDone =
        phaseSessions.isNotEmpty && phaseSessions.every((s) => s.isCompleted);
    final phaseTestDone = phaseTest != null && phaseTest['is_completed'] == true;
    final phaseComplete = allSessionsDone && (phaseTest == null || phaseTestDone);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: phaseComplete
              ? AppTheme.success.withValues(alpha: 0.4)
              : Colors.grey.shade200,
        ),
      ),
      child: Column(
        children: [
          // ── Phase header ─────────────────────────────────────────────────
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: phaseComplete
                  ? AppTheme.success.withValues(alpha: 0.06)
                  : AppTheme.primaryColor.withValues(alpha: 0.06),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(12),
                topRight: Radius.circular(12),
              ),
              border: Border(
                bottom: BorderSide(color: Colors.grey.shade100),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: phaseComplete ? AppTheme.success : AppTheme.primaryColor,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: phaseComplete
                        ? const Icon(Icons.check, color: Colors.white, size: 18)
                        : Text(
                            '$phaseNumber',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        phaseTitle,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      Text(
                        '${phaseSessions.length} درس'
                        '${phaseTest != null ? ' • اختبار' : ''}',
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  phaseComplete ? Icons.check_circle : Icons.radio_button_unchecked,
                  color: phaseComplete ? AppTheme.success : Colors.grey.shade400,
                  size: 20,
                ),
              ],
            ),
          ),
          // ── Sessions ─────────────────────────────────────────────────────
          ...phaseSessions.asMap().entries.map((e) {
            final i = e.key;
            final session = e.value;
            // First session of this phase uses the last session of the previous phase
            final prev = i > 0 ? phaseSessions[i - 1] : entrySession;
            final isLastItem = i == phaseSessions.length - 1 && phaseTest == null;
            return _buildPlanItem(
              session: session,
              index: startIndex + i + 1,
              isLast: isLastItem,
              previousSession: prev,
              onTap: () => SessionNavigationHelper.navigateToSession(
                sessionId: session.id,
                sessionType: session.type,
              ),
            );
          }),
          // ── Phase test ───────────────────────────────────────────────────
          if (phaseTest != null)
            _buildTestPlanItem(
              test: phaseTest,
              index: startIndex + phaseSessions.length + 1,
              isLast: true,
            ),
        ],
      ),
    );
  }

  /// Build test item in the plan list
  Widget _buildTestPlanItem({
    required Map<String, dynamic> test,
    required int index,
    required bool isLast,
  }) {
    final type = test['event_type']?.toString() ?? '';
    final title = test['title']?.toString() ?? '';
    final isCompleted = test['is_completed'] == true;
    final passed = test['passed'] == true;

    DateTime? date;
    try {
      date = DateTime.parse(test['date'] ?? '');
    } catch (_) {}

    // For training_test, use the 'type' sub-field for styling;
    // for calendar tests use 'event_type' directly
    final styleType = type == 'training_test'
        ? (test['type']?.toString() ?? '')
        : type;

    // Test type styling
    IconData typeIcon;
    Color typeColor;
    String typeLabel;

    switch (styleType) {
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
        typeColor = AppTheme.warning;
    }
    
    return InkWell(
      onTap: () => _navigateToTest(test),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: typeColor.withOpacity(0.05),
          border: isLast ? null : Border(
            bottom: BorderSide(color: Colors.grey.shade200),
          ),
        ),
        child: Row(
          children: [
            // Status indicator
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: isCompleted 
                    ? (passed ? AppTheme.success : Colors.red)
                    : typeColor.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: isCompleted
                    ? Icon(
                        passed ? Icons.check : Icons.close,
                        color: Colors.white,
                        size: 18,
                      )
                    : Icon(typeIcon, color: typeColor, size: 16),
              ),
            ),
            const SizedBox(width: 12),
            // Test type icon
            Icon(typeIcon, color: typeColor, size: 20),
            const SizedBox(width: 12),
            // Test info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: Colors.black87,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: typeColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          typeLabel,
                          style: TextStyle(
                            color: typeColor,
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (date != null) ...[
                        const SizedBox(width: 8),
                        Icon(Icons.calendar_today, size: 12, color: Colors.grey.shade500),
                        const SizedBox(width: 4),
                        Text(
                          '${date.day}/${date.month}',
                          style: TextStyle(
                            color: Colors.grey.shade500,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            // Score badge for completed tests
            if (isCompleted && test['score'] != null) ...[
              Builder(builder: (_) {
                final scoreVal = test['score'];
                final scoreNum = (scoreVal is String)
                    ? (double.tryParse(scoreVal) ?? 0)
                    : (scoreVal is num ? scoreVal.toDouble() : 0.0);
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: scoreNum >= 60
                        ? Colors.green.shade50
                        : Colors.orange.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: scoreNum >= 60
                          ? Colors.green.shade300
                          : Colors.orange.shade300,
                    ),
                  ),
                  child: Text(
                    '${scoreNum.toStringAsFixed(0)}%',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: scoreNum >= 60
                          ? Colors.green.shade700
                          : Colors.orange.shade700,
                    ),
                  ),
                );
              }),
              const SizedBox(width: 8),
            ],
            // Arrow
            Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey.shade400),
          ],
        ),
      ),
    );
  }

  /// Navigate to test
  void _navigateToTest(Map<String, dynamic> test) {
    // Prefer formation_id from the test data itself; fall back to route parameter
    final formationId = test['formation_id']?.toString().isNotEmpty == true
        ? test['formation_id']!.toString()
        : (Get.parameters['id'] ?? '');
    final eventType = test['event_type']?.toString() ?? '';
    final subType   = test['type']?.toString() ?? '';
    final statusRaw = test['status_raw']?.toString() ?? '';

    // Blocked if locked
    if (statusRaw == 'locked' && test['is_completed'] != true) {
      Get.snackbar('مقفل', 'أكمل المقررات السابقة أولاً');
      return;
    }

    // lesson_test → random-quiz/lesson_test/<lessonId>
    if (eventType == 'lesson_test') {
      final lessonId = test['lesson_id']?.toString()
          ?? test['id']?.toString() ?? '';
      if (lessonId.isEmpty) { Get.snackbar('خطأ', 'معرف الدرس غير متوفر'); return; }
      Get.toNamed('/random-quiz/lesson_test/$lessonId',
          parameters: {'formation_id': formationId});
      return;
    }

    // Training tests (individuals: phase_test, level_test, final_exam)
    if (eventType == 'training_test') {
      String quizType = subType;
      String testId;
      if (subType == 'phase_test') {
        testId = test['phase_id']?.toString() ?? test['id']?.toString() ?? '';
      } else if (subType == 'level_test') {
        testId = test['level_id']?.toString() ?? test['id']?.toString() ?? '';
      } else if (subType == 'final_exam' || subType == 'final_test') {
        quizType = 'final_exam';
        testId = test['formation_id']?.toString() ?? test['id']?.toString() ?? '';
      } else {
        testId = test['id']?.toString() ?? '';
      }
      if (testId.isEmpty) { Get.snackbar('خطأ', 'معرف الاختبار غير متوفر'); return; }
      Get.toNamed('/random-quiz/$quizType/$testId',
          parameters: {'formation_id': formationId});
      return;
    }

    // Calendar-based tests (batches / sessions type)
    String testType;
    String testId;

    switch (eventType) {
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
      default:
        return;
    }

    if (testId.isEmpty) {
      Get.snackbar('خطأ', 'معرف الاختبار غير متوفر');
      return;
    }

    Get.toNamed('/random-quiz/$testType/$testId',
        parameters: {'formation_id': formationId});
  }

  Widget _buildPlanItem({
    required Session session,
    required int index,
    required bool isLast,
    required VoidCallback onTap,
    Session? previousSession,
  }) {
    final isCompleted = session.isCompleted;
    // Locked if the API says locked OR if the previous session is not yet completed
    final isLocked = session.status == SessionStatus.locked ||
        (previousSession != null && !previousSession.isCompleted);

    
    // Get icon based on session type
    IconData typeIcon;
    Color typeColor;
    switch (session.type) {
      case 'video':
        typeIcon = Icons.play_circle_outline;
        typeColor = Colors.blue;
        break;
      case 'pdf':
        typeIcon = Icons.picture_as_pdf;
        typeColor = Colors.red;
        break;
      case 'audio':
        typeIcon = Icons.headphones;
        typeColor = Colors.purple;
        break;
      case 'exercise':
      case 'quiz':
        typeIcon = Icons.quiz_outlined;
        typeColor = Colors.orange;
        break;
      default:
        typeIcon = Icons.menu_book;
        typeColor = AppTheme.primaryColor;
    }
    
    return InkWell(
      onTap: isLocked
          ? () => Get.snackbar(
                'مقفل',
                'يجب إتمام الدرس السابق أولاً',
                snackPosition: SnackPosition.BOTTOM,
                duration: const Duration(seconds: 2),
              )
          : onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          border: isLast ? null : Border(
            bottom: BorderSide(color: Colors.grey.shade200),
          ),
        ),
        child: Row(
          children: [
            // Index/Status indicator
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: isCompleted 
                    ? AppTheme.success 
                    : isLocked 
                        ? Colors.grey.shade300
                        : typeColor.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: isCompleted
                    ? const Icon(Icons.check, color: Colors.white, size: 18)
                    : isLocked
                        ? const Icon(Icons.lock, color: Colors.grey, size: 16)
                        : Text(
                            '$index',
                            style: TextStyle(
                              color: typeColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
              ),
            ),
            const SizedBox(width: 12),
            // Session type icon
            Icon(typeIcon, color: isLocked ? Colors.grey : typeColor, size: 20),
            const SizedBox(width: 12),
            // Session info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    session.title,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: isLocked ? Colors.grey : Colors.black87,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      if (session.scheduledDate != null) ...[
                        Icon(Icons.calendar_today, size: 12, color: Colors.grey.shade500),
                        const SizedBox(width: 4),
                        Text(
                          HijriDateConverter.formatDualDate(session.scheduledDate!),
                          style: TextStyle(
                            color: Colors.grey.shade500,
                            fontSize: 11,
                          ),
                        ),
                      ] else ...[
                        Icon(Icons.access_time, size: 12, color: Colors.grey.shade500),
                        const SizedBox(width: 4),
                        Text(
                          '${session.durationMinutes} دقيقة',
                          style: TextStyle(
                            color: Colors.grey.shade500,
                            fontSize: 11,
                          ),
                        ),
                      ], // if-else
                    ], // Row children
                  ), // Row
                ], // Column children
              ), // Column
            ), // Expanded
            // Quiz score badge for completed sessions
            if (isCompleted && session.quizScore != null) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: session.quizScore! >= 60
                      ? Colors.green.shade50
                      : Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: session.quizScore! >= 60
                        ? Colors.green.shade300
                        : Colors.orange.shade300,
                  ),
                ),
                child: Text(
                  '${session.quizScore!.toStringAsFixed(0)}%',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: session.quizScore! >= 60
                        ? Colors.green.shade700
                        : Colors.orange.shade700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
            ],
            // Arrow
            if (!isLocked)
              Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey.shade400),
          ],
        ),
      ),
    );
  }

  Widget _buildCoursesSection() {
    return Obx(() {
      if (progressController.courses.isEmpty) {
        return const SizedBox.shrink();
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'محتوى البرنامج',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              TextButton(
                onPressed: () => Get.toNamed(
                  AppRoutes.sessions.replaceFirst(':formationId', progressController.currentFormationId.value),
                ),
                child: const Text('عرض الكل'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Levels (using courses as levels)
          ...progressController.courses.map((course) => _ExpandableLevelSection(
            level: course,
            sessions: progressController.sessions
                .where((s) => s.courseId == course.id)
                .toList(),
            onSessionTap: (sessionId, sessionType) => 
              SessionNavigationHelper.navigateToSession(
                sessionId: sessionId,
                sessionType: sessionType,
              ),
          )),
        ],
      );
    });
  }

  Widget _buildQuickActions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'إجراءات سريعة',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _ActionCard(
                icon: Icons.play_arrow,
                label: 'استئناف',
                color: AppTheme.primaryColor,
                onTap: progressController.resumeLastSession,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _ActionCard(
                icon: Icons.workspace_premium,
                label: 'طلب شهادة',
                color: AppTheme.secondaryColor,
                onTap: () async {
                  final formationId = progressController.currentFormationId.value;
                  if (formationId.isEmpty) {
                    Get.snackbar('خطأ', 'لم يتم تحديد الدورة');
                    return;
                  }
                  // Get or create CertificatesController
                  final certificatesController = Get.find<CertificatesController>();
                  await certificatesController.requestCertificate(formationId);
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildBottomBar() {
    return Obx(() {
      final session   = progressController.todaySession.value;
      final formation = formationsController.selectedFormation.value;
      final isIndividuals = formation?.type.name == 'individuals';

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
          child: Row(
            children: [
              // Bouton التقويم — masqué pour les formations individuelles
              if (!isIndividuals) ...[
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => Get.toNamed(
                      AppRoutes.formationCalendar.replaceFirst(':id', progressController.currentFormationId.value),
                    ),
                    icon: const Icon(Icons.calendar_month),
                    label: const Text('التقويم'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: isIndividuals
                      // For individuals: always use resumeLastSession (no today's session)
                      ? progressController.resumeLastSession
                      : (session != null
                          ? progressController.goToTodaysCourse
                          : progressController.resumeLastSession),
                  icon: Icon(isIndividuals
                      ? Icons.play_arrow
                      : (session != null ? Icons.today : Icons.play_arrow)),
                  label: Text(isIndividuals
                      ? 'متابعة'
                      : (session != null ? 'مقرر اليوم' : 'متابعة')),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    });
  }
}

class _ProgressStat extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color color;

  const _ProgressStat({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: color, size: 24),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 18,
            color: color,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            color: Colors.grey.shade600,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}

class _CourseCard extends StatelessWidget {
  final dynamic course;
  final VoidCallback? onTap;

  const _CourseCard({required this.course, this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: course.isCompleted 
                ? AppTheme.success.withOpacity(0.3) 
                : Colors.grey.shade200,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 8,
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: course.isCompleted 
                    ? AppTheme.success.withOpacity(0.1) 
                    : AppTheme.primaryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Center(
                child: course.isCompleted
                    ? const Icon(Icons.check_circle, color: AppTheme.success)
                    : Text(
                        '${course.orderIndex}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primaryColor,
                        ),
                      ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    course.title,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${course.completedSessions}/${course.totalSessions} مقررات',
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            CircularProgressIndicator(
              value: course.progressPercentage / 100,
              strokeWidth: 4,
              backgroundColor: Colors.grey.shade200,
              valueColor: AlwaysStoppedAnimation(
                course.isCompleted ? AppTheme.success : AppTheme.primaryColor,
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              Icons.arrow_forward_ios,
              size: 16,
              color: Colors.grey.shade400,
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ActionCard({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 20),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ===== EXPANDABLE LEVEL SECTION =====
class _ExpandableLevelSection extends StatefulWidget {
  final dynamic level;
  final List<Session> sessions;
  final Function(String sessionId, String sessionType) onSessionTap;

  const _ExpandableLevelSection({
    required this.level,
    required this.sessions,
    required this.onSessionTap,
  });

  @override
  State<_ExpandableLevelSection> createState() => _ExpandableLevelSectionState();
}

class _ExpandableLevelSectionState extends State<_ExpandableLevelSection> {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    final isCompleted = widget.level.isCompleted;
    
    // Group sessions by phaseId
    final Map<String?, List<Session>> phaseGroups = {};
    for (var session in widget.sessions) {
      final key = session.phaseId ?? 'default';
      phaseGroups.putIfAbsent(key, () => []).add(session);
    }
    
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isCompleted ? AppTheme.success.withOpacity(0.3) : Colors.grey.shade200,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 8,
          ),
        ],
      ),
      child: Column(
        children: [
          // Level header (expandable)
          InkWell(
            onTap: () => setState(() => _isExpanded = !_isExpanded),
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: isCompleted 
                            ? [AppTheme.success.withOpacity(0.2), AppTheme.success.withOpacity(0.1)]
                            : [AppTheme.primaryColor.withOpacity(0.2), AppTheme.primaryColor.withOpacity(0.1)],
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Center(
                      child: isCompleted
                          ? const Icon(Icons.check_circle, color: AppTheme.success, size: 22)
                          : Text(
                              '${widget.level.orderIndex}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: AppTheme.primaryColor,
                                fontSize: 16,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'المستوى ${widget.level.orderIndex}',
                          style: TextStyle(
                            color: AppTheme.primaryColor,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          widget.level.title,
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${widget.sessions.length} مقرر',
                      style: TextStyle(color: Colors.grey.shade600, fontSize: 11),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    _isExpanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                    color: Colors.grey.shade500,
                  ),
                ],
              ),
            ),
          ),
          // Phases and sessions (when expanded)
          if (_isExpanded) ...[
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: phaseGroups.entries.map((entry) {
                  final phaseName = entry.key == 'default' 
                      ? 'المرحلة الرئيسية' 
                      : 'المرحلة ${phaseGroups.keys.toList().indexOf(entry.key) + 1}';
                  final phaseSessions = entry.value;
                  
                  return _PhaseSection(
                    phaseName: phaseName,
                    sessions: phaseSessions,
                    onSessionTap: widget.onSessionTap,
                  );
                }).toList(),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ===== PHASE SECTION =====
class _PhaseSection extends StatefulWidget {
  final String phaseName;
  final List<Session> sessions;
  final Function(String sessionId, String sessionType) onSessionTap;

  const _PhaseSection({
    required this.phaseName,
    required this.sessions,
    required this.onSessionTap,
  });

  @override
  State<_PhaseSection> createState() => _PhaseSectionState();
}

class _PhaseSectionState extends State<_PhaseSection> {
  bool _isExpanded = true;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          // Phase header
          InkWell(
            onTap: () => setState(() => _isExpanded = !_isExpanded),
            borderRadius: BorderRadius.circular(10),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AppTheme.secondaryColor.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Icon(
                      Icons.folder_outlined,
                      color: AppTheme.secondaryColor,
                      size: 16,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      widget.phaseName,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  Text(
                    '${widget.sessions.length}',
                    style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
                  ),
                  const SizedBox(width: 6),
                  Icon(
                    _isExpanded ? Icons.expand_less : Icons.expand_more,
                    size: 18,
                    color: Colors.grey.shade500,
                  ),
                ],
              ),
            ),
          ),
          // Session links
          if (_isExpanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
              child: Column(
                children: widget.sessions.map((session) => InkWell(
                  onTap: () => widget.onSessionTap(session.id, session.type),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: [
                        Icon(
                          session.isCompleted 
                              ? Icons.check_circle 
                              : Icons.radio_button_unchecked,
                          size: 16,
                          color: session.isCompleted 
                              ? AppTheme.success 
                              : Colors.grey.shade400,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            session.title,
                            style: TextStyle(
                              fontSize: 13,
                              color: session.isCompleted 
                                  ? Colors.grey.shade600 
                                  : Colors.black87,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.arrow_forward_ios,
                          size: 12,
                          color: Colors.grey.shade400,
                        ),
                      ],
                    ),
                  ),
                )).toList(),
              ),
            ),
        ],
      ),
    );
  }
}

/// Helper class for unified plan items (sessions + tests)
class _PlanItem {
  final String id;
  final String title;
  final DateTime? scheduledDate;
  final bool isTest;
  final String? testType;
  final Session? session;
  final Map<String, dynamic>? test;

  _PlanItem({
    required this.id,
    required this.title,
    this.scheduledDate,
    required this.isTest,
    this.testType,
    this.session,
    this.test,
  });
}
