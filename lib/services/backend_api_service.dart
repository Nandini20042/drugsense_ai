import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../core/constants/app_constants.dart';
import '../models/admin_dashboard_models.dart';
import '../models/chat_history_model.dart';
import '../models/medicine_history_model.dart';

class BackendApiException implements Exception {
  final String message;
  final int? statusCode;

  BackendApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class BackendApiService {
  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');

  /// Resolves platform default URL:
  /// - Web: http://localhost:3000
  /// - Android Emulator: http://10.0.2.2:3000
  /// - Physical Android device: set via Settings or --dart-define=API_BASE_URL=http://LAN_IP:3000
  static String get defaultBaseUrl {
    if (_envBaseUrl.trim().isNotEmpty) {
      return _normalizeUrl(_envBaseUrl);
    }
    if (kIsWeb) {
      final host = Uri.base.host;
      if (host.isNotEmpty &&
          host != 'localhost' &&
          host != '127.0.0.1' &&
          Uri.base.hasScheme) {
        return _normalizeUrl(Uri.base.origin);
      }
      return AppConstants.webBackendUrl;
    }
    if (defaultTargetPlatform == TargetPlatform.android) {
      return AppConstants.androidEmulatorBackendUrl;
    }
    return AppConstants.webBackendUrl;
  }

  static String _normalizeUrl(String url) {
    final trimmed = url.trim();
    if (trimmed.endsWith('/')) {
      return trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }

  Future<String> getBaseUrl() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(AppConstants.backendBaseUrlKey);
    if (saved != null && saved.trim().isNotEmpty) {
      final normalized = _normalizeUrl(saved);
      final isStaleLocalUrl =
          normalized == AppConstants.webBackendUrl ||
          normalized == AppConstants.androidEmulatorBackendUrl;
      if (_envBaseUrl.trim().isNotEmpty && isStaleLocalUrl) {
        return _normalizeUrl(_envBaseUrl);
      }
      return normalized;
    }
    return defaultBaseUrl;
  }

  Future<void> setCustomBaseUrl(String? url) async {
    final prefs = await SharedPreferences.getInstance();
    if (url == null || url.trim().isEmpty) {
      await prefs.remove(AppConstants.backendBaseUrlKey);
    } else {
      await prefs.setString(AppConstants.backendBaseUrlKey, _normalizeUrl(url));
    }
  }

  Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(AppConstants.jwtTokenKey);
    if (token == null || token.trim().isEmpty) return null;
    return token;
  }

