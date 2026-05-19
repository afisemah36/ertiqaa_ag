import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../routes/app_routes.dart';
import '../services/auth_service.dart';

/// Middleware to protect authenticated routes
/// Uses AuthService singleton for fast student ID check (in-memory)
class AuthMiddleware extends GetMiddleware {
  @override
  int? get priority => 1;

  @override
  RouteSettings? redirect(String? route) {
    final authService = AuthService();
    
    print('🔐 AuthMiddleware: Checking route $route');
    print('🔐 AuthMiddleware: studentId = ${authService.studentId}');
    
    // Fast in-memory check
    if (!authService.isAuthenticated) {
      print('🔐 AuthMiddleware: No student ID, redirecting to login');
      return const RouteSettings(name: AppRoutes.login);
    }

    print('✅ AuthMiddleware: Access granted to $route');
    return null;
  }
}

