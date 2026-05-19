import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../models/profile_model.dart';

abstract class ProfileRemoteDataSource {
  Future<ProfileModel> getProfile();
  Future<ProfileModel> updateProfile({required String name, String? phone});
  Future<String> uploadAvatar(String filePath);
}

class ProfileRemoteDataSourceImpl implements ProfileRemoteDataSource {
  final ApiClient _apiClient;

  ProfileRemoteDataSourceImpl({ApiClient? apiClient}) 
      : _apiClient = apiClient ?? ApiClient();

  @override
  Future<ProfileModel> getProfile() async {
    final response = await _apiClient.get(ApiEndpoints.profile);

    final data = response.data;
    if (data['success'] != true) {
      throw Exception(data['message'] ?? 'Failed to load profile');
    }

    final profile = data['data']['profile'];
    return ProfileModel(
      id: profile['id'] ?? '',
      email: profile['email'] ?? '',
      name: profile['name'] ?? '',
      phone: profile['phone'],
      avatar: profile['avatar'],
      createdAt: profile['created_at'] != null 
          ? DateTime.parse(profile['created_at']) 
          : DateTime.now(),
      lastLogin: profile['last_login'] != null 
          ? DateTime.parse(profile['last_login']) 
          : DateTime.now(),
      enrolledCount: profile['enrolled_count'] ?? 0,
      completedCount: profile['completed_count'] ?? 0,
      certificatesCount: profile['certificates_count'] ?? 0,
    );
  }

  @override
  Future<ProfileModel> updateProfile({required String name, String? phone}) async {
    final response = await _apiClient.post(
      ApiEndpoints.updateProfile,
      data: {
        'name': name,
        if (phone != null) 'phone': phone,
      },
    );

    final data = response.data;
    if (data['success'] != true) {
      throw Exception(data['message'] ?? 'Failed to update profile');
    }

    return getProfile();
  }

  @override
  Future<String> uploadAvatar(String filePath) async {
    // TODO: Implement file upload when needed
    throw UnimplementedError('Avatar upload not implemented yet');
  }
}