  Future<void> saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(AppConstants.jwtTokenKey, token);
  }

  Future<void> clearToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(AppConstants.jwtTokenKey);
  }

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Map<String, dynamic>? body,
    bool requiresAuth = true,
  }) async {
    final baseUrl = await getBaseUrl();
    final uri = Uri.parse('$baseUrl$path');
    final headers = <String, String>{
      'Content-Type': 'application/json',
    };

    if (requiresAuth) {
      final token = await getToken();
      if (token == null) {
        throw BackendApiException('Authentication required. Please log in.', statusCode: 401);
      }
      headers['Authorization'] = 'Bearer $token';
    }

    http.Response response;
    try {
      const timeout = Duration(seconds: 12);
      switch (method) {
        case 'GET':
          response = await http.get(uri, headers: headers).timeout(timeout);
          break;
        case 'POST':
          response = await http
              .post(uri, headers: headers, body: jsonEncode(body ?? {}))
              .timeout(timeout);
          break;
        case 'DELETE':
          response = await http.delete(uri, headers: headers).timeout(timeout);
          break;
        default:
          throw BackendApiException('Unsupported HTTP method: $method');
      }
    } catch (e) {
      if (e is BackendApiException) rethrow;
      throw BackendApiException(
        'Cannot reach DrugSense server at $baseUrl. Ensure the backend is running.',
      );
    }

    Map<String, dynamic> decoded = {};
    if (response.body.isNotEmpty) {
      final parsed = jsonDecode(response.body);
      if (parsed is Map<String, dynamic>) {
        decoded = parsed;
      }
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return decoded;
    }

    final errorMessage = decoded['error']?.toString() ??
        'Request failed with status ${response.statusCode}';
    throw BackendApiException(errorMessage, statusCode: response.statusCode);
  }

  // --- Health ---

  Future<Map<String, dynamic>> checkHealth() async {
    return _request('GET', '/api/health', requiresAuth: false);
  }

  // --- Authentication ---

  Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String password,
    bool saveAuthToken = true,
  }) async {
    final data = await _request(
      'POST',
      '/api/auth/register',
      requiresAuth: false,
      body: {
        'name': name,
        'email': email,
        'password': password,
      },
    );
    if (saveAuthToken) {
      final token = data['token'] as String?;
      if (token != null && token.isNotEmpty) {
        await saveToken(token);
      }
    }
    return data;
  }

  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    final data = await _request(
      'POST',
      '/api/auth/login',
      requiresAuth: false,
      body: {
        'email': email,
        'password': password,
      },
    );
    final token = data['token'] as String?;
    if (token != null && token.isNotEmpty) {
      await saveToken(token);
    }
    return data;
  }

  Future<Map<String, dynamic>> getProfile() async {
    return _request('GET', '/api/auth/profile', requiresAuth: true);
  }

  // --- Chat History ---

  Future<ChatHistoryModel> saveChatHistory({
    required String question,
    required String answer,
  }) async {
    final data = await _request(
      'POST',
      '/api/chat',
      requiresAuth: true,
      body: {
        'question': question,
        'answer': answer,
      },
    );
    return ChatHistoryModel.fromJson(data['record'] as Map<String, dynamic>);
  }

  Future<List<ChatHistoryModel>> getChatHistory() async {
    final data = await _request('GET', '/api/chat', requiresAuth: true);
    final list = data['history'] as List<dynamic>? ?? [];
    return list
        .map((item) => ChatHistoryModel.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<void> deleteChatHistory(int id) async {
    await _request('DELETE', '/api/chat/$id', requiresAuth: true);
  }

  // --- Medicine History ---

  Future<MedicineHistoryModel> saveMedicineHistory({
    required String medicineName,
    required String description,
  }) async {
    final data = await _request(
      'POST',
      '/api/medicine',
      requiresAuth: true,
      body: {
        'medicine_name': medicineName,
        'description': description,
      },
    );
    return MedicineHistoryModel.fromJson(data['record'] as Map<String, dynamic>);
  }

  Future<List<MedicineHistoryModel>> getMedicineHistory() async {
    final data = await _request('GET', '/api/medicine', requiresAuth: true);
    final list = data['history'] as List<dynamic>? ?? [];
    return list
        .map((item) => MedicineHistoryModel.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<void> deleteMedicineHistory(int id) async {
    await _request('DELETE', '/api/medicine/$id', requiresAuth: true);
  }

  // --- Admin Dashboard (Admin role required) ---

  Future<AdminStatsModel> getAdminStats() async {
    final data = await _request('GET', '/api/admin/stats', requiresAuth: true);
    return AdminStatsModel.fromJson(data['stats'] as Map<String, dynamic>);
  }

  Future<AdminUsersPageModel> getAdminUsers({
    String search = '',
    String status = 'all',
    String role = 'all',
    int page = 1,
    int limit = 10,
    String sort = 'created_at',
    String order = 'desc',
  }) async {
    final query = Uri(queryParameters: {
      if (search.trim().isNotEmpty) 'search': search.trim(),
      'status': status,
      'role': role,
      'page': page.toString(),
      'limit': limit.toString(),
      'sort': sort,
      'order': order,
    }).query;

    final data = await _request('GET', '/api/admin/users?$query', requiresAuth: true);
    return AdminUsersPageModel.fromJson(data);
  }
}
