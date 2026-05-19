import 'package:get/get.dart';
import '../../../../core/usecases/usecase.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/utils/session_navigation_helper.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../domain/entities/dashboard_stats.dart';
import '../../domain/usecases/get_dashboard_stats.dart';
import '../../../progress/domain/entities/progress_entities.dart';
import '../../../progress/domain/repositories/progress_repository.dart';
import '../../../notifications/domain/repositories/notification_repository.dart';

/// Dashboard Controller
class DashboardController extends GetxController {
  final GetDashboardStatsUseCase getDashboardStatsUseCase;
  final ProgressRepository? progressRepository;
  final NotificationRepository? notificationsRepository;

  DashboardController({
    required this.getDashboardStatsUseCase,
    this.progressRepository,
    this.notificationsRepository,
  });

  // Observables
  final Rx<DashboardStats?> stats = Rx<DashboardStats?>(null);
  final RxBool isLoading = false.obs;
  final RxString errorMessage = ''.obs;
  final RxInt unreadNotificationsCount = 0.obs;

  // Calendar state
  final Rx<DateTime> focusedCalendarDay = DateTime.now().obs;
  final Rx<DateTime> selectedCalendarDay = DateTime.now().obs;
  final RxList<Session> allSessions = <Session>[].obs;
  final RxList<Session> selectedDateSessions = <Session>[].obs;
  
  // Missed sessions status
  final RxInt missedSessionsCount = 0.obs;
  final RxBool isStudentBlocked = false.obs;
  final RxString missedSessionsAlertTitle = ''.obs;
  final RxString missedSessionsAlertMessage = ''.obs;
  final RxString missedSessionsAlertType = ''.obs;
  final RxInt maxBeforeBlock = 10.obs;
  
  // Available formations to discover
  final RxList<Map<String, dynamic>> availableFormations = <Map<String, dynamic>>[].obs;
  final RxBool isLoadingFormations = false.obs;
  
  // Formation type filter for dashboard progress section
  // '' = all, 'batches', 'sessions', 'individuals'
  final RxString selectedTypeFilter = ''.obs;
  
  /// Set the type filter
  void setTypeFilter(String type) {
    selectedTypeFilter.value = selectedTypeFilter.value == type ? '' : type;
  }
  
  /// Get filtered formation progress based on selected type
  List<FormationProgress> get filteredFormationProgress {
    final all = stats.value?.formationProgress ?? [];
    if (selectedTypeFilter.value.isEmpty) return all;
    return all.where((f) => f.formationType == selectedTypeFilter.value).toList();
  }
  
  /// Get count by type
  int countByType(String type) {
    return (stats.value?.formationProgress ?? [])
        .where((f) => f.formationType == type)
        .length;
  }

  // Today's sessions getter for convenience (one per formation)
  List<TodaySessionInfo> get todaySessions => stats.value?.todaySessions ?? [];

  @override
  void onInit() {
    super.onInit();
    _initializeData();
  }
  
  /// Initialize dashboard data - load stats first, then sessions
  Future<void> _initializeData() async {
    await loadStats();
    await loadAllSessions();
    await loadUnreadNotificationsCount();
    await loadMissedSessionsStatus();
    await loadAvailableFormations();
  }
  
  /// Load unread notifications count
  Future<void> loadUnreadNotificationsCount() async {
    if (notificationsRepository == null) return;
    
    final result = await notificationsRepository!.getUnreadCount();
    result.fold(
      (failure) => null,
      (count) => unreadNotificationsCount.value = count,
    );
  }

  /// Load dashboard statistics
  Future<void> loadStats() async {
    isLoading.value = true;
    errorMessage.value = '';

    final result = await getDashboardStatsUseCase(const NoParams());

    result.fold(
      (failure) {
        // Show error message instead of mock data
        errorMessage.value = failure.message;
        stats.value = null;
        print('❌ Dashboard load failed: ${failure.message}');
      },
      (data) {
        // Use API data directly - no mock fallback
        stats.value = data;
        print('✅ Dashboard stats loaded: enrolled=${data.enrolledFormations}, completed=${data.completedFormations}');
        
        // Si l'utilisateur n'est inscrit dans aucune formation, rediriger vers les formations
        if (data.enrolledFormations == 0 && data.formationProgress.isEmpty) {
          Future.delayed(const Duration(milliseconds: 500), () {
            Get.toNamed(AppRoutes.formations);
          });
        }
      },
    );

    isLoading.value = false;
  }

