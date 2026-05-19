import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/utils/responsive_helper.dart';
import '../../../../core/utils/responsive_layout.dart';
import '../controllers/formations_controller.dart';

/// Formation Details Page
class FormationDetailsPage extends StatefulWidget {
  const FormationDetailsPage({super.key});

  @override
  State<FormationDetailsPage> createState() => _FormationDetailsPageState();
}

class _FormationDetailsPageState extends State<FormationDetailsPage> {
  late final FormationsController controller;

  @override
  void initState() {
    super.initState();
    controller = Get.find<FormationsController>();

    final formationId = Get.parameters['id'] ?? '';
    if (formationId.isNotEmpty) {
      _loadData(formationId);
    }
  }

  Future<void> _loadData(String formationId) async {
    // Force refresh data even if we have some, especially for public preview
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await controller.loadFormationDetails(formationId);
      await controller.loadPublicPreviewData(formationId);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Obx(() {
        final formation = controller.selectedFormation.value;
        if (formation == null) {
          return const Center(child: CircularProgressIndicator());
        }

        return CustomScrollView(
          slivers: [
            _buildAppBar(formation.thumbnail, formation.title),
            SliverToBoxAdapter(
              child: ResponsiveConstrainedBox(
                child: Padding(
                  padding: ResponsiveHelper.scaledAllPadding(context, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildTitleSection(formation),
                      SizedBox(height: ResponsiveHelper.wp(context, 20)),
                      _buildStatsRow(formation),
                      SizedBox(height: ResponsiveHelper.wp(context, 24)),
                      if (formation.teacher.name.isNotEmpty)
                        _buildTeacherSection(formation),
                      if (formation.teacher.name.isNotEmpty)
                        SizedBox(height: ResponsiveHelper.wp(context, 24)),
                      // Plan selon le type de formation
                      if (formation.type.name != 'individuals')
                        _buildChronologicalPlanSection()
                      else
                        _buildIndividualsPlanSection(),
                      SizedBox(height: ResponsiveHelper.wp(context, 24)),
                      _buildDescriptionSection(formation),
                      SizedBox(height: ResponsiveHelper.wp(context, 24)),
                      _buildObjectivesSection(formation),
                      SizedBox(height: ResponsiveHelper.wp(context, 100)),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      }),
      bottomSheet: _buildBottomBar(),
    );
  }

  Widget _buildAppBar(String? thumbnail, String title) {
    return SliverAppBar(
      expandedHeight: ResponsiveHelper.sliverAppBarHeight(context, 250),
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
            if (thumbnail != null && thumbnail.isNotEmpty)
              CachedNetworkImage(
                imageUrl: thumbnail,
                fit: BoxFit.cover,
                placeholder: (_, __) => Container(
                  color: Colors.grey.shade200,
                  child: const Center(child: CircularProgressIndicator()),
                ),
                errorWidget: (_, __, ___) => Container(
                  color: AppTheme.primaryColor.withOpacity(0.1),
                  child: const Icon(Icons.school, size: 60),
                ),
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
          ],
        ),
      ),
    );
  }

  Widget _buildTitleSection(formation) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: AppTheme.primaryColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            formation.category,
            style: TextStyle(
              color: AppTheme.primaryColor,
              fontWeight: FontWeight.w600,
              fontSize: ResponsiveHelper.sp(context, 12),
            ),
          ),
        ),
        SizedBox(height: ResponsiveHelper.wp(context, 12)),
        Text(
          formation.title,
          style: TextStyle(
            fontSize: ResponsiveHelper.sp(context, 24),
            fontWeight: FontWeight.bold,
            color: AppTheme.textPrimary,
          ),
        ),
        SizedBox(height: ResponsiveHelper.wp(context, 12)),
        Row(
          children: [
            Icon(Icons.star, color: Colors.amber, size: ResponsiveHelper.iconSize(context, 20)),
            SizedBox(width: ResponsiveHelper.wp(context, 4)),
            Text(
              formation.rating.toStringAsFixed(1),
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: ResponsiveHelper.sp(context, 16),
              ),
            ),
            Text(
              ' (${formation.reviewCount} تقييم)',
              style: TextStyle(color: Colors.grey.shade600, fontSize: ResponsiveHelper.sp(context, 14)),
            ),
            SizedBox(width: ResponsiveHelper.wp(context, 16)),
            Icon(Icons.people_outline, color: Colors.grey.shade600, size: ResponsiveHelper.iconSize(context, 20)),
            SizedBox(width: ResponsiveHelper.wp(context, 4)),
            Text(
              '${formation.studentCount} طالب',
              style: TextStyle(color: Colors.grey.shade600, fontSize: ResponsiveHelper.sp(context, 14)),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatsRow(formation) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        _StatItem(
          icon: Icons.access_time,
          label: '${formation.durationHours}h',
          sublabel: 'المدة',
        ),
        _StatItem(
          icon: Icons.play_circle_outline,
          label: '${formation.sessionCount}',
          sublabel: 'الدورات',
        ),
        _StatItem(
          icon: Icons.workspace_premium_outlined,
          label: 'شهادة',
          sublabel: 'متضمنة',
        ),
      ],
    );
  }

