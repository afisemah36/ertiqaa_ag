import '../network/api_client.dart';
import '../network/api_endpoints.dart';

/// Service dédié à la gestion des évaluations
/// Quiz de séance, Test de phase, Test de niveau, Examen final
class AssessmentService {
  final ApiClient _apiClient;
  static AssessmentService? _instance;
  AssessmentService._internal() : _apiClient = ApiClient();
  factory AssessmentService() {
    _instance ??= AssessmentService._internal();
    return _instance!;
  }

  /// Récupérer ou générer un quiz de séance
  Future<Map<String, dynamic>> getSeanceQuiz(String seanceId) async {
    final response = await _apiClient.get(ApiEndpoints.assessmentSeance(seanceId));
    final data = response.data;
    if (data['success'] != true) {
      throw Exception(data['message'] ?? 'Failed to get seance quiz');
    }
    return data['data'] as Map<String, dynamic>;
  }

  /// Récupérer ou générer un test de phase
  Future<Map<String, dynamic>> getPhaseTest(String phaseId) async {
    final response = await _apiClient.get(ApiEndpoints.assessmentPhase(phaseId));
    
    final data = response.data;
    if (data['success'] != true) {
      throw Exception(data['message'] ?? 'Failed to get phase test');
    }
    
    return data['data'] as Map<String, dynamic>;
  }

  /// Récupérer ou générer un test de niveau
  Future<Map<String, dynamic>> getLevelTest(String levelId) async {
    final response = await _apiClient.get(ApiEndpoints.assessmentLevel(levelId));
    
    final data = response.data;
    if (data['success'] != true) {
      throw Exception(data['message'] ?? 'Failed to get level test');
    }
    
    return data['data'] as Map<String, dynamic>;
  }

  /// Récupérer ou générer un examen final
  Future<Map<String, dynamic>> getFinalExam(String formationId) async {
    final response = await _apiClient.get(ApiEndpoints.assessmentFinalExam(formationId));
    
    final data = response.data;
    if (data['success'] != true) {
      throw Exception(data['message'] ?? 'Failed to get final exam');
    }
    
    return data['data'] as Map<String, dynamic>;
  }

  /// Soumettre une réponse individuelle
  Future<Map<String, dynamic>> submitAnswer(String assessmentId, String questionId, String answer) async {
    final response = await _apiClient.post(
      ApiEndpoints.assessmentSubmitAnswer(assessmentId),
      data: {
        'question_id': questionId,
        'answer': answer,
      },
    );
    
    final data = response.data;
    if (data['success'] != true) {
      throw Exception(data['message'] ?? 'Failed to submit answer');
    }
    
    return data['data'] as Map<String, dynamic>;
  }

  /// Soumettre toutes les réponses et terminer l'évaluation
  Future<Map<String, dynamic>> submitAssessment(String assessmentId, Map<String, String> answers) async {
    final response = await _apiClient.post(
      ApiEndpoints.assessmentSubmit(assessmentId),
      data: {
        'answers': answers,
      },
    );
    
    final data = response.data;
    if (data['success'] != true) {
      throw Exception(data['message'] ?? 'Failed to submit assessment');
    }
    
    return data['data'] as Map<String, dynamic>;
  }

  /// Récupérer le résultat d'une évaluation
  Future<Map<String, dynamic>> getResult(String assessmentId) async {
    final response = await _apiClient.get(ApiEndpoints.assessmentResult(assessmentId));
    
    final data = response.data;
    if (data['success'] != true) {
      throw Exception(data['message'] ?? 'Failed to get result');
    }
    
    return data['data'] as Map<String, dynamic>;
  }

  /// Récupérer l'historique des évaluations
  Future<Map<String, dynamic>> getHistory({String? type}) async {
    String endpoint = ApiEndpoints.assessmentHistory;
    if (type != null) {
      endpoint = '$endpoint?type=$type';
    }
    
    final response = await _apiClient.get(endpoint);
    
    final data = response.data;
    if (data['success'] != true) {
      return {'assessments': []};
    }
    
    return data['data'] as Map<String, dynamic>;
  }

  /// Méthode utilitaire pour obtenir une évaluation selon le type
  Future<Map<String, dynamic>> getAssessment(String type, String id) async {
    switch (type) {
      case 'seance':
        return getSeanceQuiz(id);
      case 'phase':
        return getPhaseTest(id);
      case 'level':
        return getLevelTest(id);
      case 'final':
        return getFinalExam(id);
      default:
        throw Exception('Unknown assessment type: $type');
    }
  }
}
