class AdminStatsModel {
  final int totalUsers;
  final int activeUsers;
  final int inactiveUsers;
  final int adminUsers;
  final int totalChatQueries;
  final int totalMedicineSearches;
  final int activeWindowMinutes;
  final int databaseSizeBytes;

  AdminStatsModel({
    required this.totalUsers,
    required this.activeUsers,
    required this.inactiveUsers,
    required this.adminUsers,
    required this.totalChatQueries,
    required this.totalMedicineSearches,
    required this.activeWindowMinutes,
    required this.databaseSizeBytes,
  });

  factory AdminStatsModel.fromJson(Map<String, dynamic> json) {
    return AdminStatsModel(
      totalUsers: (json['total_users'] as num? ?? 0).toInt(),
      activeUsers: (json['active_users'] as num? ?? 0).toInt(),
      inactiveUsers: (json['inactive_users'] as num? ?? 0).toInt(),
      adminUsers: (json['admin_users'] as num? ?? 0).toInt(),
      totalChatQueries: (json['total_chat_queries'] as num? ?? 0).toInt(),
      totalMedicineSearches: (json['total_medicine_searches'] as num? ?? 0).toInt(),
      activeWindowMinutes: (json['active_window_minutes'] as num? ?? 15).toInt(),
      databaseSizeBytes: (json['database_size_bytes'] as num? ?? 0).toInt(),
    );
  }
}

class AdminUserSummaryModel {
  final int id;
  final String name;
  final String email;
  final String role;
  final DateTime createdAt;
  final DateTime? lastLogin;
  final DateTime? lastSeen;
  final bool isActive;
  final int totalChatQueries;
  final int totalMedicineSearches;

  AdminUserSummaryModel({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.createdAt,
    required this.lastLogin,
    required this.lastSeen,
    required this.isActive,
    required this.totalChatQueries,
    required this.totalMedicineSearches,
  });

  factory AdminUserSummaryModel.fromJson(Map<String, dynamic> json) {
    return AdminUserSummaryModel(
      id: (json['id'] as num).toInt(),
      name: json['name'] as String? ?? '',
      email: json['email'] as String? ?? '',
      role: json['role'] as String? ?? 'user',
      createdAt: _parseSqliteDate(json['created_at'] as String?) ?? DateTime.now(),
      lastLogin: _parseSqliteDate(json['last_login'] as String?),
      lastSeen: _parseSqliteDate(json['last_seen'] as String?),
      isActive: json['is_active'] == true || json['is_active'] == 1,
      totalChatQueries: (json['total_chat_queries'] as num? ?? 0).toInt(),
      totalMedicineSearches: (json['total_medicine_searches'] as num? ?? 0).toInt(),
    );
  }
}

class AdminUsersPageModel {
  final List<AdminUserSummaryModel> users;
  final int page;
  final int limit;
  final int total;
  final int totalPages;
  final int activeWindowMinutes;

  AdminUsersPageModel({
    required this.users,
    required this.page,
    required this.limit,
    required this.total,
    required this.totalPages,
    required this.activeWindowMinutes,
  });

  factory AdminUsersPageModel.fromJson(Map<String, dynamic> json) {
    final pagination = json['pagination'] as Map<String, dynamic>? ?? {};
    final rawUsers = json['users'] as List<dynamic>? ?? [];
    return AdminUsersPageModel(
      users: rawUsers
          .map((item) => AdminUserSummaryModel.fromJson(item as Map<String, dynamic>))
          .toList(),
      page: (pagination['page'] as num? ?? 1).toInt(),
      limit: (pagination['limit'] as num? ?? 10).toInt(),
      total: (pagination['total'] as num? ?? 0).toInt(),
      totalPages: (pagination['total_pages'] as num? ?? 1).toInt(),
      activeWindowMinutes: (json['active_window_minutes'] as num? ?? 15).toInt(),
    );
  }
}

DateTime? _parseSqliteDate(String? raw) {
  if (raw == null || raw.trim().isEmpty) return null;
  final normalized = raw.contains('T') ? raw : '${raw.replaceFirst(' ', 'T')}Z';
  return DateTime.tryParse(normalized)?.toLocal();
}
