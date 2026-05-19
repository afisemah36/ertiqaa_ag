import 'dart:convert';
import 'package:get_storage/get_storage.dart';
import '../constants/app_constants.dart';

/// Global Authentication Service - Singleton pattern
/// Manages student ID in memory for fast access across all pages
/// (Simplified version without JWT tokens)
class AuthService {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  // Student ID stored in memory for fast access
  String? _studentId;
  Map<String, dynamic>? _userData;
  
  // Getter for checking auth status
  bool get isAuthenticated => _studentId != null && _studentId!.isNotEmpty;
  String? get studentId => _studentId;
  Map<String, dynamic>? get userData => _userData;

  /// Initialize from storage - call this at app startup
  Future<void> init() async {
    final storage = GetStorage();
    _studentId = storage.read<String>(AppConstants.studentIdKey);
    
    final userJson = storage.read<String>(AppConstants.userKey);
    if (userJson != null) {
      try {
        _userData = jsonDecode(userJson) as Map<String, dynamic>?;
      } catch (e) {
        print('AuthService: Failed to parse user data: $e');
      }
    }
    
    print('🔐 AuthService initialized:');
    print('   - StudentId: ${_studentId ?? "None"}');
    print('   - isAuthenticated: $isAuthenticated');
  }

  /// Save student ID and user data after login/register
  Future<void> saveStudentId({
    required String studentId,
    Map<String, dynamic>? user,
  }) async {
    final storage = GetStorage();
    
    // Save to memory first (immediate access)
    _studentId = studentId;
    _userData = user;
    
    // Then persist to storage
    await storage.write(AppConstants.studentIdKey, studentId);
    
    if (user != null) {
      await storage.write(AppConstants.userKey, jsonEncode(user));
    }
    
    print('🔐 AuthService: Student ID saved');
    print('   - StudentId: $studentId');
    print('   - isAuthenticated: $isAuthenticated');
  }

  /// Clear all auth data on logout
  Future<void> clear() async {
    final storage = GetStorage();
    
    // Clear memory
    _studentId = null;
    _userData = null;
    
    // Clear storage
    await storage.remove(AppConstants.studentIdKey);
    await storage.remove(AppConstants.userKey);
    
    print('🔐 AuthService: Cleared all auth data');
  }
}
