import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../models/user_model.dart';

/// Exception thrown when a student account is blocked
class AccountBlockedException implements Exception {
  final String message;
  AccountBlockedException(this.message);
  
  @override
  String toString() => 'AccountBlockedException: $message';
}

/// Result of forgot password request
class ForgotPasswordResult {
  final bool exists;
  final String? maskedEmail;
  final int? expiresIn;
  final String message;
  final String? debugCode; // Code de debug pour vérification locale

  ForgotPasswordResult({
    required this.exists,
    this.maskedEmail,
    this.expiresIn,
    required this.message,
    this.debugCode,
  });
}

/// Auth Remote DataSource - Real API Implementation
/// (Simplified version without JWT tokens - uses student_id)
abstract class AuthRemoteDataSource {
  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  });
  
  Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String password,
    String? phone,
    String? nationality,
    String? residenceCountry,
    String? birthDate,
    String? gender,
  });
  
  Future<void> logout();
  
  Future<ForgotPasswordResult> forgotPassword({required String email});
  
  Future<String> verifyResetCode({required String email, required String code});
  
  Future<void> resetPassword({required String token, required String password, String? email});
}

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  final ApiClient _apiClient;

  AuthRemoteDataSourceImpl({ApiClient? apiClient}) 
      : _apiClient = apiClient ?? ApiClient();

  @override
  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    final response = await _apiClient.post(
      ApiEndpoints.login,
      data: {
        'email': email,
        'password': password,
      },
    );

    final data = response.data;
    if (data['success'] != true) {
      // Vérifier si le compte est bloqué
      final errors = data['errors'];
      if (errors != null && errors is Map && errors['is_blocked'] == true) {
        final blockMessage = errors['block_message'];
        final message = blockMessage != null && blockMessage is Map
            ? blockMessage['message'] as String? ?? data['message']
            : data['message'] ?? 'Account blocked';
        throw AccountBlockedException(message);
      }
      throw Exception(data['message'] ?? 'Login failed');
    }

    final userData = data['data'];
    // Backend now returns student_id instead of tokens
    return {
      'student_id': userData['student_id'],
      'user': UserModel(
        id: userData['user']['id'],
        email: userData['user']['email'],
        name: userData['user']['name'],
        phone: userData['user']['phone'],
        avatar: userData['user']['avatar'],
        createdAt: userData['user']['created_at'] != null 
            ? DateTime.parse(userData['user']['created_at']) 
            : DateTime.now(),
        lastLogin: userData['user']['last_login'] != null 
            ? DateTime.parse(userData['user']['last_login']) 
            : DateTime.now(),
      ).toJson(),
    };
  }

  @override
  Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String password,
    String? phone,
    String? nationality,
    String? residenceCountry,
    String? birthDate,
    String? gender,
  }) async {
    final response = await _apiClient.post(
      ApiEndpoints.register,
      data: {
        'name': name,
        'email': email,
        'password': password,
        'password_confirmation': password,
        if (phone != null) 'phone': phone,
        if (nationality != null) 'nationality': nationality,
        if (residenceCountry != null) 'residence_country': residenceCountry,
        if (birthDate != null) 'birth_date': birthDate,
        if (gender != null) 'gender': gender,
      },
    );

    final data = response.data;
    if (data['success'] != true) {
      throw Exception(data['message'] ?? 'Registration failed');
    }

    final userData = data['data'];
    // Backend now returns student_id instead of tokens
    return {
      'student_id': userData['student_id'],
      'user': UserModel(
        id: userData['user']['id'],
        email: userData['user']['email'],
        name: userData['user']['name'],
        phone: userData['user']['phone'],
        avatar: userData['user']['avatar'],
        createdAt: userData['user']['created_at'] != null 
            ? DateTime.parse(userData['user']['created_at']) 
            : DateTime.now(),
        lastLogin: DateTime.now(),
      ).toJson(),
    };
  }

  @override
  Future<void> logout() async {
    try {
      await _apiClient.post(ApiEndpoints.logout);
    } catch (e) {
      // Ignore errors on logout - clear local data anyway
    }
    await _apiClient.clearAuth();
  }

  @override
  Future<ForgotPasswordResult> forgotPassword({required String email}) async {
    final response = await _apiClient.post(
      ApiEndpoints.forgotPassword,
      data: {'email': email},
    );

    final data = response.data;
    if (data['success'] != true) {
      throw Exception(data['message'] ?? 'Failed to send reset code');
    }

    final resultData = data['data'];
    final debugCode = resultData['debug_code']?.toString();
    print('forgotPassword - Debug code received: $debugCode');
    
    return ForgotPasswordResult(
      exists: resultData['exists'] ?? false,
      maskedEmail: resultData['email'],
      expiresIn: resultData['expires_in'],
      message: data['message'] ?? '',
      debugCode: debugCode,
    );
  }

  @override
  Future<String> verifyResetCode({required String email, required String code}) async {
    print('API verifyResetCode - Sending: email="$email", code="$code"');
    
    final response = await _apiClient.post(
      ApiEndpoints.verifyResetCode,
      data: {
        'email': email,
        'code': code,
      },
    );

    print('API verifyResetCode - Response: ${response.data}');

    final data = response.data;
    if (data['success'] != true) {
      throw Exception(data['message'] ?? 'Invalid verification code');
    }

    final resultData = data['data'];
    return resultData['reset_token'] as String;
  }

  @override
  Future<void> resetPassword({required String token, required String password, String? email}) async {
    final requestData = {
      'token': token,
      'password': password,
    };
    if (email != null) {
      requestData['email'] = email;
    }
    
    final response = await _apiClient.post(
      ApiEndpoints.resetPassword,
      data: requestData,
    );

    final data = response.data;
    if (data['success'] != true) {
      throw Exception(data['message'] ?? 'Failed to reset password');
    }
  }
}