  /// Load all sessions for calendar from enrolled formations
  Future<void> loadAllSessions() async {
    if (progressRepository == null) return;
    
    // Get sessions from the user's first enrolled formation
    // This is used for the dashboard calendar mini-view
    final dashboardData = stats.value;
    if (dashboardData == null) return;
    
    // Try to get formation ID from last opened session or formation progress
    String? formationId;
    if (dashboardData.lastOpenedSession != null) {
      formationId = dashboardData.lastOpenedSession!.formationId;
    } else if (dashboardData.formationProgress.isNotEmpty) {
      formationId = dashboardData.formationProgress.first.formationId;
    }
    
    if (formationId == null || formationId.isEmpty) return;
    
    final result = await progressRepository!.getSessions(formationId);
    result.fold(
      (failure) => null,
      (sessions) {
        // Assign virtual dates to sessions that don't have scheduled dates
        // Sessions are distributed starting from today, one per day
        final now = DateTime.now();
        final today = DateTime(now.year, now.month, now.day);
        
        final sessionsWithDates = <Session>[];
        int dayOffset = 0;
        
        for (final session in sessions) {
          final virtualDate = session.scheduledDate ?? 
              today.add(Duration(days: dayOffset));
          
          sessionsWithDates.add(session.copyWith(
            scheduledDate: virtualDate,
          ));
          dayOffset++;
        }
        
        allSessions.value = sessionsWithDates;
        _updateSelectedDateSessions();
        print('📅 Calendar loaded ${sessionsWithDates.length} sessions with virtual dates');
      },
    );
  }

  /// Get sessions for a specific day (used by calendar event loader)
  List<Session> getSessionsForDay(DateTime day) {
    return allSessions.where((session) {
      if (session.scheduledDate == null) return false;
      return session.scheduledDate!.year == day.year &&
          session.scheduledDate!.month == day.month &&
          session.scheduledDate!.day == day.day;
    }).toList();
  }

  /// Select a calendar day
  void selectCalendarDay(DateTime selectedDay, DateTime focusedDay) {
    selectedCalendarDay.value = selectedDay;
    focusedCalendarDay.value = focusedDay;
    _updateSelectedDateSessions();
  }

  /// Update sessions for the selected date
  void _updateSelectedDateSessions() {
    selectedDateSessions.value = getSessionsForDay(selectedCalendarDay.value);
  }

  /// Navigate to a specific today's session
  void goToTodaySession(TodaySessionInfo session) {
    // Use helper to navigate to correct page based on session type
    SessionNavigationHelper.navigateToSession(
      sessionId: session.sessionId,
      sessionType: session.sessionType,
    );
  }

  /// Refresh stats
  Future<void> refresh() async {
    await loadStats();
    await loadAllSessions();
    await loadMissedSessionsStatus();
    await loadAvailableFormations();
  }
  
  /// Load missed sessions status from backend
  Future<void> loadMissedSessionsStatus() async {
    try {
      final response = await ApiClient().get(ApiEndpoints.missedSessionsStatus);
      
      if (response.data != null && response.data['success'] == true) {
        final data = response.data['data'];
        missedSessionsCount.value = (data['missed_count'] as int?) ?? 0;
        isStudentBlocked.value = (data['is_blocked'] as bool?) ?? false;
        maxBeforeBlock.value = (data['max_before_block'] as int?) ?? 10;
        
        // Parse alert info
        final alert = data['alert'];
        if (alert != null && alert is Map) {
          missedSessionsAlertTitle.value = alert['title'] as String? ?? '';
          missedSessionsAlertMessage.value = alert['message'] as String? ?? '';
          missedSessionsAlertType.value = alert['type'] as String? ?? '';
        } else {
          missedSessionsAlertTitle.value = '';
          missedSessionsAlertMessage.value = '';
          missedSessionsAlertType.value = '';
        }
        
        print('📊 Missed sessions: ${missedSessionsCount.value}, blocked: ${isStudentBlocked.value}');
      }
    } catch (e) {
      print('⚠️ Failed to load missed sessions status: $e');
    }
  }
  
  /// Load available formations to discover
  Future<void> loadAvailableFormations() async {
    try {
      isLoadingFormations.value = true;
      final response = await ApiClient().get(ApiEndpoints.formations);
      
      if (response.data != null && response.data['success'] == true) {
        final dataField = response.data['data'];
        final List<dynamic> formationsList;
        if (dataField is Map) {
          formationsList = dataField['formations'] as List<dynamic>? ?? [];
        } else {
          formationsList = dataField as List<dynamic>? ?? [];
        }
        availableFormations.value = formationsList
            .map((f) => f as Map<String, dynamic>)
            .toList();
        print('✅ Loaded ${availableFormations.length} available formations');
      }
    } catch (e) {
      print('⚠️ Failed to load formations: $e');
    } finally {
      isLoadingFormations.value = false;
    }
  }
  
  /// Navigate to formation details
  void goToFormationDetails(String formationId) {
    Get.toNamed(AppRoutes.formationPreview.replaceFirst(':id', formationId));
  }
}