  Widget _buildTeacherSection(formation) {
    return Container(
      padding: ResponsiveHelper.scaledAllPadding(context, 16),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: ResponsiveHelper.avatarRadius(context, 30),
            backgroundImage: (formation.teacher.avatar != null && formation.teacher.avatar!.isNotEmpty)
                ? CachedNetworkImageProvider(formation.teacher.avatar!)
                : null,
            child: (formation.teacher.avatar == null || formation.teacher.avatar!.isEmpty)
                ? Text(formation.teacher.name.isNotEmpty
                ? formation.teacher.name[0]
                : '')
                : null,
          ),
          SizedBox(width: ResponsiveHelper.wp(context, 16)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  formation.teacher.name,
                  style: TextStyle(
                    fontSize: ResponsiveHelper.sp(context, 16),
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (formation.teacher.bio != null)
                  Text(
                    formation.teacher.bio!,
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontSize: ResponsiveHelper.sp(context, 13),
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

  Widget _buildDescriptionSection(formation) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'حول هذه الدورة',
          style: TextStyle(
            fontSize: ResponsiveHelper.sp(context, 18),
            fontWeight: FontWeight.bold,
          ),
        ),
        SizedBox(height: ResponsiveHelper.wp(context, 12)),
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

  Widget _buildObjectivesSection(formation) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'ماذا ستتعلم',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        ...formation.objectives.map<Widget>((objective) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.check_circle,
                color: AppTheme.success,
                size: 22,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  objective,
                  style: TextStyle(
                    color: Colors.grey.shade700,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        )),
      ],
    );
  }

