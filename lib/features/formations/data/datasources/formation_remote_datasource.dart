import 'package:flutter/foundation.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../models/formation_model.dart';
import '../../domain/entities/formation.dart';

/// Source de données distantes pour les formations - Real API
abstract class FormationRemoteDataSource {
  Future<List<FormationModel>> getFormations({String? category, String? type});
  Future<FormationModel> getFormationDetails(String id);
  Future<List<FormationModel>> searchFormations(String query);
  Future<void> enrollInFormation(String formationId);
  Future<List<EnrollmentModel>> getEnrolledFormations({String? type});
  Future<List<String>> getCategories();
  Future<List<ReviewModel>> getReviews(String formationId);
}

class FormationRemoteDataSourceImpl implements FormationRemoteDataSource {
  final ApiClient _apiClient;

  FormationRemoteDataSourceImpl({ApiClient? apiClient}) 
      : _apiClient = apiClient ?? ApiClient();

  @override
  Future<List<FormationModel>> getFormations({String? category, String? type}) async {
    final queryParams = <String, dynamic>{};
    if (category != null && category.isNotEmpty && category != 'الكل') {
      queryParams['category'] = category;
    }
    if (type != null && type.isNotEmpty) {
      queryParams['type'] = type;
    }

    final response = await _apiClient.get(
      ApiEndpoints.formations,
      queryParameters: queryParams.isNotEmpty ? queryParams : null,
    );

    final Map<String, dynamic> data = response.data;
    if (data['success'] != true) {
      throw Exception(data['message'] ?? 'Failed to load formations');
    }

    final formationsData = data['data']['formations'] as List?;
    if (formationsData == null) {
      return [];
    }

    final formations = <FormationModel>[];
    for (final json in formationsData) {
      try {
        if (json == null) continue;
        if (json is Map<String, dynamic> && json['id'] != null) {
          formations.add(FormationModel.fromJson(json));
        }
      } catch (e) {
        debugPrint('⚠️ Failed to parse formation: $e | JSON: $json');
      }
    }
    
    return formations;
  }

  @override
  Future<FormationModel> getFormationDetails(String id) async {
    final response = await _apiClient.get(ApiEndpoints.formationDetails(id));

    final Map<String, dynamic> data = response.data;
    if (data['success'] != true) {
      throw Exception(data['message'] ?? 'Formation not found');
    }

    // API returns formation directly in data['data']
    final formationData = data['data'] as Map<String, dynamic>;
    return FormationModel.fromJson(formationData);
  }

  @override
  Future<List<FormationModel>> searchFormations(String query) async {
    final response = await _apiClient.get(
      ApiEndpoints.searchFormations,
      queryParameters: {'q': query},
    );

    final data = response.data;
    if (data['success'] != true) {
      return [];
    }

    final formationsData = data['data']['formations'] as List?;
    if (formationsData == null) {
      return [];
    }

    final formations = <FormationModel>[];
    for (final json in formationsData) {
      try {
        if (json is Map<String, dynamic> && json['id'] != null) {
          formations.add(FormationModel.fromJson(json));
        }
      } catch (e) {
        debugPrint('⚠️ Failed to parse search formation: $e | JSON: $json');
      }
    }
    return formations;
  }

  @override
  Future<void> enrollInFormation(String formationId) async {
    print('📝 [PROGRESSION] Inscription à la formation: $formationId');
    final response = await _apiClient.post(ApiEndpoints.enroll(formationId));

    final data = response.data;
    if (data['success'] != true) {
      print('❌ [PROGRESSION] Échec inscription: ${data['message']}');
      throw Exception(data['message'] ?? 'Failed to enroll');
    }
    print('✅ [PROGRESSION] Inscription réussie à la formation: $formationId');
  }

  @override
  Future<List<EnrollmentModel>> getEnrolledFormations({String? type}) async {
    final queryParams = <String, dynamic>{};
    if (type != null && type.isNotEmpty) {
      queryParams['type'] = type;
    }
    
    final response = await _apiClient.get(
      ApiEndpoints.enrolledFormations,
      queryParameters: queryParams.isNotEmpty ? queryParams : null,
    );

    final data = response.data;
    if (data['success'] != true) {
      throw Exception(data['message'] ?? 'Failed to load enrollments');
    }

    final formationsData = data['data']?['formations'];
    if (formationsData == null || formationsData is! List) {
      return [];
    }

    final enrollments = <EnrollmentModel>[];
    for (final json in formationsData) {
      try {
        enrollments.add(EnrollmentModel.fromJson(json as Map<String, dynamic>));
      } catch (e) {
        debugPrint('⚠️ Failed to parse enrollment: $e | JSON: $json');
      }
    }
    
    return enrollments;
  }

  @override
  Future<List<String>> getCategories() async {
    final response = await _apiClient.get(ApiEndpoints.searchCategories);

    final data = response.data;
    if (data['success'] != true) {
      return ['الكل'];
    }

    final categories = ['الكل'];
    for (var cat in (data['data']['categories'] as List)) {
      categories.add(cat['name'] as String);
    }
    return categories;
  }

  @override
  Future<List<ReviewModel>> getReviews(String formationId) async {
    final response = await _apiClient.get(ApiEndpoints.formationReviews(formationId));

    final data = response.data;
    if (data['success'] != true) {
      return [];
    }

    final reviews = (data['data']['reviews'] as List)
        .map((json) => ReviewModel.fromJson(json))
        .toList();
    return reviews;
  }
}