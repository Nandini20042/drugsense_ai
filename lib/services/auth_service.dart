import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';
import '../core/constants/app_constants.dart';
import 'backend_api_service.dart';

class AuthService {
  final BackendApiService _apiService;

  AuthService({BackendApiService? apiService})
      : _apiService = apiService ?? BackendApiService();

  Future<void> setMockMode(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(AppConstants.useMockModeKey, enabled);
  }

  DateTime? _parseSqliteDateTime(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final normalized =
        raw.contains('T') ? raw : '${raw.replaceFirst(' ', 'T')}Z';
    return DateTime.tryParse(normalized)?.toLocal();
  }

  UserModel _userFromBackendJson(
    Map<String, dynamic> userJson,
    SharedPreferences prefs,
  ) {
    final joined =
        _parseSqliteDateTime(userJson['created_at'] as String?) ?? DateTime.now();

    return UserModel(
      uid: userJson['id'].toString(),
      email: userJson['email'] as String? ?? '',
      displayName: userJson['name'] as String? ?? 'Researcher',
      joinedDate: joined,
      role: userJson['role'] as String? ?? 'user',
      lastLogin: _parseSqliteDateTime(userJson['last_login'] as String?),
      lastSeen: _parseSqliteDateTime(userJson['last_seen'] as String?),
      useMockMode: prefs.getBool(AppConstants.useMockModeKey) ?? false,
      apiEndpoint: prefs.getString(AppConstants.apiEndpointKey) ?? '',
    );
  }

  Future<void> _cacheUserSummary(UserModel user, SharedPreferences prefs) async {
    await prefs.setString(AppConstants.currentUserIdKey, user.uid);
    await prefs.setString('cached_user_email', user.email);
    await prefs.setString('cached_user_name', user.displayName);
    await prefs.setString('cached_user_role', user.role);
    await prefs.setString('cached_user_joined', user.joinedDate.toIso8601String());
  }

  // Get current authenticated user profile via JWT
  Future<UserModel?> getCurrentUser() async {
    final prefs = await SharedPreferences.getInstance();
    final token = await _apiService.getToken();
    if (token == null) {
      return null;
    }

    try {
      final data = await _apiService.getProfile();
      final userMap = data['user'] as Map<String, dynamic>;
      final user = _userFromBackendJson(userMap, prefs);
      await _cacheUserSummary(user, prefs);
      return user;
    } on BackendApiException catch (e) {
      if (e.statusCode == 401 || e.statusCode == 403 || e.statusCode == 404) {
        await signOut();
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  // Sign In via REST API + JWT
  Future<UserModel> signIn(String email, String password) async {
    final prefs = await SharedPreferences.getInstance();
    final data = await _apiService.login(email: email.trim(), password: password);
    final userMap = data['user'] as Map<String, dynamic>;
    await prefs.setBool(AppConstants.useMockModeKey, false);
    final user = _userFromBackendJson(userMap, prefs);
    await _cacheUserSummary(user, prefs);
    return user;
  }

  // Sign Up via REST API (does not auto-login; redirects to Sign In)
  Future<void> signUp(String name, String email, String password) async {
    await _apiService.register(
      name: name.trim(),
      email: email.trim(),
      password: password,
      saveAuthToken: false,
    );
  }

  // Sign Out (clear JWT and cached session metadata)
  Future<void> signOut() async {
    final prefs = await SharedPreferences.getInstance();
    await _apiService.clearToken();
    await prefs.remove(AppConstants.currentUserIdKey);
    await prefs.remove('cached_user_email');
    await prefs.remove('cached_user_name');
    await prefs.remove('cached_user_role');
    await prefs.remove('cached_user_joined');
  }
}
