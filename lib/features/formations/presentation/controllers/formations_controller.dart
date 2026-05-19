import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/usecases/usecase.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../domain/entities/formation.dart';
import '../../domain/usecases/formation_usecases.dart';

/// Formations Controller
class FormationsController extends GetxController {
  final GetFormationsUseCase getFormationsUseCase;
  final GetFormationDetailsUseCase getFormationDetailsUseCase;
  final SearchFormationsUseCase searchFormationsUseCase;
  final EnrollFormationUseCase enrollFormationUseCase;
  final GetEnrolledFormationsUseCase getEnrolledFormationsUseCase;
  final GetCategoriesUseCase getCategoriesUseCase;

  FormationsController({
    required this.getFormationsUseCase,
    required this.getFormationDetailsUseCase,
    required this.searchFormationsUseCase,
    required this.enrollFormationUseCase,
    required this.getEnrolledFormationsUseCase,
    required this.getCategoriesUseCase,
  });

  // Observables
  final RxList<Formation> formations = <Formation>[].obs;
  final RxList<Enrollment> enrolledFormations = <Enrollment>[].obs;
  final RxList<String> categories = <String>[].obs;
  final Rx<Formation?> selectedFormation = Rx<Formation?>(null);
  final RxBool isLoading = false.obs;
  final RxBool isEnrolling = false.obs;
  final RxString selectedCategory = 'الكل'.obs;
  final RxString selectedType = ''.obs; // '', 'batches', 'sessions', 'individuals'
  final RxString searchQuery = ''.obs;
  final RxString errorMessage = ''.obs;

  // Public preview data (for non-enrolled users)
  final RxList<Map<String, dynamic>> publicSessions = <Map<String, dynamic>>[].obs;
  final RxList<Map<String, dynamic>> publicCourses = <Map<String, dynamic>>[].obs;
  final RxList<Map<String, dynamic>> publicCalendarEvents = <Map<String, dynamic>>[].obs;
  final RxBool isLoadingPreview = false.obs;
  final RxBool isLoadingCalendar = false.obs;

  final searchController = TextEditingController();

  // Type options for dropdown
  static const List<Map<String, String>> typeOptions = [
    {'value': '', 'label': 'الكل'},
    {'value': 'batches', 'label': 'الدفعات'},
    {'value': 'sessions', 'label': 'الدورات'},
    {'value': 'individuals', 'label': 'تعلم بنفسك'},
  ];

  @override
  void onInit() {
    super.onInit();
    loadCategories();
    loadFormations();
    loadEnrolledFormations(); // Load enrolled formations for navigation checks
  }

  @override
  void onClose() {
    searchController.dispose();
    super.onClose();
  }

  /// Load categories
  Future<void> loadCategories() async {
    final result = await getCategoriesUseCase(const NoParams());
    result.fold(
      (failure) => null,
      (data) => categories.value = data,
    );
  }

  /// Load formations with optional type filter
  /// Excludes formations that the user is already enrolled in
  Future<void> loadFormations() async {
    isLoading.value = true;
    errorMessage.value = '';

    // First ensure enrolled formations are loaded
    if (enrolledFormations.isEmpty && _allEnrolledFormations.isEmpty) {
      await _loadEnrolledFormationsQuietly();
    }

    final category = selectedCategory.value == 'الكل' ? null : selectedCategory.value;
    final type = selectedType.value.isEmpty ? null : selectedType.value;
    final result = await getFormationsUseCase(GetFormationsParams(category: category, type: type));

    result.fold(
      (failure) => errorMessage.value = failure.message,
      (data) {
        // Filter out formations user is already enrolled in
        final enrolledIds = _allEnrolledFormations.isNotEmpty 
            ? _allEnrolledFormations.map((e) => e.formationId).toSet()
            : enrolledFormations.map((e) => e.formationId).toSet();
        
        final now = DateTime.now();
        final today = DateTime(now.year, now.month, now.day);

        formations.value = data.where((f) {
          // Exclude already enrolled formations
          if (enrolledIds.contains(f.id)) return false;

          // Filter by registration dates:
          // If both dates are set, today must be within [startRegisterDate, endRegisterDate]
          // If only one date is set, check only that bound
          // If neither date is set, show the formation (no restriction)
          final start = f.startRegisterDate;
          final end = f.endRegisterDate;

          if (start != null && today.isBefore(DateTime(start.year, start.month, start.day))) {
            return false; // Registration hasn't started yet
          }
          if (end != null && today.isAfter(DateTime(end.year, end.month, end.day))) {
            return false; // Registration period has ended
          }

          return true;
        }).toList();
      },
    );

    isLoading.value = false;
  }