  /// Chronological plan section (sessions + tests by date)
  Widget _buildChronologicalPlanSection() {
    return Obx(() {
      if (controller.isLoadingCalendar.value) {
        return const Center(
          child: Padding(
            padding: EdgeInsets.all(20),
            child: CircularProgressIndicator(),
          ),
        );
      }

      final events = controller.publicCalendarEvents;
      if (events.isEmpty) {
        return const SizedBox.shrink();
      }

      // Filter: keep only sessions and tests (exclude review/revision events)
      final allowedTypes = {'session', 'phase_test', 'level_test', 'final_exam', 'lesson_test'};
      final filteredRaw = events.where((e) {
        final type = e['event_type']?.toString() ?? '';
        return allowedTypes.contains(type);
      }).toList();

      if (filteredRaw.isEmpty) {
        return const SizedBox.shrink();
      }

      // Group test events: a multi-day test appears as multiple events,
      // we keep only the start date and compute the duration in days.
      final processedEvents = <Map<String, dynamic>>[];
      final testGroups = <String, List<Map<String, dynamic>>>{};

      for (final event in filteredRaw) {
        final type = event['event_type']?.toString() ?? '';
        if (type == 'session') {
          processedEvents.add(event);
        } else {
          // Group by event_type + title + reference IDs
          final key = '${type}_${event['title'] ?? ''}_${event['test_id'] ?? ''}_${event['phase_id'] ?? ''}_${event['level_id'] ?? ''}';
          testGroups.putIfAbsent(key, () => []);
          testGroups[key]!.add(event);
        }
      }

      // For each test group: keep start date, attach duration_days
      for (final group in testGroups.values) {
        group.sort((a, b) {
          final dateA = DateTime.tryParse(a['date']?.toString() ?? '') ?? DateTime(2099);
          final dateB = DateTime.tryParse(b['date']?.toString() ?? '') ?? DateTime(2099);
          return dateA.compareTo(dateB);
        });
        final startEvent = Map<String, dynamic>.from(group.first);
        // Use actual count if multiple events, otherwise check field or use default
        if (group.length > 1) {
          startEvent['duration_days'] = group.length;
        } else {
          startEvent['duration_days'] = startEvent['duration_days']
              ?? _getDefaultTestDuration(startEvent['event_type']?.toString() ?? '');
        }
        processedEvents.add(startEvent);
      }

      // Sort everything by date
      processedEvents.sort((a, b) {
        final dateA = DateTime.tryParse(a['date']?.toString() ?? '') ?? DateTime(2099);
        final dateB = DateTime.tryParse(b['date']?.toString() ?? '') ?? DateTime(2099);
        return dateA.compareTo(dateB);
      });

      // Count sessions and tests
      int sessionsCount = 0;
      int testsCount = 0;
      for (final event in processedEvents) {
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
          Row(
            children: [
              Icon(Icons.calendar_month, color: AppTheme.primaryColor, size: 24),
              const SizedBox(width: 8),
              const Text(
                'خطة الدورة', // Course Plan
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
                  '$sessionsCount مقرر • $testsCount اختبار',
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
          // Events list
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey.shade200),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.03),
                  blurRadius: 10,
                ),
              ],
            ),
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: processedEvents.length,
              separatorBuilder: (_, __) => Divider(height: 1, color: Colors.grey.shade100),
              itemBuilder: (context, index) {
                final event = processedEvents[index];
                return _buildPlanEventItem(event);
              },
            ),
          ),
        ],
      );
    });
  }

  Widget _buildPlanEventItem(Map<String, dynamic> event) {
    final type = event['event_type']?.toString() ?? 'session';
    final title = event['title']?.toString() ?? '';
    final dateStr = event['date']?.toString() ?? '';
    final isTest = type != 'session';
    final durationDays = event['duration_days'] as int?;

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

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    color: AppTheme.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text(
                      typeLabel,
                      style: TextStyle(
                        color: color,
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    if (date != null) ...[
                      const SizedBox(width: 8),
                      Icon(
                        isTest ? Icons.event : Icons.access_time,
                        size: 14,
                        color: Colors.grey.shade500,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        isTest
                            ? 'البداية: ${date.day}/${date.month}/${date.year}'
                            : '${date.day}/${date.month}/${date.year}',
                        style: TextStyle(
                          color: Colors.grey.shade500,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          // Duration badge for tests
          if (isTest && durationDays != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: color.withOpacity(0.3)),
              ),
              child: Text(
                '$durationDays أيام',
                style: TextStyle(
                  color: color,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Default test duration in days based on event type
  int _getDefaultTestDuration(String eventType) {
    switch (eventType) {
      case 'lesson_test':
        return 1;
      case 'phase_test':
        return 3;
      case 'level_test':
        return 3;
      case 'final_exam':
        return 5;
      default:
        return 1;
    }
  }


  // ===========================================================================
  // INDIVIDUALS PLAN SECTION - Plan hiérarchique (niveau → phase → leçon)
  // ===========================================================================

  /// Construit le plan d'étude hiérarchique pour les formations de type فردي
  /// en utilisant publicSessions (groupé par niveau → phase → leçon)
  Widget _buildIndividualsPlanSection() {
    return Obx(() {
      final sessions = controller.publicSessions;

      if (controller.isLoadingPreview.value) {
        return const Center(
          child: Padding(
            padding: EdgeInsets.all(20),
            child: CircularProgressIndicator(),
          ),
        );
      }

      if (sessions.isEmpty) return const SizedBox.shrink();

      // ── Groupement niveau → phase → leçon → sessions
      // Structure: { levelId: { 'name': ..., 'phases': { phaseId: { 'name': ..., 'lessons': { lessonId: { 'name': ..., 'sessions': [] } } } } } }
      final levels = <String, Map<String, dynamic>>{};

      for (final s in sessions) {
        final levelId   = s['level_id']?.toString()   ?? 'unknown_level';
        final levelName = s['level_name']?.toString()  ?? 'المستوى';
        final phaseId   = s['phase_id']?.toString()   ?? 'unknown_phase';
        final phaseName = s['phase_name']?.toString()  ?? 'المرحلة';
        final lessonId  = s['course_id']?.toString()  ?? 'unknown_lesson';
        final lessonName= s['lesson_name']?.toString() ?? s['title']?.toString() ?? 'الدرس';

        levels.putIfAbsent(levelId, () => {'name': levelName, 'phases': <String, dynamic>{}});
        final phases = levels[levelId]!['phases'] as Map<String, dynamic>;

        phases.putIfAbsent(phaseId, () => {'name': phaseName, 'lessons': <String, dynamic>{}});
        final lessons = (phases[phaseId] as Map<String, dynamic>)['lessons'] as Map<String, dynamic>;

        lessons.putIfAbsent(lessonId, () => {'name': lessonName, 'sessions': <Map<String, dynamic>>[]});
        ((lessons[lessonId] as Map<String, dynamic>)['sessions'] as List).add(s);
      }

      // Compte total de sessions
      final totalSessions = sessions.length;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.menu_book, color: AppTheme.primaryColor, size: 22),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'خطة الدراسة',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '$totalSessions مقرر',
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
          // Levels list
          ...levels.entries.toList().asMap().entries.map((levelEntry) {
            final levelKey  = levelEntry.value.key;
            final levelData = levelEntry.value.value as Map<String, dynamic>;
            final levelName = levelData['name'] as String;
            final phases    = (levelData['phases'] as Map<String, dynamic>).entries.toList();

            // Count sessions in this level
            int levelSessionCount = 0;
            for (final p in phases) {
              final lessons = ((p.value as Map<String, dynamic>)['lessons'] as Map<String, dynamic>).values;
              for (final l in lessons) {
                levelSessionCount += ((l as Map<String, dynamic>)['sessions'] as List).length;
              }
            }

            return _IndividualsLevelCard(
              key: ValueKey(levelKey),
              levelName: levelName,
              sessionCount: levelSessionCount,
              phases: phases,
            );
          }),
        ],
      );
    });
  }

  Widget _buildBottomBar() {
    return Obx(() {
      final formation = controller.selectedFormation.value;
      if (formation == null) return const SizedBox.shrink();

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
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Row 1: التسجيل (Enroll) - Full width
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: controller.isEnrolling.value
                      ? null
                      : () => controller.enroll(formation.id),
                  icon: controller.isEnrolling.value
                      ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                      : const Icon(Icons.school),
                  label: Text(
                    controller.isEnrolling.value ? 'جاري التسجيل...' : 'التسجيل في الدورة',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              // Show التقويم button only for batches/sessions (not for individuals)
              if (formation.type.name != 'individuals') ...[
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => Get.toNamed(
                      AppRoutes.formationCalendar.replaceFirst(':id', formation.id),
                    ),
                    icon: const Icon(Icons.calendar_today, size: 18),
                    label: const Text('التقويم'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.info,
                      side: BorderSide(color: AppTheme.info),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    });
  }
}

class _StatItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String sublabel;

  const _StatItem({
    required this.icon,
    required this.label,
    required this.sublabel,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: AppTheme.primaryColor, size: 28),
        const SizedBox(height: 8),
        Text(
          label,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        Text(
          sublabel,
          style: TextStyle(
            color: Colors.grey.shade600,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}

// ===========================================================================
// _IndividualsLevelCard — carte expandable Niveau → Phase → Leçon → مقررات
// ===========================================================================
class _IndividualsLevelCard extends StatefulWidget {
  final String levelName;
  final int sessionCount;
  final List<MapEntry<String, dynamic>> phases;

  const _IndividualsLevelCard({
    super.key,
    required this.levelName,
    required this.sessionCount,
    required this.phases,
  });

  @override
  State<_IndividualsLevelCard> createState() => _IndividualsLevelCardState();
}

class _IndividualsLevelCardState extends State<_IndividualsLevelCard> {
  bool _expanded = true; // Premier niveau ouvert par défaut

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.primaryColor.withOpacity(0.2)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // ── Level header (cliquable)
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withOpacity(0.07),
                borderRadius: BorderRadius.vertical(
                  top: const Radius.circular(16),
                  bottom: _expanded ? Radius.zero : const Radius.circular(16),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.layers, color: Colors.white, size: 18),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.levelName,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        Text(
                          '${widget.sessionCount} مقرر • ${widget.phases.length} مرحلة',
                          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    _expanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                    color: AppTheme.primaryColor,
                  ),
                ],
              ),
            ),
          ),
          // ── Phases
          if (_expanded)
            ...widget.phases.map((phaseEntry) {
              final phaseData   = phaseEntry.value as Map<String, dynamic>;
              final phaseName   = phaseData['name'] as String;
              final lessons     = (phaseData['lessons'] as Map<String, dynamic>).entries.toList();

              // Compte sessions dans cette phase
              int phaseSessionCount = 0;
              for (final l in lessons) {
                phaseSessionCount += ((l.value as Map<String, dynamic>)['sessions'] as List).length;
              }

              return _IndividualsPhaseSection(
                phaseName: phaseName,
                sessionCount: phaseSessionCount,
                lessons: lessons,
              );
            }),
        ],
      ),
    );
  }
}

// ── Phase section (accordéon interne)
class _IndividualsPhaseSection extends StatefulWidget {
  final String phaseName;
  final int sessionCount;
  final List<MapEntry<String, dynamic>> lessons;

  const _IndividualsPhaseSection({
    required this.phaseName,
    required this.sessionCount,
    required this.lessons,
  });

  @override
  State<_IndividualsPhaseSection> createState() => _IndividualsPhaseSectionState();
}

class _IndividualsPhaseSectionState extends State<_IndividualsPhaseSection> {
  bool _expanded = true;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Phase header
        InkWell(
          onTap: () => setState(() => _expanded = !_expanded),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: Colors.grey.shade100)),
              color: Colors.orange.withOpacity(0.04),
            ),
            child: Row(
              children: [
                Container(
                  width: 32, height: 32,
                  decoration: BoxDecoration(
                    color: Colors.orange.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.account_tree_outlined, color: Colors.orange, size: 16),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.phaseName,
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                      ),
                      Text(
                        '${widget.sessionCount} مقرر',
                        style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                      ),
                    ],
                  ),
                ),
                Icon(
                  _expanded ? Icons.expand_less : Icons.expand_more,
                  size: 20,
                  color: Colors.orange,
                ),
              ],
            ),
          ),
        ),

        // Lessons
        if (_expanded)
          ...widget.lessons.map((lessonEntry) {
            final lessonData    = lessonEntry.value as Map<String, dynamic>;
            final lessonName    = lessonData['name'] as String;
            final lessonSessions= (lessonData['sessions'] as List<dynamic>)
                .cast<Map<String, dynamic>>();

            return _IndividualsLessonRow(
              lessonName: lessonName,
              sessions: lessonSessions,
            );
          }),
      ],
    );
  }
}

