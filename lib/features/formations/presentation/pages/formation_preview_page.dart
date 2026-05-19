import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../controllers/formations_controller.dart';

/// Formation Preview Page - Shows sessions/tests for NON-enrolled visitors
/// Similar to MyFormationDetailsPage but without progress tracking
class FormationPreviewPage extends StatefulWidget {
  const FormationPreviewPage({super.key});

  @override
  State<FormationPreviewPage> createState() => _FormationPreviewPageState();
}

class _FormationPreviewPageState extends State<FormationPreviewPage> {
  late final FormationsController formationsController;
  final ApiClient apiClient = ApiClient();
  
  List<Map<String, dynamic>> _calendarEvents = [];
  bool _isLoadingCalendar = false;
  
  @override
  void initState() {
    super.initState();
    formationsController = Get.find<FormationsController>();
    
    final formationId = Get.parameters['id'] ?? '';
    _loadData(formationId);
  }

  Future<void> _loadData(String formationId) async {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await formationsController.loadFormationDetails(formationId);
      // Use public endpoints that don't require authentication
      await formationsController.loadPublicPreviewData(formationId);
      // Load calendar events (sessions + tests)
      await _loadCalendarEvents(formationId);
    });
  }

  Future<void> _loadCalendarEvents(String formationId) async {
    setState(() => _isLoadingCalendar = true);
    try {
      final response = await apiClient.get(ApiEndpoints.formationCalendar(formationId));
      if (response.statusCode == 200 && response.data['success'] == true) {
        final events = response.data['data'] as List<dynamic>? ?? [];
        setState(() {
          _calendarEvents = events.map((e) => e as Map<String, dynamic>).toList();
          // Sort by date
          _calendarEvents.sort((a, b) {
            final dateA = DateTime.tryParse(a['date']?.toString() ?? '') ?? DateTime(2099);
            final dateB = DateTime.tryParse(b['date']?.toString() ?? '') ?? DateTime(2099);
            return dateA.compareTo(dateB);
          });
        });
      }
    } catch (e) {
      debugPrint('Error loading calendar: $e');
    } finally {
      setState(() => _isLoadingCalendar = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Obx(() {
        final formation = formationsController.selectedFormation.value;
        if (formation == null || formationsController.isLoading.value || formationsController.isLoadingPreview.value) {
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
                    _buildInfoBanner(),
                    const SizedBox(height: 24),
                    _buildDescriptionSection(formation),
                    const SizedBox(height: 24),
                    _buildChronologicalPlanSection(),
                    const SizedBox(height: 24),
                    _buildCoursesSection(),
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

  /// Chronological plan section (sessions + tests by date)
  Widget _buildChronologicalPlanSection() {
    if (_isLoadingCalendar) {
      return const Center(child: CircularProgressIndicator());
    }
    
    if (_calendarEvents.isEmpty) {
      return const SizedBox.shrink();
    }

    // Count sessions and tests
    int sessionsCount = 0;
    int testsCount = 0;
    for (final event in _calendarEvents) {
      final type = event['event_type']?.toString() ?? '';
      if (type == 'session') {
        sessionsCount++;
      } else {
        testsCount++;
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section Header
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.indigo.shade600, Colors.indigo.shade400],
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              const Icon(Icons.calendar_month, color: Colors.white, size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'الخطة الكرونولوجية',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      '$sessionsCount مقرر • $testsCount اختبار',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.white.withOpacity(0.8),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        // Events list
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey.shade200),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _calendarEvents.length,
              separatorBuilder: (_, __) => Divider(height: 1, color: Colors.grey.shade200),
              itemBuilder: (context, index) {
                final event = _calendarEvents[index];
                return _buildPlanEventItem(event, index == _calendarEvents.length - 1);
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPlanEventItem(Map<String, dynamic> event, bool isLast) {
    final type = event['event_type']?.toString() ?? 'session';
    final title = event['title']?.toString() ?? '';
    final dateStr = event['date']?.toString() ?? '';
    
    DateTime? date;
    try {
      date = DateTime.parse(dateStr);
    } catch (_) {}

    // Determine icon, color, and label based on type
    IconData icon;
    Color color;
    String typeLabel;
    
    switch (type) {
      case 'session':
        icon = Icons.play_circle_outline;
        color = AppTheme.primaryColor;
        typeLabel = 'مقرر';
        break;
      case 'lesson_test':
        icon = Icons.quiz;
        color = Colors.teal;
        typeLabel = 'اختبار الدرس';
        break;
      case 'phase_test':
        icon = Icons.quiz;
        color = Colors.orange;
        typeLabel = 'اختبار مرحلة';
        break;
      case 'level_test':
        icon = Icons.school;
        color = Colors.purple;
        typeLabel = 'اختبار مستوى';
        break;
      case 'final_exam':
        icon = Icons.workspace_premium;
        color = Colors.red;
        typeLabel = 'الامتحان النهائي';
        break;
      default:
        icon = Icons.event;
        color = Colors.grey;
        typeLabel = 'حدث';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          // Type indicator
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 12),
          // Content
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    color: Colors.black87,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        typeLabel,
                        style: TextStyle(
                          color: color,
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
                        '${date.day}/${date.month}/${date.year}',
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
        ],
      ),
    );
  }


  Widget _buildAppBar(formation) {
    return SliverAppBar(
      expandedHeight: 200,
      pinned: true,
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
            if (formation.thumbnail != null && formation.thumbnail.isNotEmpty)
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
                        fontSize: 22,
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

  /// Info banner for non-enrolled visitors
  Widget _buildInfoBanner() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.amber.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.amber.shade200),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline, color: Colors.amber.shade700, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'معاينة المحتوى',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.amber.shade900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'سجّل في هذه الدورة للوصول الكامل للمقررات والاختبارات',
                  style: TextStyle(
                    color: Colors.amber.shade800,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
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
        const SizedBox(height: 16),
        // Stats row
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _StatItem(
              icon: Icons.play_circle_outline,
              value: '${formation.sessionCount}',
              label: 'مقرر',
            ),
            _StatItem(
              icon: Icons.access_time,
              value: '${formation.durationHours}',
              label: 'ساعة',
            ),
            _StatItem(
              icon: Icons.workspace_premium_outlined,
              value: 'شهادة',
              label: 'متضمنة',
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildCoursesSection() {
    return Obx(() {
      if (formationsController.publicSessions.isEmpty) {
        return const SizedBox.shrink();
      }

      // Build hierarchical structure from flat sessions list
      // Sessions contain: level_id, level_name, phase_id, phase_name, lesson_name, course_id
      final sessions = formationsController.publicSessions;
      
      // Group by level → phase → lesson
      final hierarchy = _buildHierarchy(sessions);

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section Header
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: AppTheme.primaryGradient,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(Icons.menu_book, color: Colors.white, size: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'محتوى الدورة الكامل',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        '${sessions.length} مقرر',
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.white.withOpacity(0.8),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          // Levels list
          ...hierarchy.entries.map((levelEntry) => _buildLevelSection(levelEntry.key, levelEntry.value)),
        ],
      );
    });
  }

  /// Build hierarchy from flat sessions
  Map<String, Map<String, Map<String, List<Map<String, dynamic>>>>> _buildHierarchy(
      List<Map<String, dynamic>> sessions) {
    final hierarchy = <String, Map<String, Map<String, List<Map<String, dynamic>>>>>{};

    for (final session in sessions) {
      final levelName = session['level_name'] ?? 'مستوى';
      final phaseName = session['phase_name'] ?? 'مرحلة';
      final lessonName = session['lesson_name'] ?? 'درس';

      hierarchy.putIfAbsent(levelName, () => {});
      hierarchy[levelName]!.putIfAbsent(phaseName, () => {});
      hierarchy[levelName]![phaseName]!.putIfAbsent(lessonName, () => []);
      hierarchy[levelName]![phaseName]![lessonName]!.add(session);
    }

    return hierarchy;
  }

  /// Build Level Section (نيفو/مستوى)
  Widget _buildLevelSection(String levelName, Map<String, Map<String, List<Map<String, dynamic>>>> phases) {
    int totalSessions = 0;
    for (var phase in phases.values) {
      for (var lessons in phase.values) {
        totalSessions += lessons.length;
      }
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.primaryColor.withOpacity(0.3), width: 2),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryColor.withOpacity(0.1),
            blurRadius: 10,
          ),
        ],
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: true,
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          leading: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              gradient: AppTheme.primaryGradient,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.school, color: Colors.white, size: 24),
          ),
          title: Text(
            levelName,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: AppTheme.textPrimary,
            ),
          ),
          subtitle: Text(
            '${phases.length} مراحل • $totalSessions مقرر',
            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
          ),
          children: phases.entries.map((phaseEntry) => 
            _buildPhaseSection(phaseEntry.key, phaseEntry.value)).toList(),
        ),
      ),
    );
  }

  /// Build Phase Section (مرحلة/كتاب)
  Widget _buildPhaseSection(String phaseName, Map<String, List<Map<String, dynamic>>> lessons) {
    int totalSessions = 0;
    for (var l in lessons.values) {
      totalSessions += l.length;
    }

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.blue.shade100),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          leading: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: Colors.blue.shade400,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.book, color: Colors.white, size: 20),
          ),
          title: Text(
            phaseName,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
          subtitle: Text(
            '${lessons.length} دروس • $totalSessions مقرر',
            style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
          ),
          children: lessons.entries.map((lessonEntry) =>
            _buildLessonSection(lessonEntry.key, lessonEntry.value)).toList(),
        ),
      ),
    );
  }

  /// Build Lesson Section (درس)
  Widget _buildLessonSection(String lessonName, List<Map<String, dynamic>> sessions) {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
          leading: Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: Colors.orange.shade100,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Icon(Icons.article, color: Colors.orange.shade600, size: 18),
          ),
          title: Text(
            lessonName,
            style: const TextStyle(
              fontWeight: FontWeight.w500,
              fontSize: 13,
            ),
          ),
          subtitle: Text(
            '${sessions.length} مقرر',
            style: TextStyle(fontSize: 10, color: Colors.grey.shade600),
          ),
          children: sessions.map((session) => _PreviewSessionTile(session: session)).toList(),
        ),
      ),
    );
  }

  Widget _buildBottomBar() {
    return Obx(() {
      final formation = formationsController.selectedFormation.value;
      if (formation == null) return const SizedBox.shrink();

      // Check if user is already enrolled
      final isEnrolled = formationsController.isEnrolledIn(formation.id);

      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
              // Button الخطة (Plan)
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => Get.toNamed(
                    AppRoutes.formationPlan.replaceFirst(':id', formation.id),
                  ),
                  icon: const Icon(Icons.list_alt, size: 18),
                  label: const Text('الخطة'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.primaryColor,
                    side: BorderSide(color: AppTheme.primaryColor),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              // Button الجدول (Calendar)
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => Get.toNamed(
                    AppRoutes.formationCalendar.replaceFirst(':id', formation.id),
                  ),
                  icon: const Icon(Icons.calendar_today, size: 18),
                  label: const Text('التقويم'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.info,
                    side: BorderSide(color: AppTheme.info),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              // Button التسجيل (Enroll) - Takes more space
              Expanded(
                flex: 2,
                child: isEnrolled
                    ? Container(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        decoration: BoxDecoration(
                          color: Colors.green.shade50,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.green.shade200),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.check_circle, color: Colors.green.shade700, size: 18),
                            const SizedBox(width: 6),
                            Text(
                              'مسجل',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Colors.green.shade700,
                              ),
                            ),
                          ],
                        ),
                      )
                    : ElevatedButton.icon(
                        onPressed: formationsController.isEnrolling.value
                            ? null
                            : () => formationsController.enroll(formation.id),
                        icon: formationsController.isEnrolling.value
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.school, size: 18),
                        label: Text(
                          formationsController.isEnrolling.value 
                              ? 'جاري...' 
                              : 'التسجيل',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primaryColor,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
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

class _StatItem extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;

  const _StatItem({
    required this.icon,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: AppTheme.primaryColor, size: 28),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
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

/// Preview level section - shows sessions without progress
class _PreviewLevelSection extends StatefulWidget {
  final Map<String, dynamic> level;
  final List<Map<String, dynamic>> sessions;

  const _PreviewLevelSection({
    required this.level,
    required this.sessions,
  });

  @override
  State<_PreviewLevelSection> createState() => _PreviewLevelSectionState();
}

class _PreviewLevelSectionState extends State<_PreviewLevelSection> {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    final title = widget.level['title'] ?? widget.level['name'] ?? '';
    final orderIndex = widget.level['order_index'] ?? 1;
    final totalSessions = widget.level['total_sessions'] ?? widget.sessions.length;
    
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 8,
          ),
        ],
      ),
      child: Column(
        children: [
          // Header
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
                      color: AppTheme.primaryColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Center(
                      child: Text(
                        '$orderIndex',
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
                          title,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '$totalSessions مقررات',
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    _isExpanded ? Icons.expand_less : Icons.expand_more,
                    color: Colors.grey.shade600,
                  ),
                ],
              ),
            ),
          ),
          // Sessions list
          if (_isExpanded && widget.sessions.isNotEmpty)
            Container(
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(12)),
              ),
              child: Column(
                children: widget.sessions.map((session) => _PreviewSessionTile(
                  session: session,
                )).toList(),
              ),
            ),
        ],
      ),
    );
  }
}