  /// Load enrolled formations without affecting UI loading state
  Future<void> _loadEnrolledFormationsQuietly() async {
    final result = await getEnrolledFormationsUseCase(const GetEnrolledFormationsParams());
    result.fold(
      (failure) => null,
      (data) {
        _allEnrolledFormations.value = data;
        if (enrolledFormations.isEmpty) {
          enrolledFormations.value = data;
        }
      },
    );
  }

  /// Select type filter
  void selectType(String type) {
    selectedType.value = type;
    searchController.clear();
    searchQuery.value = '';
    loadFormations();
  }

  /// Search formations
  Future<void> search(String query) async {
    if (query.isEmpty) {
      loadFormations();
      return;
    }

    isLoading.value = true;
    searchQuery.value = query;

    final result = await searchFormationsUseCase(query);

    result.fold(
      (failure) => errorMessage.value = failure.message,
      (data) => formations.value = data,
    );

    isLoading.value = false;
  }

  /// Select category
  void selectCategory(String category) {
    selectedCategory.value = category;
    searchController.clear();
    searchQuery.value = '';
    loadFormations();
  }

  /// Load formation details without navigation (for pages that need data only)
  Future<void> loadFormationDetails(String formationId) async {
    isLoading.value = true;

    final result = await getFormationDetailsUseCase(formationId);

    result.fold(
      (failure) {
        Get.snackbar('خطأ', failure.message);
      },
      (formation) {
        selectedFormation.value = formation;
      },
    );

    isLoading.value = false;
  }

  /// Navigate to formation details - checks enrollment status
  Future<void> goToDetails(String formationId) async {
    isLoading.value = true;

    final result = await getFormationDetailsUseCase(formationId);

    result.fold(
      (failure) {
        Get.snackbar('خطأ', failure.message);
      },
      (formation) {
        selectedFormation.value = formation;
        // Check if user is enrolled - navigate to appropriate page
        if (isEnrolledIn(formationId)) {
          Get.toNamed(AppRoutes.myFormationDetails.replaceFirst(':id', formationId));
        } else {
          // Load preview data before navigating
          loadPublicPreviewData(formationId);
          Get.toNamed(AppRoutes.formationDetails.replaceFirst(':id', formationId));
        }
      },
    );

    isLoading.value = false;
  }

  /// Enroll in formation
  Future<void> enroll(String formationId) async {
    isEnrolling.value = true;

    final result = await enrollFormationUseCase(formationId);

    result.fold(
      (failure) {
        Get.snackbar(
          'خطأ',
          failure.message,
          backgroundColor: Colors.red.shade100,
          colorText: Colors.red.shade900,
        );
      },
      (_) {
        Get.snackbar(
          'تم التسجيل بنجاح! 🎉',
          'تم تسجيلك في هذه الدورة',
          backgroundColor: Colors.green.shade100,
          colorText: Colors.green.shade900,
        );
        // Reload enrolled formations list
        loadEnrolledFormations();
        // Navigate to my-formations details page
        Get.offNamed(AppRoutes.myFormationDetails.replaceFirst(':id', formationId));
      },
    );

    isEnrolling.value = false;
  }

  // Type filter for enrolled formations page
  final RxString selectedEnrolledType = ''.obs;
  
  // Store all enrolled formations for client-side filtering
  final RxList<Enrollment> _allEnrolledFormations = <Enrollment>[].obs;

  /// Load enrolled formations with optional type filter
  Future<void> loadEnrolledFormations() async {
    isLoading.value = true;

    final type = selectedEnrolledType.value.isEmpty ? null : selectedEnrolledType.value;
    final result = await getEnrolledFormationsUseCase(GetEnrolledFormationsParams(type: type));

    result.fold(
      (failure) => errorMessage.value = failure.message,
      (data) {
        // Store all data if no filter, or if filter applied, still keep a copy
        if (type == null || type.isEmpty) {
          _allEnrolledFormations.value = data;
        }
        
        // If backend didn't filter properly (e.g., server not restarted), do client-side filtering
        if (type != null && type.isNotEmpty && data.isNotEmpty) {
          final filteredData = data.where((e) => e.formationType == type).toList();
          // If filtering reduced the list, use filtered. Otherwise, use as-is (backend worked)
          enrolledFormations.value = filteredData.isEmpty && data.isNotEmpty 
              ? data.where((e) => e.formationType == type).toList()
              : filteredData.isEmpty ? data : filteredData;
        } else {
          enrolledFormations.value = data;
        }
      },
    );

    isLoading.value = false;
  }