// ── Lesson row with sessions list
class _IndividualsLessonRow extends StatefulWidget {
  final String lessonName;
  final List<Map<String, dynamic>> sessions;

  const _IndividualsLessonRow({
    required this.lessonName,
    required this.sessions,
  });

  @override
  State<_IndividualsLessonRow> createState() => _IndividualsLessonRowState();
}

class _IndividualsLessonRowState extends State<_IndividualsLessonRow> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        InkWell(
          onTap: () => setState(() => _expanded = !_expanded),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: Colors.grey.shade100)),
            ),
            child: Row(
              children: [
                const SizedBox(width: 12),
                Container(
                  width: 28, height: 28,
                  decoration: BoxDecoration(
                    color: Colors.purple.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Icon(Icons.book_outlined, color: Colors.purple, size: 14),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    widget.lessonName,
                    style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.purple.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${widget.sessions.length} مقرر',
                    style: const TextStyle(fontSize: 10, color: Colors.purple, fontWeight: FontWeight.w600),
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  _expanded ? Icons.expand_less : Icons.expand_more,
                  size: 18,
                  color: Colors.purple,
                ),
              ],
            ),
          ),
        ),
        if (_expanded)
          ...widget.sessions.asMap().entries.map((entry) {
            final idx = entry.key;
            final s   = entry.value;
            final title = s['title']?.toString() ?? s['name']?.toString() ?? 'مقرر ${idx + 1}';
            final durationMin = s['duration_minutes'] as int? ?? 0;

            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: Colors.grey.shade100)),
                color: Colors.grey.shade50,
              ),
              child: Row(
                children: [
                  const SizedBox(width: 20),
                  Container(
                    width: 24, height: 24,
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        '${idx + 1}',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primaryColor,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      title,
                      style: TextStyle(fontSize: 13, color: Colors.grey.shade800),
                    ),
                  ),
                  if (durationMin > 0)
                    Row(
                      children: [
                        Icon(Icons.access_time, size: 12, color: Colors.grey.shade400),
                        const SizedBox(width: 3),
                        Text(
                          '${durationMin} دق',
                          style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                        ),
                      ],
                    ),
                ],
              ),
            );
          }),
      ],
    );
  }
}