class _PreviewSessionTile extends StatelessWidget {
  final Map<String, dynamic> session;

  const _PreviewSessionTile({required this.session});

  IconData get _sessionTypeIcon {
    final type = session['type'] as String? ?? 'session';
    switch (type) {
      case 'video':
        return Icons.play_circle_outline;
      case 'pdf':
        return Icons.picture_as_pdf;
      case 'audio':
        return Icons.headphones;
      default:
        return Icons.article;
    }
  }

  Color get _sessionTypeColor {
    final type = session['type'] as String? ?? 'session';
    switch (type) {
      case 'video':
        return AppTheme.primaryColor;
      case 'pdf':
        return Colors.red;
      case 'audio':
        return Colors.purple;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = session['title'] ?? session['name'] ?? '';
    final durationMinutes = session['duration_minutes'] ?? 30;
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Colors.grey.shade200),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: _sessionTypeColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(_sessionTypeIcon, color: _sessionTypeColor, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w500,
                    fontSize: 14,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Builder(
                  builder: (context) {
                    final dateStr = session['date']?.toString() ?? session['scheduled_date']?.toString();
                    DateTime? date;
                    if (dateStr != null) {
                      date = DateTime.tryParse(dateStr);
                    }
                    
                    return Row(
                      children: [
                        Icon(Icons.access_time, size: 12, color: Colors.grey.shade500),
                        const SizedBox(width: 4),
                        Text(
                          date != null
                              ? '${date.day}/${date.month}/${date.year}'
                              : '$durationMinutes دقيقة',
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
          // Lock icon to indicate enrollment required
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.grey.shade200,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Icon(
              Icons.lock_outline,
              size: 16,
              color: Colors.grey.shade500,
            ),
          ),
        ],
      ),
    );
  }
}
