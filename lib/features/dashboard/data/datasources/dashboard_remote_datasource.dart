import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../models/dashboard_stats_model.dart';
import '../../domain/entities/dashboard_stats.dart';

/// Dashboard Remote DataSource - Real API Implementation
abstract class DashboardRemoteDataSource {
  Future<DashboardStatsModel> getDashboardStats();
}

class DashboardRemoteDataSourceImpl implements DashboardRemoteDataSource {
  final ApiClient _apiClient;

  DashboardRemoteDataSourceImpl({ApiClient? apiClient}) 
      : _apiClient = apiClient ?? ApiClient();

  @override
  Future<DashboardStatsModel> getDashboardStats() async {
    final response = await _apiClient.get(ApiEndpoints.dashboard);
    final Map<String, dynamic> data = response.data;
    final bool success = data['success'] == true;
    if (!success) {
      throw Exception(data['message'] ?? 'Failed to load dashboard');
    }
    final stats = data['data'] as Map<String, dynamic>?;
    if (stats == null) {
      throw Exception('No data received');
    }
    // Parse formation progress
    List<FormationProgress> formationProgress = [];
    if (stats['formation_progress'] != null) {
      final progressList = stats['formation_progress'] as List;
      formationProgress = progressList.map((f) {
        final item = f as Map<String, dynamic>;
        // Clamp progress to 0-100%
        final rawProgress = (item['progress'] as num?)?.toDouble() ?? 0.0;
        final progressValue = rawProgress.clamp(0.0, 100.0);
        return FormationProgress(
          formationId: item['formation_id']?.toString() ?? '',
          title: item['title']?.toString() ?? '',
          thumbnail: item['thumbnail']?.toString(),
          progress: progressValue,
          completedSessions: (item['completed_sessions'] as int?) ?? 0,
          totalSessions: (item['total_sessions'] as int?) ?? 0,
          totalSteps: (item['total_steps'] as int?) ?? (item['total_sessions'] as int?) ?? 0,
          completedSteps: (item['completed_steps'] as int?) ?? (item['completed_sessions'] as int?) ?? 0,
          isNearCompletion: progressValue >= 75,
          formationType: item['type']?.toString() ?? '',
          typeStats: Map<String, dynamic>.from(item['type_stats'] as Map? ?? {}),
        );
      }).toList();
    }

    // Parse near completion formations
    List<FormationProgress> nearCompletion = [];
    if (stats['near_completion_formations'] != null) {
      final ncList = stats['near_completion_formations'] as List;
      nearCompletion = ncList.map((f) {
        final item = f as Map<String, dynamic>;
        // Clamp progress to 0-100%
        final rawProgress = (item['progress'] as num?)?.toDouble() ?? 0.0;
        return FormationProgress(
          formationId: item['formation_id']?.toString() ?? '',
          title: item['title']?.toString() ?? '',
          thumbnail: item['thumbnail']?.toString(),
          progress: rawProgress.clamp(0.0, 100.0),
          completedSessions: 0,
          totalSessions: 0,
          isNearCompletion: true,
          formationType: item['type']?.toString() ?? '',
        );
      }).toList();
    }

    // Parse last opened session (handle both null and false)
    LastSessionInfo? lastOpenedSession;
    final losData = stats['last_opened_session'];
    if (losData != null && losData is Map<String, dynamic>) {
      lastOpenedSession = LastSessionInfo(
        sessionId: losData['session_id']?.toString() ?? '',
        sessionTitle: losData['session_title']?.toString() ?? '',
        formationTitle: losData['formation_title']?.toString() ?? '',
        formationId: losData['formation_id']?.toString() ?? '',
        formationProgress: 0,
      );
    }

    // Parse today sessions (one per formation)
    List<TodaySessionInfoModel> todaySessions = [];
    if (stats['today_sessions'] != null) {
      final sessionsList = stats['today_sessions'] as List;
      todaySessions = sessionsList.map((s) => TodaySessionInfoModel.fromJson(
        s as Map<String, dynamic>
      )).toList();
    }

    // Recalculer l'avancement global comme la moyenne des pourcentages de chaque formation
    // C'est plus précis que de prendre la valeur de l'API qui peut être erronée
    double calculatedOverallProgress = 0.0;
    if (formationProgress.isNotEmpty) {
      final totalProgress = formationProgress.fold<double>(
        0.0, 
        (sum, fp) => sum + fp.progress
      );
      calculatedOverallProgress = (totalProgress / formationProgress.length).clamp(0.0, 100.0);
    }

    // Debug logging
    print('📊 Dashboard API data: enrolled=${stats['enrolled_formations']}, type=${stats['enrolled_formations'].runtimeType}');
    print('📊 Overall progress calculated: $calculatedOverallProgress% (from ${formationProgress.length} formations)');
    
    return DashboardStatsModel(
      enrolledFormations: (stats['enrolled_formations'] as int?) ?? 0,
      completedFormations: (stats['completed_formations'] as int?) ?? 0,
      certificatesEarned: (stats['certificates_earned'] as int?) ?? 0,
      pendingExams: (stats['pending_exams'] as int?) ?? 0,
      overallProgress: calculatedOverallProgress,
      nextSessionTitle: stats['next_session_title']?.toString(),
      nextSessionDate: stats['next_session_date'] != null 
          ? DateTime.tryParse(stats['next_session_date'].toString()) 
          : null,
      formationProgress: formationProgress,
      lastOpenedSession: lastOpenedSession,
      nearCompletionFormations: nearCompletion,
      totalLessons: (stats['total_lessons'] as int?) ?? 0,
      weeklyLessons: (stats['weekly_lessons'] as int?) ?? 0,
      todaySessions: todaySessions,
    );
  }
}
