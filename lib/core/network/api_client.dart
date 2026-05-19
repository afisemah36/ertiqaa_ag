import 'dart:io';
import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:flutter/foundation.dart' show kIsWeb, kDebugMode;
import '../constants/app_constants.dart';
import '../error/exceptions.dart';
import '../services/auth_service.dart';

/// Helper function to create a Dio instance with SSL bypass for development
/// This should be used throughout the app instead of Dio() directly
Dio createSecureDio() {
  final dio = Dio();
  
  // Bypass SSL certificate validation ONLY in debug mode
  if (!kIsWeb && kDebugMode) {
    (dio.httpClientAdapter as IOHttpClientAdapter).createHttpClient = () {
      final client = HttpClient();
      client.badCertificateCallback = (X509Certificate cert, String host, int port) => true;
      return client;
    };
  }
  
  return dio;
}

/// Centralized API Client with Dio
/// Uses AuthService singleton for student ID management (simplified, no JWT)
class ApiClient {
  late final Dio _dio;
  final AuthService _authService = AuthService();

  ApiClient() {
    _dio = Dio(
      BaseOptions(
        baseUrl: AppConstants.baseUrl,
        connectTimeout: Duration(milliseconds: AppConstants.connectionTimeout),
        receiveTimeout: Duration(milliseconds: AppConstants.receiveTimeout),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    // Bypass SSL certificate validation ONLY in debug mode
    if (!kIsWeb && kDebugMode) {
      (_dio.httpClientAdapter as IOHttpClientAdapter).createHttpClient = () {
        final client = HttpClient();
        client.badCertificateCallback = (X509Certificate cert, String host, int port) => true;
        return client;
      };
    }

    _dio.interceptors.add(_authInterceptor());
    _dio.interceptors.add(_loggingInterceptor());
  }

  /// Auth interceptor - adds student ID to requests via X-Student-ID header
  Interceptor _authInterceptor() {
    return InterceptorsWrapper(
      onRequest: (options, handler) {
        // Use AuthService singleton for student ID (fast, in-memory)
        final studentId = _authService.studentId;
        if (studentId != null && studentId.isNotEmpty) {
          options.headers['X-Student-ID'] = studentId;
        }
        return handler.next(options);
      },
      // No need for 401 refresh logic anymore
    );
  }

  /// Logging interceptor - enabled for debugging
  Interceptor _loggingInterceptor() {
    return LogInterceptor(
      request: true,
      requestHeader: true,
      requestBody: true,
      responseHeader: false,
      responseBody: true,
      error: true,
      logPrint: (obj) => print('🌐 API: $obj'),
    );
  }

  /// Save student ID via AuthService
  Future<void> saveStudentId(String studentId, {Map<String, dynamic>? user}) async {
    await _authService.saveStudentId(
      studentId: studentId,
      user: user,
    );
  }

  /// Clear auth data via AuthService
  Future<void> clearAuth() async {
    await _authService.clear();
  }

  /// Check if user is authenticated (in-memory check)
  bool get isAuthenticated => _authService.isAuthenticated;

  /// GET request
  Future<Response> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      return await _dio.get(path, queryParameters: queryParameters, options: options);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  /// POST request
  Future<Response> post(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      return await _dio.post(path, data: data, queryParameters: queryParameters, options: options);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  /// PUT request
  Future<Response> put(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      return await _dio.put(path, data: data, queryParameters: queryParameters, options: options);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  /// DELETE request
  Future<Response> delete(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      return await _dio.delete(path, data: data, queryParameters: queryParameters, options: options);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  /// Handle Dio errors and convert to app exceptions
  Exception _handleError(DioException error) {
    // ── LOGS DÉTAILLÉS POUR DIAGNOSTIC ─────────────────────────────────────
    final method  = error.requestOptions.method;
    final url     = error.requestOptions.uri.toString();
    final status  = error.response?.statusCode;
    final rawBody = error.response?.data;

    print('❌ [API_ERROR] $method $url → HTTP $status');
    print('   type      : ${error.type}');
    print('   message   : ${error.message}');

    if (rawBody != null) {
      if (rawBody is Map) {
        print('   body.success : ${rawBody['success']}');
        print('   body.message : ${rawBody['message']}');
        print('   body.error   : ${rawBody['error']}');
        // Afficher le corps brut complet pour les 500
        if (status != null && status >= 500) {
          print('   body (raw 500) : $rawBody');
        }
      } else {
        // Réponse HTML ou texte brut (PHP crash)
        final bodyStr = rawBody.toString();
        print('   body (non-JSON, ${bodyStr.length} chars) : ${bodyStr.substring(0, bodyStr.length.clamp(0, 500))}');
      }
    } else {
      print('   body : null');
    }

    // Requête envoyée
    print('   req.headers  : ${error.requestOptions.headers}');
    print('   req.data     : ${error.requestOptions.data}');
    print('   req.queryParams: ${error.requestOptions.queryParameters}');
    // ───────────────────────────────────────────────────────────────────────

    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return NetworkException(message: 'Connection timeout');
      case DioExceptionType.connectionError:
        return NetworkException(message: 'No internet connection');
      case DioExceptionType.badResponse:
        final statusCode = error.response?.statusCode;
        // Extraire le message depuis le corps JSON si possible
        String message = 'Server error ($statusCode)';
        if (rawBody is Map) {
          message = rawBody['message']?.toString()
              ?? rawBody['error']?.toString()
              ?? message;
        } else if (rawBody is String && rawBody.isNotEmpty) {
          // Corps texte/HTML — prendre les 200 premiers chars pour log
          message = 'Server error ($statusCode): ${rawBody.substring(0, rawBody.length.clamp(0, 200))}';
        }
        if (statusCode == 401) {
          return AuthException(message: message);
        }
        return ServerException(message: message, statusCode: statusCode);
      default:
        return ServerException(message: error.message ?? 'Unknown error');
    }
  }
}
