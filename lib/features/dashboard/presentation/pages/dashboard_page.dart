import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/utils/session_navigation_helper.dart';
import '../../../../core/utils/hijri_date_converter.dart';
import '../../../../core/utils/responsive_helper.dart';
import '../controllers/dashboard_controller.dart';
import '../../../progress/presentation/controllers/progress_controller.dart';
import '../widgets/stats_card.dart';
import '../widgets/upcoming_session_widget.dart';
import '../widgets/today_session_widget.dart';
import '../../domain/entities/dashboard_stats.dart';

/// لوحة التحكم
class DashboardPage extends GetView<DashboardController> {
  DashboardPage({super.key});

  // Key for the scaffold to open drawer
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      // Side drawer for quick actions (RTL: drawer appears on right)
      drawer: _buildQuickActionsDrawer(),
      body: SafeArea(
        child: Column(
          children: [
            // Fixed Header with menu button
            Padding(
              padding: EdgeInsets.fromLTRB(
                ResponsiveHelper.wp(context, 16),
                ResponsiveHelper.wp(context, 12),
                ResponsiveHelper.wp(context, 16),
                0,
              ),
              child: _buildCompactHeader(context),
            ),
            SizedBox(height: ResponsiveHelper.wp(context, 12)),
            // Scrollable content - formations first (high priority)
            Expanded(
              child: Obx(() {
                final error = controller.errorMessage.value;
                final isLoading = controller.isLoading.value;
                
                // Show loading
                if (isLoading && controller.stats.value == null) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }
                
                // Show no-internet / error state
                if (error.isNotEmpty && controller.stats.value == null) {
                  final isNetworkError = error.toLowerCase().contains('internet') || 
                                         error.toLowerCase().contains('connection') ||
                                         error.toLowerCase().contains('network') ||
                                         error.toLowerCase().contains('timeout');
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(
                              color: (isNetworkError ? Colors.orange : Colors.red).withOpacity(0.1),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              isNetworkError ? Icons.wifi_off_rounded : Icons.error_outline_rounded,
                              size: 64,
                              color: isNetworkError ? Colors.orange.shade700 : Colors.red.shade400,
                            ),
                          ),
                          const SizedBox(height: 24),
                          Text(
                            isNetworkError ? 'لا يوجد اتصال بالإنترنت' : 'حدث خطأ',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            isNetworkError
                                ? 'تحقق من اتصالك بالإنترنت ثم أعد المحاولة'
                                : 'تعذر تحميل البيانات، يرجى المحاولة لاحقاً',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey.shade600,
                              height: 1.5,
                            ),
                          ),
                          const SizedBox(height: 28),
                          ElevatedButton.icon(
                            onPressed: controller.refresh,
                            icon: const Icon(Icons.refresh),
                            label: const Text('إعادة المحاولة'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.primaryColor,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              elevation: 2,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }
                
                // Normal content
                return RefreshIndicator(
                  onRefresh: controller.refresh,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(
                      ResponsiveHelper.wp(context, 16),
                      0,
                      ResponsiveHelper.wp(context, 16),
                      ResponsiveHelper.wp(context, 20),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [

                        // ★ Missed sessions alert banner
                        _buildMissedSessionsAlert(),
                        // Overdue sessions (shown first with warning)
                        _buildOverdueSection(),
                        // Today's session
                        _buildTodaySession(),
                        const SizedBox(height: 16),
                        // New formations info card
                        _buildNewFormationsInfoCard(),
                        const SizedBox(height: 16),
                        // تقسيم التكوينات — supprimé (non nécessaire)
                        const SizedBox(height: 0),
                        // Continue learning
                        _buildContinueLearning(),
                        const SizedBox(height: 16),
                        // Progress and stats with filter tabs
                        _buildHighlightedProgress(),
                        const SizedBox(height: 12),
                        _buildCompactStatsRow(),
                        const SizedBox(height: 16),
                        // Near completion
                        _buildNearCompletionSection(),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  // ==================== COMPACT HEADER WITH DRAWER BUTTON ====================
  Widget _buildCompactHeader(BuildContext context) {
    final headerBtnSize = ResponsiveHelper.value<double>(context, phone: 44, tablet7: 52, tablet10: 56);
    return Row(
      children: [
        // Menu button to open drawer
        Container(
          width: headerBtnSize,
          height: headerBtnSize,
          decoration: BoxDecoration(
            gradient: AppTheme.primaryGradient,
            borderRadius: BorderRadius.circular(12),
          ),
          child: IconButton(
            icon: Icon(Icons.menu, color: Colors.white, size: ResponsiveHelper.iconSize(context, 22)),
            onPressed: () => _scaffoldKey.currentState?.openDrawer(),
          ),
        ),
        SizedBox(width: ResponsiveHelper.wp(context, 12)),
        // Date and greeting
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _formatArabicDate(DateTime.now()),
                style: TextStyle(
                  fontSize: ResponsiveHelper.sp(context, 15),
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'مرحباً بك!',
                style: TextStyle(
                  fontSize: ResponsiveHelper.sp(context, 12),
                  color: AppTheme.textSecondary,
                ),
              ),
            ],
          ),
        ),
        // Logo (top left in RTL, next to notification)
        Image.asset(
          'assets/images/logo.png',
          height: ResponsiveHelper.value<double>(context, phone: 36, tablet7: 44, tablet10: 50),
          fit: BoxFit.contain,
        ),
        const SizedBox(width: 10),
        // Notifications
        Obx(() {
          final unreadCount = controller.unreadNotificationsCount.value;
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: headerBtnSize,
                height: headerBtnSize,
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: IconButton(
                  icon: Icon(
                    Icons.notifications_outlined,
                    color: AppTheme.primaryColor,
                    size: ResponsiveHelper.iconSize(context, 22),
                  ),
                  onPressed: () => Get.toNamed('/notifications'),
                ),
              ),
              if (unreadCount > 0)
                Positioned(
                  right: 0,
                  top: 0,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                    constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                    child: Text(
                      unreadCount > 9 ? '9+' : '$unreadCount',
                      style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          );
        }),
      ],
    );
  }

  // ==================== TYPE BREAKDOWN SUMMARY ====================
  Widget _buildTypeBreakdownSummary() {
    return Obx(() {
      final stats = controller.stats.value;
      if (stats == null || stats.formationProgress.isEmpty) {
        return const SizedBox.shrink();
      }

      final batchCount = controller.countByType('batches');
      final sessionCount = controller.countByType('sessions');
      final individualCount = controller.countByType('individuals');

      // Calculate average progress per type
      double avgProgress(String type) {
        final list = stats.formationProgress.where((f) => f.formationType == type).toList();
        if (list.isEmpty) return 0;
        return list.fold<double>(0, (s, f) => s + f.progress) / list.length;
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (batchCount > 0)
                Expanded(
                  child: _TypeSummaryCard(
                    label: 'الدفعات',
                    count: batchCount,
                    icon: Icons.groups,
                    color: const Color(0xFF1565C0),
                    avgProgress: avgProgress('batches'),
                    isSelected: controller.selectedTypeFilter.value == 'batches',
                    onTap: () => controller.setTypeFilter('batches'),
                  ),
                ),
              if (batchCount > 0 && (sessionCount > 0 || individualCount > 0))
                const SizedBox(width: 8),
              if (sessionCount > 0)
                Expanded(
                  child: _TypeSummaryCard(
                    label: 'الدورات',
                    count: sessionCount,
                    icon: Icons.school,
                    color: const Color(0xFF00796B),
                    avgProgress: avgProgress('sessions'),
                    isSelected: controller.selectedTypeFilter.value == 'sessions',
                    onTap: () => controller.setTypeFilter('sessions'),
                  ),
                ),
              if (sessionCount > 0 && individualCount > 0)
                const SizedBox(width: 8),
              if (individualCount > 0)
                Expanded(
                  child: _TypeSummaryCard(
                    label: 'التعلم الذاتي',
                    count: individualCount,
                    icon: Icons.person,
                    color: const Color(0xFFE65100),
                    avgProgress: avgProgress('individuals'),
                    isSelected: controller.selectedTypeFilter.value == 'individuals',
                    onTap: () => controller.setTypeFilter('individuals'),
                  ),
                ),
            ],
          ),
        ],
      );
    });
  }

  // ==================== PROGRESSION PAR FORMATION ====================
  Widget _buildHighlightedProgress() {
    return Obx(() {
      final stats = controller.stats.value;
      if (stats == null || stats.formationProgress.isEmpty) {
        return const SizedBox.shrink();
      }

      final formations = controller.filteredFormationProgress;
      final todaySessions = stats.todaySessions;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'تقدمي في الدورات',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                ),
              ),
              TextButton(
                onPressed: () => Get.toNamed(AppRoutes.enrolledFormations),
                child: const Text('عرض الكل'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (formations.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  'لا توجد دورات مسجلة',
                  style: TextStyle(color: Colors.grey.shade500, fontSize: 14),
                ),
              ),
            )
          else
            // Flat list without type grouping headers
            ...formations.map((formation) {
              final todaySession = todaySessions.firstWhereOrNull(
                (s) => s.formationId == formation.formationId,
              );
              return _buildFormationProgressItem(formation, todaySession);
            }),
        ],
      );
    });
  }

  // Get type info for formation type
  _FormationTypeInfo _getTypeInfo(String formationType) {
    switch (formationType) {
      case 'batches':
        return _FormationTypeInfo('دفعة', Icons.groups, const Color(0xFF1565C0));
      case 'individuals':
        return _FormationTypeInfo('فردي', Icons.person, const Color(0xFFE65100));
      case 'sessions':
        return _FormationTypeInfo('دورة', Icons.school, const Color(0xFF00796B));
      default:
        return _FormationTypeInfo('دورة', Icons.school, const Color(0xFF00796B));
    }
  }

  Widget _buildFormationProgressItem(FormationProgress formation, TodaySessionInfo? todaySession) {
    final progress = formation.progress.clamp(0.0, 100.0);
    final typeInfo = _getTypeInfo(formation.formationType);
    final isIndividuals = formation.formationType == 'individuals';
    
    return GestureDetector(
      onTap: () {
        if (isIndividuals) {
          // Individuals: go directly to formation details (session list)
          Get.toNamed(AppRoutes.myFormationDetails.replaceFirst(':id', formation.formationId));
        } else if (todaySession != null) {
          // Batches/Sessions: go to today's session if available
          SessionNavigationHelper.navigateToSession(
            sessionId: todaySession.sessionId,
            sessionType: todaySession.sessionType,
          );
        } else {
          Get.toNamed(AppRoutes.myFormationDetails.replaceFirst(':id', formation.formationId));
        }
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: typeInfo.color.withOpacity(0.15), width: 1),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Type badge + Formation title + progress percentage
            Row(
              children: [
                // Type badge
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: typeInfo.color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(typeInfo.icon, size: 12, color: typeInfo.color),
                      const SizedBox(width: 4),
                      Text(
                        typeInfo.label,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: typeInfo.color,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    formation.title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: _getProgressColor(progress).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${progress.toStringAsFixed(0)}%',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: _getProgressColor(progress),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            // Progress bar
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progress / 100,
                backgroundColor: Colors.grey.shade200,
                valueColor: AlwaysStoppedAnimation<Color>(_getProgressColor(progress)),
                minHeight: 6,
              ),
            ),
            const SizedBox(height: 8),
            // Sessions count + type-specific stat + action button
            Row(
              children: [
                // Sessions count
                Text(
                  '${formation.completedSessions}/${formation.totalSessions} مقرر',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
                const SizedBox(width: 8),
                // Type-specific secondary stat
                Expanded(child: _buildTypeStatChip(formation)),
                // Action button — differentiated by type
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    gradient: (todaySession != null && !isIndividuals) ? AppTheme.primaryGradient : null,
                    color: (todaySession == null || isIndividuals) ? typeInfo.color.withOpacity(0.1) : null,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isIndividuals
                            ? Icons.menu_book
                            : (todaySession != null ? Icons.play_circle_filled : Icons.arrow_forward_ios),
                        color: (todaySession != null && !isIndividuals) ? Colors.white : typeInfo.color,
                        size: 14,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        isIndividuals
                            ? 'تعلم الآن'
                            : (todaySession != null ? 'مقرر اليوم' : 'متابعة'),
                        style: TextStyle(
                          color: (todaySession != null && !isIndividuals) ? Colors.white : typeInfo.color,
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Chip showing type-specific secondary stat inside the formation card
  Widget _buildTypeStatChip(FormationProgress formation) {
    final s = formation.typeStats;
    String text = '';
    IconData icon = Icons.info_outline;
    Color color = Colors.grey;

    switch (formation.formationType) {
      case 'batches':
        final passed = s['assessments_passed'] as int? ?? 0;
        final total  = s['assessments_total']  as int? ?? 0;
        final next   = s['next_session_date']  as String?;
        if (next != null) {
          final d = DateTime.tryParse(next);
          final label = d != null
              ? '${d.day}/${d.month}'
              : next;
          text  = 'الحصة القادمة: $label';
          icon  = Icons.event;
          color = const Color(0xFF1565C0);
        } else if (total > 0) {
          text  = 'اختبارات: $passed/$total';
          icon  = Icons.assignment_turned_in_outlined;
          color = const Color(0xFF1565C0);
        }
        break;

      case 'sessions':
        final avg   = (s['quiz_average'] as num?)?.toDouble() ?? 0.0;
        final count = s['quiz_count'] as int? ?? 0;
        if (count > 0) {
          text  = 'معدل: ${avg.toStringAsFixed(0)}%';
          icon  = Icons.quiz_outlined;
          color = const Color(0xFF00796B);
        }
        break;

      case 'individuals':
        final minutes = s['time_spent_minutes'] as int? ?? 0;
        if (minutes > 0) {
          final h = minutes ~/ 60;
          final m = minutes % 60;
          text  = h > 0 ? '${h}س ${m}د' : '${m} دقيقة';
          icon  = Icons.timer_outlined;
          color = const Color(0xFFE65100);
        }
        break;
    }

    if (text.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: color),
          const SizedBox(width: 3),
          Text(
            text,
            style: TextStyle(fontSize: 10, color: color, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  Color _getProgressColor(double progress) {
    if (progress >= 80) return AppTheme.success;
    if (progress >= 50) return AppTheme.warning;
    if (progress >= 20) return AppTheme.info;
    return AppTheme.primaryColor;
  }

  // ==================== COMPACT STATS ROW ====================
  Widget _buildCompactStatsRow() {
    return Obx(() {
      final stats = controller.stats.value;
      if (stats == null) return const SizedBox.shrink();
      
      return Row(
        children: [
          Expanded(
            child: _CompactStatCard(
              icon: Icons.school,
              value: '${stats.enrolledFormations}',
              label: 'دورات',
              color: AppTheme.primaryColor,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _CompactStatCard(
              icon: Icons.check_circle,
              value: '${stats.completedFormations}',
              label: 'مكتملة',
              color: AppTheme.success,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _CompactStatCard(
              icon: Icons.menu_book,
              value: '${stats.totalLessons}',
              label: 'عدد المقررات',
              color: AppTheme.info,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _CompactStatCard(
              icon: Icons.workspace_premium,
              value: '${stats.certificatesEarned}',
              label: 'شهادات',
              color: AppTheme.warning,
            ),
          ),
        ],
      );
    });
  }

  // ==================== ENROLLED FORMATIONS SECTION (PRIORITY) ====================
  Widget _buildEnrolledFormationsSection() {
    return Obx(() {
      final stats = controller.stats.value;
      if (stats == null || stats.formationProgress.isEmpty) {
        return const SizedBox.shrink();
      }

      final formations = stats.formationProgress;
      final todaySessions = stats.todaySessions;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'برنامجي',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                ),
              ),
              TextButton(
                onPressed: () => Get.toNamed(AppRoutes.enrolledFormations),
                child: const Text('عرض الكل'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 180,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: formations.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (context, index) {
                final formation = formations[index];
                // Find today's session for this formation
                final todaySession = todaySessions.firstWhereOrNull(
                  (s) => s.formationId == formation.formationId,
                );
                return _buildEnrolledFormationCard(formation, todaySession);
              },
            ),
          ),
        ],
      );
    });
  }

  Widget _buildEnrolledFormationCard(FormationProgress formation, TodaySessionInfo? todaySession) {
    final isIndividuals = formation.formationType == 'individuals';
    final typeInfo = _getTypeInfo(formation.formationType);
    
    // Different card gradient based on type
    final List<Color> gradientColors;
    switch (formation.formationType) {
      case 'batches':
        gradientColors = [const Color(0xFF1565C0), const Color(0xFF1976D2)];
        break;
      case 'individuals':
        gradientColors = [const Color(0xFFE65100), const Color(0xFFF57C00)];
        break;
      default:
        gradientColors = [AppTheme.primaryColor, AppTheme.primaryColor.withOpacity(0.8)];
    }

    return GestureDetector(
      onTap: () {
        if (isIndividuals) {
          Get.toNamed(AppRoutes.myFormationDetails.replaceFirst(':id', formation.formationId));
        } else if (todaySession != null) {
          SessionNavigationHelper.navigateToSession(
            sessionId: todaySession.sessionId,
            sessionType: todaySession.sessionType,
          );
        } else {
          Get.toNamed(AppRoutes.formationCalendar.replaceFirst(':id', formation.formationId));
        }
      },
      child: Container(
        width: 200,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: gradientColors,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: gradientColors.first.withOpacity(0.3),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Type badge + title
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.25),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(typeInfo.icon, size: 10, color: Colors.white),
                      const SizedBox(width: 3),
                      Text(
                        typeInfo.label,
                        style: const TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              formation.title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const Spacer(),
            // Progress bar
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: formation.progress / 100,
                backgroundColor: Colors.white.withOpacity(0.3),
                valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                minHeight: 6,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '${formation.progress.toStringAsFixed(0)}% • ${formation.completedSessions}/${formation.totalSessions} مقررات',
              style: TextStyle(
                color: Colors.white.withOpacity(0.9),
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 10),
            // Action indicator
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isIndividuals
                        ? Icons.menu_book
                        : (todaySession != null ? Icons.play_circle_filled : Icons.calendar_today),
                    color: Colors.white,
                    size: 16,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      isIndividuals
                          ? 'تعلم بنفسك'
                          : (todaySession != null ? todaySession.sessionTitle : 'عرض التقويم'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==================== QUICK ACTIONS DRAWER ====================
  Widget _buildQuickActionsDrawer() {
    return Drawer(
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Drawer header
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: AppTheme.primaryGradient,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Logo in top left
                  Image.asset(
                    'assets/images/logo.png',
                    height: 40,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'إجراءات سريعة',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    'الوصول السريع للميزات',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.8),
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            // Menu items
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 8),
                children: [
                  _DrawerMenuItem(
                    icon: Icons.explore,
                    label: 'اكتشاف الدورات',
                    subtitle: 'استعرض الدورات المتاحة',
                    color: AppTheme.primaryColor,
                    onTap: () {
                      Get.back();
                      Get.toNamed('/formations');
                    },
                  ),
                  const Divider(),
                  _DrawerMenuItem(
                    icon: Icons.workspace_premium,
                    label: 'الشهادات',
                    subtitle: 'عرض شهاداتك',
                    color: AppTheme.warning,
                    onTap: () {
                      Get.back();
                      Get.toNamed('/certificates');
                    },
                  ),
                  _DrawerMenuItem(
                    icon: Icons.notifications,
                    label: 'الإشعارات',
                    subtitle: 'التحديثات والتنبيهات',
                    color: AppTheme.info,
                    onTap: () {
                      Get.back();
                      Get.toNamed('/notifications');
                    },
                  ),
                  _DrawerMenuItem(
                    icon: Icons.bar_chart,
                    label: 'الأداء',
                    subtitle: 'إحصائيات التعلم',
                    color: Colors.purple,
                    onTap: () {
                      Get.back();
                      Get.toNamed('/profile/performance');
                    },
                  ),
                  const Divider(),
                  _DrawerMenuItem(
                    icon: Icons.person,
                    label: 'الملف الشخصي',
                    subtitle: 'إعدادات الحساب',
                    color: AppTheme.secondaryColor,
                    onTap: () {
                      Get.back();
                      Get.toNamed('/profile');
                    },
                  ),
                  _DrawerMenuItem(
                    icon: Icons.support_agent,
                    label: 'الدعم',
                    subtitle: 'المساعدة والتواصل',
                    color: Colors.teal,
                    onTap: () {
                      Get.back();
                      Get.toNamed('/support');
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==================== FORMATIONS À DÉCOUVRIR (supprimé) ====================
  Widget _buildFormationsToDiscover() => const SizedBox.shrink();

  Widget _buildFormationCard(Map<String, dynamic> formation) {
    final title = formation['title'] ?? formation['name'] ?? 'دورة';
    final thumbnail = formation['thumbnail'] ?? formation['image'];
    final id = formation['id']?.toString() ?? '';
    final description = formation['description'] ?? '';
    final sessionsCount = formation['total_steps'] ?? formation['sessions_count'] ?? formation['total_sessions'] ?? 0;
    
    return GestureDetector(
      onTap: () => controller.goToFormationDetails(id),
      child: Container(
        width: 200, // Increased width
        margin: const EdgeInsets.only(left: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: AppTheme.primaryColor.withOpacity(0.12),
              blurRadius: 15,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Thumbnail - Larger
            Container(
              height: 130, // Increased height
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
                gradient: thumbnail == null ? AppTheme.primaryGradient : null,
                image: thumbnail != null
                    ? DecorationImage(
                        image: NetworkImage(thumbnail),
                        fit: BoxFit.cover,
                      )
                    : null,
              ),
              child: Stack(
                children: [
                  if (thumbnail == null)
                    const Center(
                      child: Icon(Icons.school, color: Colors.white, size: 50),
                    ),
                  // Badge "New" or session count
                  Positioned(
                    top: 10,
                    right: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.6),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.play_lesson, color: Colors.white, size: 12),
                          const SizedBox(width: 4),
                          Text(
                            '$sessionsCount مقرر',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Content
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: AppTheme.textPrimary,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const Spacer(),
                    // CTA Button
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        gradient: AppTheme.primaryGradient,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.visibility, color: Colors.white, size: 16),
                          SizedBox(width: 6),
                          Text(
                            'اكتشف الآن',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ],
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
  }

  // Today's Sessions Section - مقررات اليوم (one per formation)
  // ==================== OVERDUE SESSIONS ====================
  Widget _buildOverdueSection() {
    return Obx(() {
      final stats = controller.stats.value;
      if (stats == null) return const SizedBox.shrink();
      final overdue = stats.overdueSessions;
      if (overdue.isEmpty) return const SizedBox.shrink();

      return Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Colors.red.shade50,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.red.shade200),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  Icon(Icons.warning_amber_rounded, color: Colors.red.shade700, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    'مقررات متأخرة',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: Colors.red.shade700,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.red.shade700,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${overdue.length}',
                      style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            // Overdue sessions list
            ...overdue.map((s) => InkWell(
              onTap: () {
                final progressController = Get.find<ProgressController>();
                progressController.openSession(s.sessionId, formationId: s.formationId);
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.red.shade100,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(Icons.play_circle_outline, color: Colors.red.shade700, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.sessionTitle,
                            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            s.formationTitle,
                            style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '${s.scheduledDate.day}/${s.scheduledDate.month}',
                      style: TextStyle(fontSize: 11, color: Colors.red.shade600, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(width: 6),
                    Icon(Icons.arrow_back_ios, size: 12, color: Colors.red.shade400),
                  ],
                ),
              ),
            )),
          ],
        ),
      );
    });
  }

  Widget _buildTodaySession() {
    return Obx(() {
      final todaySessions = controller.todaySessions;
      
      if (todaySessions.isEmpty) {
        return const NoSessionTodayWidget();
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: todaySessions.map((session) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: TodaySessionWidget(
            session: session,
            onTap: () => controller.goToTodaySession(session),
          ),
        )).toList(),
      );
    });
  }

  // Discover formations card - كارت اكتشف الدورات
  Widget _buildNewFormationsInfoCard() {
    return Obx(() {
      final formations = controller.availableFormations;
      if (formations.isEmpty && !controller.isLoadingFormations.value) {
        return const SizedBox.shrink();
      }
      final count = formations.length;

      return GestureDetector(
        onTap: () => Get.toNamed(AppRoutes.formations),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: AppTheme.primaryGradient,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: AppTheme.primaryColor.withOpacity(0.3),
                blurRadius: 15,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Row(
            children: [
              // Icon
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.explore, color: Colors.white, size: 28),
              ),
              const SizedBox(width: 16),
              // Text content
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '🎓 دورات جديدة',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      count > 0
                          ? '$count دورة متاحة للتسجيل'
                          : 'تصفح جميع الدورات المتاحة',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.white.withOpacity(0.9),
                      ),
                    ),
                  ],
                ),
              ),
              // View all button
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'عرض الكل',
                      style: TextStyle(
                        color: AppTheme.primaryColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(Icons.arrow_back_ios, size: 12, color: AppTheme.primaryColor),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    });
  }

  // Continue Learning Section - Quick access to last opened session
  Widget _buildContinueLearning() {
    return Obx(() {
      final lastSession = controller.stats.value?.lastOpenedSession;
      if (lastSession == null) return const SizedBox.shrink();

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            AppStrings.continueWhere,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          InkWell(
            onTap: () => SessionNavigationHelper.navigateToSessionDetail(lastSession.sessionId),
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppTheme.primaryColor, AppTheme.primaryColor.withOpacity(0.8)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primaryColor.withOpacity(0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceColor.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.play_arrow, color: AppTheme.surfaceColor, size: 28),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          lastSession.sessionTitle,
                          style: const TextStyle(
                            color: AppTheme.surfaceColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          lastSession.formationTitle,
                          style: TextStyle(
                            color: AppTheme.surfaceColor.withOpacity(0.8),
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: (lastSession.formationProgress / 100).clamp(0.0, 1.0),
                            minHeight: 4,
                            backgroundColor: AppTheme.surfaceColor.withOpacity(0.3),
                            valueColor: const AlwaysStoppedAnimation(AppTheme.surfaceColor),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Icon(Icons.arrow_back_ios, color: AppTheme.surfaceColor, size: 16),
                ],
              ),
            ),
          ),
        ],
      );
    });
  }

  // Learning Lessons Card (Replaces Learning Time)
  Widget _buildLearningTimeCard() {
    return Obx(() {
      final stats = controller.stats.value;
      if (stats == null) return const SizedBox.shrink();

      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppTheme.surfaceColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.borderColor),
          boxShadow: [
            BoxShadow(
              color: AppTheme.textPrimary.withOpacity(0.04),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: AppTheme.info.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.menu_book, color: AppTheme.info, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'عدد المقررات',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${stats.totalLessons}',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppTheme.success.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.trending_up, color: AppTheme.success, size: 16),
                  const SizedBox(width: 4),
                  Text(
                    '${stats.weeklyLessons}',
                    style: const TextStyle(
                      color: AppTheme.success,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                  const Text(
                    ' هذا الأسبوع',
                    style: TextStyle(
                      color: AppTheme.success,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    });
  }

  // Near Completion Section
  Widget _buildNearCompletionSection() {
    return Obx(() {
      final nearCompletion = controller.stats.value?.nearCompletionFormations ?? [];
      if (nearCompletion.isEmpty) return const SizedBox.shrink();

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.emoji_events, color: AppTheme.warning, size: 20),
              const SizedBox(width: 8),
              const Text(
                AppStrings.almostDone,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...nearCompletion.map((formation) => Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.warning.withOpacity(0.05),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.warning.withOpacity(0.3)),
            ),
            child: Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: AppTheme.warning.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: Text(
                      '${formation.progress.toInt()}%',
                      style: const TextStyle(
                        color: AppTheme.warning,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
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
                        formation.title,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${formation.completedSessions}/${formation.totalSessions} ${AppStrings.sessions}',
                        style: const TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                ElevatedButton(
                  onPressed: () => Get.toNamed(AppRoutes.myFormationDetails.replaceFirst(':id', formation.formationId)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.warning,
                    foregroundColor: AppTheme.surfaceColor,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  child: const Text(AppStrings.finishCourse),
                ),
              ],
            ),
          )),
        ],
      );
    });
  }

  /// Get Arabic greeting based on time of day
  String _getArabicGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) {
      return 'صباح الخير 👋';
    } else if (hour < 17) {
      return 'مساء الخير 👋';
    } else {
      return 'مساء النور 👋';
    }
  }

  /// Format date in Arabic with Hijri (e.g., الإثنين، 13 ديسمبر 2025 – 1447/6/22)
  String _formatArabicDate(DateTime date) {
    return HijriDateConverter.formatDualDateWithDay(date);
  }

  Widget _buildHeader() {
    return Row(
      children: [
        // Notifications icon with badge
        Obx(() {
          final unreadCount = controller.unreadNotificationsCount.value;
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: IconButton(
                  icon: const Icon(
                    Icons.notifications_outlined,
                    color: AppTheme.primaryColor,
                    size: 26,
                  ),
                  onPressed: () => Get.toNamed('/notifications'),
                ),
              ),
              if (unreadCount > 0)
                Positioned(
                  right: 0,
                  top: 0,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 20,
                      minHeight: 20,
                    ),
                    child: Text(
                      unreadCount > 9 ? '9+' : '$unreadCount',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          );
        }),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _formatArabicDate(DateTime.now()),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textPrimary,
                ),
              ),
            ],
          ),
        ),
        Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: AppTheme.primaryGradient,
          ),
          child: const Icon(
            Icons.person_outline,
            color: Colors.white,
          ),
        ),
      ],
    );
  }

  Widget _buildStatsGrid() {
    return Obx(() {
      final stats = controller.stats.value;
      if (controller.isLoading.value) {
        return const Center(child: CircularProgressIndicator());
      }

      return LayoutBuilder(builder: (context, _) {
      return GridView.count(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisCount: ResponsiveHelper.value<int>(context, phone: 2, tablet7: 2, tablet10: 4),
        mainAxisSpacing: ResponsiveHelper.wp(context, 16),
        crossAxisSpacing: ResponsiveHelper.wp(context, 16),
        childAspectRatio: ResponsiveHelper.value<double>(context, phone: 1.4, tablet7: 1.5, tablet10: 1.4),
        children: [
          StatsCard(
            title: AppStrings.enrolledCourses,
            value: '${stats?.enrolledFormations ?? 0}',
            subtitle: AppStrings.formations,
            icon: Icons.school_outlined,
            color: AppTheme.primaryColor,
          ),
          StatsCard(
            title: AppStrings.completedCourses,
            value: '${stats?.completedFormations ?? 0}',
            subtitle: AppStrings.formations,
            icon: Icons.check_circle_outline,
            color: AppTheme.success,
          ),
          StatsCard(
            title: AppStrings.certificatesEarned,
            value: '${stats?.certificatesEarned ?? 0}',
            subtitle: '',
            icon: Icons.workspace_premium_outlined,
            color: AppTheme.warning,
          ),
          StatsCard(
            title: AppStrings.pendingExams,
            value: '${stats?.pendingExams ?? 0}',
            subtitle: '',
            icon: Icons.quiz_outlined,
            color: AppTheme.accentColor,
          ),
        ],
      );
    });
    });
  }

  Widget _buildProgressSection() {
    return Obx(() {
      final stats = controller.stats.value;
      final progress = stats?.overallProgress ?? 0.0;

      return Builder(builder: (context) => Container(
        padding: EdgeInsets.all(ResponsiveHelper.wp(context, 20)),
        decoration: BoxDecoration(
          gradient: AppTheme.primaryGradient,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: AppTheme.primaryColor.withOpacity(0.3),
              blurRadius: 15,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  AppStrings.overallProgress,
                  style: TextStyle(
                    color: AppTheme.surfaceColor,
                    fontSize: ResponsiveHelper.sp(context, 16),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  '${progress.clamp(0.0, 100.0).toInt()}%',
                  style: TextStyle(
                    color: AppTheme.surfaceColor,
                    fontSize: ResponsiveHelper.sp(context, 24),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: LinearProgressIndicator(
                value: (progress / 100).clamp(0.0, 1.0),
                minHeight: ResponsiveHelper.value<double>(context, phone: 12, tablet7: 14, tablet10: 16),
                backgroundColor: AppTheme.surfaceColor.withOpacity(0.3),
                valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.surfaceColor),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              AppStrings.keepUpGreatWork,
              style: TextStyle(
                color: AppTheme.surfaceColor.withOpacity(0.9),
                fontSize: ResponsiveHelper.sp(context, 14),
              ),
            ),
          ],
        ),
      ));
    });
  }

  Widget _buildUpcomingSession() {
    return Obx(() {
      final stats = controller.stats.value;
      if (stats?.nextSessionTitle == null) return const SizedBox.shrink();

      return Builder(builder: (context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppStrings.upcomingSession,
            style: TextStyle(
              fontSize: ResponsiveHelper.sp(context, 18),
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          UpcomingSessionWidget(
            title: stats!.nextSessionTitle!,
            dateTime: stats.nextSessionDate!,
          ),
        ],
      ));
    });
  }

  Widget _buildQuickActions() {
    return Builder(builder: (context) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppStrings.quickActions,
          style: TextStyle(
            fontSize: ResponsiveHelper.sp(context, 18),
            fontWeight: FontWeight.bold,
            color: AppTheme.textPrimary,
          ),
        ),
        SizedBox(height: ResponsiveHelper.wp(context, 12)),
        Row(
          children: [
            Expanded(
              child: _QuickActionButton(
                icon: Icons.play_circle_outline,
                label: AppStrings.sessions,
                color: AppTheme.success,
                onTap: () => Get.toNamed(AppRoutes.enrolledFormations),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _QuickActionButton(
                icon: Icons.explore_outlined,
                label: AppStrings.formations,
                color: AppTheme.primaryColor,
                onTap: () => Get.toNamed('/formations'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _QuickActionButton(
                icon: Icons.quiz_outlined,
                label: AppStrings.quiz,
                color: AppTheme.accentColor,
                onTap: () => Get.toNamed(AppRoutes.enrolledFormations),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _QuickActionButton(
                icon: Icons.workspace_premium_outlined,
                label: AppStrings.certificates,
                color: AppTheme.warning,
                onTap: () => Get.toNamed('/certificates'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _QuickActionButton(
                icon: Icons.notifications_outlined,
                label: AppStrings.notifications,
                color: AppTheme.info,
                onTap: () => Get.toNamed('/notifications'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _QuickActionButton(
                icon: Icons.support_agent_outlined,
                label: AppStrings.support,
                color: AppTheme.secondaryColor,
                onTap: () => Get.toNamed('/support'),
              ),
            ),
          ],
        ),
      ],
    ));
  }

  // ==================== MISSED SESSIONS ALERT ====================
  Widget _buildMissedSessionsAlert() {
    return Obx(() {
      final count = controller.missedSessionsCount.value;
      final isBlocked = controller.isStudentBlocked.value;
      final alertTitle = controller.missedSessionsAlertTitle.value;
      final alertMessage = controller.missedSessionsAlertMessage.value;
      final alertType = controller.missedSessionsAlertType.value;
      final maxBlock = controller.maxBeforeBlock.value;

      if (count <= 0 && !isBlocked) return const SizedBox.shrink();

      Color bgColor;
      Color borderColor;
      Color iconColor;
      IconData alertIcon;

      if (isBlocked) {
        bgColor = Colors.red.shade50;
        borderColor = Colors.red.shade300;
        iconColor = Colors.red.shade700;
        alertIcon = Icons.block;
      } else if (alertType == 'warning') {
        bgColor = Colors.orange.shade50;
        borderColor = Colors.orange.shade300;
        iconColor = Colors.orange.shade700;
        alertIcon = Icons.warning_amber_rounded;
      } else if (alertType == 'alert') {
        bgColor = Colors.amber.shade50;
        borderColor = Colors.amber.shade300;
        iconColor = Colors.amber.shade700;
        alertIcon = Icons.notifications_active;
      } else {
        bgColor = Colors.blue.shade50;
        borderColor = Colors.blue.shade200;
        iconColor = Colors.blue.shade700;
        alertIcon = Icons.info_outline;
      }

      final displayTitle = alertTitle.isNotEmpty
          ? alertTitle
          : (isBlocked ? '\u062a\u0645 \u062a\u0639\u0644\u064a\u0642 \u062d\u0633\u0627\u0628\u0643' : '\u062d\u0635\u0635 \u063a\u064a\u0631 \u0645\u0646\u062c\u0632\u0629');
      final displayMessage = alertMessage.isNotEmpty
          ? alertMessage
          : '\u0644\u062f\u064a\u0643 $count \u062d\u0635\u0635 \u063a\u064a\u0631 \u0645\u0646\u062c\u0632\u0629.';

      return Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: borderColor, width: 1.5),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: iconColor.withOpacity(0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(alertIcon, color: iconColor, size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    displayTitle,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: iconColor,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    displayMessage,
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey.shade700,
                      height: 1.4,
                    ),
                  ),
                  if (!isBlocked && maxBlock > 0) ...[
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: (count / maxBlock).clamp(0.0, 1.0),
                        backgroundColor: Colors.grey.shade200,
                        valueColor: AlwaysStoppedAnimation<Color>(iconColor),
                        minHeight: 5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$count / $maxBlock \u062d\u0635\u0635',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey.shade500,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      );
    });
  }
}

class _QuickActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: EdgeInsets.symmetric(vertical: ResponsiveHelper.wp(context, 16)),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: ResponsiveHelper.iconSize(context, 28)),
            SizedBox(height: ResponsiveHelper.wp(context, 8)),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w600,
                fontSize: ResponsiveHelper.sp(context, 12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Compact stat card for the dashboard header area
class _CompactStatCard extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color color;

  const _CompactStatCard({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        vertical: ResponsiveHelper.wp(context, 10),
        horizontal: ResponsiveHelper.wp(context, 6),
      ),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.15)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: ResponsiveHelper.iconSize(context, 18)),
          SizedBox(height: ResponsiveHelper.wp(context, 4)),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: ResponsiveHelper.sp(context, 13),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            label,
            style: TextStyle(
              color: color.withOpacity(0.8),
              fontSize: ResponsiveHelper.sp(context, 9),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

}


/// Type summary card for the type breakdown section
class _TypeSummaryCard extends StatelessWidget {
  final String label;
  final int count;
  final IconData icon;
  final Color color;
  final double avgProgress;
  final bool isSelected;
  final VoidCallback onTap;

  const _TypeSummaryCard({
    required this.label,
    required this.count,
    required this.icon,
    required this.color,
    required this.avgProgress,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected ? color.withOpacity(0.12) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? color : color.withOpacity(0.2),
            width: isSelected ? 2 : 1,
          ),
          boxShadow: [
            if (isSelected)
              BoxShadow(
                color: color.withOpacity(0.2),
                blurRadius: 8,
                offset: const Offset(0, 3),
              )
            else
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
          ],
        ),
        child: Column(
          children: [
            // Icon with count badge
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: color.withOpacity(isSelected ? 0.2 : 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: color, size: 20),
                ),
                Positioned(
                  top: -4,
                  right: -6,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 1.5),
                    ),
                    constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                    child: Text(
                      '$count',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            // Label
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: isSelected ? color : AppTheme.textPrimary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            // Mini progress bar
            ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                value: (avgProgress / 100).clamp(0.0, 1.0),
                backgroundColor: color.withOpacity(0.1),
                valueColor: AlwaysStoppedAnimation<Color>(color),
                minHeight: 4,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              '${avgProgress.toStringAsFixed(0)}%',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: color.withOpacity(0.8),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Drawer menu item with icon, label, subtitle
/// Type info for formation badges
class _FormationTypeInfo {
  final String label;
  final IconData icon;
  final Color color;
  const _FormationTypeInfo(this.label, this.icon, this.color);
}

/// Drawer menu item with icon, label, subtitle
class _DrawerMenuItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  const _DrawerMenuItem({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Container(
        width: ResponsiveHelper.value<double>(context, phone: 40, tablet7: 46, tablet10: 50),
        height: ResponsiveHelper.value<double>(context, phone: 40, tablet7: 46, tablet10: 50),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: color, size: ResponsiveHelper.iconSize(context, 22)),
      ),
      title: Text(
        label,
        style: TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: ResponsiveHelper.sp(context, 14),
        ),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(
          color: Colors.grey.shade600,
          fontSize: ResponsiveHelper.sp(context, 11),
        ),
      ),
      trailing: Icon(
        Icons.arrow_forward_ios,
        size: ResponsiveHelper.iconSize(context, 14),
        color: Colors.grey.shade400,
      ),
      onTap: onTap,
    );
  }
}
