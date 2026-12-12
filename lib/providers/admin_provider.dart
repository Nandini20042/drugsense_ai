import 'package:flutter/material.dart';
import '../models/admin_dashboard_models.dart';
import '../services/backend_api_service.dart';

class AdminProvider with ChangeNotifier {
  final BackendApiService _apiService;

  AdminProvider({BackendApiService? apiService})
      : _apiService = apiService ?? BackendApiService();

  AdminStatsModel? _stats;
  List<AdminUserSummaryModel> _users = [];
  bool _isLoading = false;
  String? _errorMessage;

  String _searchQuery = '';
  String _statusFilter = 'all'; // 'all', 'active', 'inactive'
  String _roleFilter = 'all'; // 'all', 'user', 'admin'
  String _sortBy = 'created_at';
  String _sortOrder = 'desc';
  int _page = 1;
  int _limit = 10;
  int _totalUsers = 0;
  int _totalPages = 1;

  AdminStatsModel? get stats => _stats;
  List<AdminUserSummaryModel> get users => _users;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  String get searchQuery => _searchQuery;
  String get statusFilter => _statusFilter;
  String get roleFilter => _roleFilter;
  String get sortBy => _sortBy;
  String get sortOrder => _sortOrder;
  int get page => _page;
  int get limit => _limit;
  int get totalUsers => _totalUsers;
  int get totalPages => _totalPages;

  void clearLocalState() {
    _stats = null;
    _users = [];
    _errorMessage = null;
    _searchQuery = '';
    _statusFilter = 'all';
    _roleFilter = 'all';
    _page = 1;
    _totalUsers = 0;
    _totalPages = 1;
    notifyListeners();
  }

  Future<void> loadDashboard() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final results = await Future.wait([
        _apiService.getAdminStats(),
        _apiService.getAdminUsers(
          search: _searchQuery,
          status: _statusFilter,
          role: _roleFilter,
          page: _page,
          limit: _limit,
          sort: _sortBy,
          order: _sortOrder,
        ),
      ]);

      _stats = results[0] as AdminStatsModel;
      final pageData = results[1] as AdminUsersPageModel;
      _users = pageData.users;
      _page = pageData.page;
      _limit = pageData.limit;
      _totalUsers = pageData.total;
      _totalPages = pageData.totalPages;
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> fetchUsersPage() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final pageData = await _apiService.getAdminUsers(
        search: _searchQuery,
        status: _statusFilter,
        role: _roleFilter,
        page: _page,
        limit: _limit,
        sort: _sortBy,
        order: _sortOrder,
      );
      _users = pageData.users;
      _page = pageData.page;
      _limit = pageData.limit;
      _totalUsers = pageData.total;
      _totalPages = pageData.totalPages;
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> setSearch(String query) async {
    _searchQuery = query.trim();
    _page = 1;
    await fetchUsersPage();
  }

  Future<void> setStatusFilter(String status) async {
    _statusFilter = status;
    _page = 1;
    await fetchUsersPage();
  }

  Future<void> setRoleFilter(String role) async {
    _roleFilter = role;
    _page = 1;
    await fetchUsersPage();
  }

  Future<void> setSort(String sortBy, {String order = 'desc'}) async {
    _sortBy = sortBy;
    _sortOrder = order;
    _page = 1;
    await fetchUsersPage();
  }

  Future<void> setPageSize(int newLimit) async {
    _limit = newLimit;
    _page = 1;
    await fetchUsersPage();
  }

  Future<void> goToPage(int targetPage) async {
    if (targetPage < 1 || targetPage > _totalPages || targetPage == _page) return;
    _page = targetPage;
    await fetchUsersPage();
  }
}
