import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/backend_api_service.dart';

class AuthProvider with ChangeNotifier {
  final AuthService _authService = AuthService();
  final BackendApiService _apiService = BackendApiService();

  UserModel? _currentUser;
  bool _isLoading = false;
  bool _isInitialized = false;
  String? _errorMessage;
  Future<void>? _initFuture;

  UserModel? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  bool get isInitialized => _isInitialized;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _currentUser != null;

  Future<void> ensureInitialized() {
    if (_isInitialized) return Future.value();
    return _initFuture ??= checkLoginStatus();
  }

  // Check if user has a valid token verified via GET /api/auth/profile
  Future<void> checkLoginStatus() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _currentUser = await _authService.getCurrentUser();
    } catch (e) {
      _currentUser = null;
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      _isInitialized = true;
      _initFuture = null;
      notifyListeners();
    }
  }

  Future<void> refreshProfile() async {
    await checkLoginStatus();
  }

  // Sign In
  Future<bool> signIn(String email, String password) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _currentUser = await _authService.signIn(email, password);
      _isInitialized = true;
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // Sign Up (creates account; user signs in separately)
  Future<bool> signUp(String name, String email, String password) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _authService.signUp(name, email, password);
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // Toggle Mock Mode / Configuration
  Future<void> setMockMode(bool enabled) async {
    _isLoading = true;
    notifyListeners();

    await _authService.setMockMode(enabled);
    if (_currentUser != null) {
      _currentUser = _currentUser!.copyWith(useMockMode: enabled);
    }

    _isLoading = false;
    notifyListeners();
  }

  // Update Custom Prediction Server URL
  Future<void> updateApiEndpoint(String url) async {
    if (_currentUser != null) {
      _currentUser = _currentUser!.copyWith(apiEndpoint: url);
      notifyListeners();
    }
  }

  // Shared SQLite Backend URL configuration (for Android Emulator / Physical LAN / Web)
  Future<String> getBackendBaseUrl() => _apiService.getBaseUrl();

  Future<void> setBackendBaseUrl(String? url) => _apiService.setCustomBaseUrl(url);

  Future<Map<String, dynamic>> testBackendHealth() => _apiService.checkHealth();

  // Sign Out (clears JWT token and user state)
  Future<void> signOut() async {
    _isLoading = true;
    notifyListeners();

    await _authService.signOut();
    _currentUser = null;
    _isInitialized = true;
    _isLoading = false;
    notifyListeners();
  }
}