  /// Select type filter for enrolled formations
  void selectEnrolledType(String type) {
    selectedEnrolledType.value = type;
    
    // Try client-side filtering first if we have cached data
    if (_allEnrolledFormations.isNotEmpty) {
      if (type.isEmpty) {
        enrolledFormations.value = _allEnrolledFormations.toList();
      } else {
        final filtered = _allEnrolledFormations.where((e) => e.formationType == type).toList();
        enrolledFormations.value = filtered;
      }
    }
    
    // Also reload from server
    loadEnrolledFormations();
  }

  /// Refresh formations
  Future<void> refresh() async {
    await loadFormations();
  }

  /// Check if enrolled in formation
  bool isEnrolledIn(String formationId) {
    return enrolledFormations.any((e) => e.formationId == formationId);
  }

  // ===========================================================================
  // PUBLIC PREVIEW DATA (for non-enrolled users)
  // ===========================================================================

  /// Load public preview data for formation (sessions + courses without auth)
  Future<void> loadPublicPreviewData(String formationId) async {
    isLoadingPreview.value = true;
    
    // Determine formation type before loading (selectedFormation may already be set)
    final formationType = selectedFormation.value?.type.name ?? '';
    final isIndividuals = formationType == 'individuals';
    
    final futures = [
      loadPublicSessions(formationId),
      loadPublicCourses(formationId),
      // Individuals have no calendar — skip the API call
      if (!isIndividuals) loadPublicCalendarEvents(formationId),
    ];
    
    await Future.wait(futures);
    isLoadingPreview.value = false;
  }


  /// Load public calendar events (sessions + tests) for preview
  Future<void> loadPublicCalendarEvents(String formationId) async {
    isLoadingCalendar.value = true;
    try {
      final apiClient = ApiClient();
      final response = await apiClient.get(ApiEndpoints.formationCalendar(formationId));
      if (response.statusCode == 200 && response.data['success'] == true) {
        final events = response.data['data']['events'] as List<dynamic>? ?? 
                      response.data['data'] as List<dynamic>? ?? [];
        
        final mappedEvents = events.map((e) => e as Map<String, dynamic>).toList();
        // Sort by date
        mappedEvents.sort((a, b) {
          final dateA = DateTime.tryParse(a['date']?.toString() ?? '') ?? DateTime(2099);
          final dateB = DateTime.tryParse(b['date']?.toString() ?? '') ?? DateTime(2099);
          return dateA.compareTo(dateB);
        });
        publicCalendarEvents.value = mappedEvents;
      } else {
        publicCalendarEvents.clear();
      }
    } catch (e) {
      publicCalendarEvents.clear();
    } finally {
      isLoadingCalendar.value = false;
    }
  }

  /// Load public sessions for formation preview (no auth required)
  Future<void> loadPublicSessions(String formationId) async {
    try {
      final apiClient = ApiClient();
      final response = await apiClient.get(
        ApiEndpoints.formationPublicSessions(formationId),
      );

      final data = response.data;
      if (data['success'] == true && data['data'] != null) {
        final sessions = data['data']['sessions'] as List? ?? [];
        publicSessions.value = sessions
            .map((s) => s as Map<String, dynamic>)
            .toList();
      } else {
        publicSessions.clear();
      }
    } catch (e) {
      publicSessions.clear();
    }
  }

  /// Load public courses for formation preview (no auth required)
  Future<void> loadPublicCourses(String formationId) async {
    try {
      final apiClient = ApiClient();
      final response = await apiClient.get(
        ApiEndpoints.formationPublicCourses(formationId),
      );

      final data = response.data;
      if (data['success'] == true && data['data'] != null) {
        final courses = data['data']['courses'] as List? ?? [];
        publicCourses.value = courses
            .map((c) => c as Map<String, dynamic>)
            .toList();
      } else {
        publicCourses.clear();
      }
    } catch (e) {
      publicCourses.clear();
    }
  }
}
