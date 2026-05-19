import 'dart:convert';
import 'package:get_storage/get_storage.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/services/auth_service.dart';
import '../models/user_model.dart';

/// Auth Local DataSource for caching
/// Uses AuthService singleton for student ID management (simplified, no JWT)
abstract class AuthLocalDataSource {
  Future<void> cacheUser(UserModel user);
  Future<UserModel?> getCachedUser();
  Future<void> cacheStudentId(String studentId);
  String? getStudentId();
  Future<void> clearCache();
  
  // Remember Me functionality
  Future<void> setRememberMe(bool value, String? email);
  bool getRememberMe();
  String? getRememberedEmail();
  
  // First Login Detection
  bool isFirstLogin();
  Future<void> setHasLoggedInBefore();
}

class AuthLocalDataSourceImpl implements AuthLocalDataSource {
  final GetStorage _storage;
  final AuthService _authService = AuthService();

  AuthLocalDataSourceImpl(this._storage);

  @override
  Future<void> cacheUser(UserModel user) async {
    await _storage.write(AppConstants.userKey, jsonEncode(user.toJson()));
  }

  @override
  Future<UserModel?> getCachedUser() async {
    final jsonString = _storage.read<String>(AppConstants.userKey);
    if (jsonString == null) return null;
    
    try {
      final jsonMap = jsonDecode(jsonString) as Map<String, dynamic>;
      return UserModel.fromJson(jsonMap);
    } catch (e) {
      throw CacheException(message: 'Failed to parse cached user');
    }
  }

  @override
  Future<void> cacheStudentId(String studentId) async {
    // Use AuthService to save student ID (saves to memory AND storage)
    await _authService.saveStudentId(studentId: studentId);
    print('🔑 AuthLocalDataSource: Student ID cached via AuthService');
  }

  @override
  String? getStudentId() {
    // Use AuthService for fast in-memory access
    return _authService.studentId;
  }

  @override
  Future<void> clearCache() async {
    // Clear auth via AuthService
    await _authService.clear();
    // Clear Remember Me data
    await _storage.remove(AppConstants.rememberMeKey);
    await _storage.remove(AppConstants.rememberedEmailKey);
  }

  // ===== Remember Me Methods =====

  @override
  Future<void> setRememberMe(bool value, String? email) async {
    await _storage.write(AppConstants.rememberMeKey, value);
    if (value && email != null) {
      await _storage.write(AppConstants.rememberedEmailKey, email);
    } else if (!value) {
      await _storage.remove(AppConstants.rememberedEmailKey);
    }
  }

  @override
  bool getRememberMe() {
    return _storage.read<bool>(AppConstants.rememberMeKey) ?? false;
  }

  @override
  String? getRememberedEmail() {
    if (getRememberMe()) {
      return _storage.read<String>(AppConstants.rememberedEmailKey);
    }
    return null;
  }

  // ===== First Login Detection =====

  @override
  bool isFirstLogin() {
    return _storage.read<bool>(AppConstants.hasLoggedInBeforeKey) != true;
  }

  @override
  Future<void> setHasLoggedInBefore() async {
    await _storage.write(AppConstants.hasLoggedInBeforeKey, true);
  }
}
