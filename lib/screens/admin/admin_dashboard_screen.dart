import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../models/admin_dashboard_models.dart';
import '../../providers/admin_provider.dart';
import '../../providers/auth_provider.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.currentUser?.isAdmin == true) {
        Provider.of<AdminProvider>(context, listen: false).loadDashboard();
      }
    });
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value, AdminProvider adminProvider) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted) {
        adminProvider.setSearch(value);
      }
    });
  }

  String _formatDateTime(DateTime? dt) {
    if (dt == null) return 'Never';
    return DateFormat('yyyy-MM-dd HH:mm').format(dt);
  }

  String _formatRelativeTime(DateTime? dt) {
    if (dt == null) return 'No activity yet';
    final diff = DateTime.now().difference(dt);
    if (diff.inSeconds < 60) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final adminProvider = Provider.of<AdminProvider>(context);

    if (authProvider.currentUser?.isAdmin != true) {
      return Scaffold(
        appBar: AppBar(title: const Text('ADMIN DASHBOARD')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 420),
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: AppTheme.secondaryBackground,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.redAccent.withValues(alpha: 0.3)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.lock_outline, size: 52, color: Colors.redAccent),
                  const SizedBox(height: 16),
                  const Text(
                    'Admin Access Required',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textDarkColor,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Only authenticated administrators can view database user analytics and activity logs.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppTheme.textMediumColor, fontSize: 13),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('GO BACK'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'ADMIN DATABASE MONITOR',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 1),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: AppTheme.primaryColor),
            tooltip: 'Refresh Dashboard',
            onPressed: adminProvider.isLoading ? null : () => adminProvider.loadDashboard(),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final maxWidth = constraints.maxWidth;
          final isWide = maxWidth >= 960;
          final isMedium = maxWidth >= 640 && maxWidth < 960;

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1280),
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: isWide ? 28 : 16,
                  vertical: 16,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildHeaderBanner(authProvider),
                    const SizedBox(height: 18),
                    if (adminProvider.errorMessage != null) ...[
                      _buildErrorBanner(adminProvider),
                      const SizedBox(height: 16),
                    ],
                    _buildStatsGrid(
                      adminProvider.stats,
                      columns: isWide ? 4 : (isMedium ? 2 : 1),
                    ),
                    const SizedBox(height: 18),
                    _buildDatabaseUsageCard(adminProvider.stats, isWide),
                    const SizedBox(height: 22),
                    _buildSearchAndFiltersCard(adminProvider, isWide),
                    const SizedBox(height: 16),
                    _buildUsersSection(adminProvider, isWide),
                    const SizedBox(height: 16),
                    _buildPaginationBar(adminProvider, isWide),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeaderBanner(AuthProvider authProvider) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.softMintColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.primaryColor.withValues(alpha: 0.25)),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Shared SQLite Usage & User Activity',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textDarkColor,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Signed in as Admin: ${authProvider.currentUser?.displayName ?? ''} (${authProvider.currentUser?.email ?? ''})',
                style: const TextStyle(fontSize: 12, color: AppTheme.textMediumColor),
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppTheme.primaryColor,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.verified_user, color: Colors.white, size: 15),
                SizedBox(width: 6),
                Text(
                  'RBAC PROTECTED',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorBanner(AdminProvider adminProvider) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.redAccent.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: Colors.redAccent),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              adminProvider.errorMessage ?? 'Failed to load admin metrics',
              style: TextStyle(color: Colors.red.shade800, fontSize: 13),
            ),
          ),
          TextButton(
            onPressed: () => adminProvider.loadDashboard(),
            child: const Text('RETRY'),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsGrid(AdminStatsModel? stats, {required int columns}) {
    final cards = [
      _KpiItem(
        title: 'TOTAL REGISTERED USERS',
        value: stats != null ? '${stats.totalUsers}' : '—',
        subtitle: stats != null ? '${stats.adminUsers} admin account(s)' : 'Loading...',
        icon: Icons.people_alt_outlined,
        color: AppTheme.primaryColor,
      ),
      _KpiItem(
        title: 'CURRENTLY ACTIVE USERS',
        value: stats != null ? '${stats.activeUsers}' : '—',
        subtitle: stats != null
            ? 'Active within last ${stats.activeWindowMinutes} mins'
            : 'Loading...',
        icon: Icons.bolt_outlined,
        color: Colors.green.shade700,
      ),
      _KpiItem(
        title: 'INACTIVE USERS',
        value: stats != null ? '${stats.inactiveUsers}' : '—',
        subtitle: stats != null
            ? 'Idle > ${stats.activeWindowMinutes}m or never logged in'
            : 'Loading...',
        icon: Icons.hourglass_empty_outlined,
        color: Colors.orange.shade800,
      ),
      _KpiItem(
        title: 'TOTAL QUERIES & SEARCHES',
        value: stats != null
            ? '${stats.totalChatQueries + stats.totalMedicineSearches}'
            : '—',
        subtitle: stats != null
            ? '${stats.totalChatQueries} chats · ${stats.totalMedicineSearches} medicine'
            : 'Loading...',
        icon: Icons.query_stats_outlined,
        color: Colors.indigo.shade600,
      ),
    ];

    if (columns == 1) {
      return Column(
        children: cards
            .map((item) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _buildKpiCard(item),
                ))
            .toList(),
      );
    }

    final rows = <Widget>[];
    for (int i = 0; i < cards.length; i += columns) {
      final slice = cards.sublist(i, (i + columns).clamp(0, cards.length));
      rows.add(
        Row(
          children: slice
              .asMap()
              .entries
              .map(
                (entry) => Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      right: entry.key < slice.length - 1 ? 12 : 0,
                    ),
                    child: _buildKpiCard(entry.value),
                  ),
                ),
              )
              .toList(),
        ),
      );
      if (i + columns < cards.length) {
        rows.add(const SizedBox(height: 12));
      }
    }
    return Column(children: rows);
  }

  Widget _buildKpiCard(_KpiItem item) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.secondaryBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  item.title,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textMediumColor,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: item.color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(item.icon, color: item.color, size: 20),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            item.value,
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: item.color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            item.subtitle,
            style: const TextStyle(fontSize: 12, color: AppTheme.textMediumColor),
          ),
        ],
      ),
    );
  }

  Widget _buildDatabaseUsageCard(AdminStatsModel? stats, bool isWide) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.secondaryBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'OVERALL SQLITE DATABASE USAGE STATISTICS',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: AppTheme.textMediumColor,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: isWide ? 36 : 20,
            runSpacing: 12,
            children: [
              _buildDbMetric('USERS Rows', stats != null ? '${stats.totalUsers}' : '—'),
              _buildDbMetric(
                'CHAT_HISTORY Rows',
                stats != null ? '${stats.totalChatQueries}' : '—',
              ),
              _buildDbMetric(
                'MEDICINE_HISTORY Rows',
                stats != null ? '${stats.totalMedicineSearches}' : '—',
              ),
              _buildDbMetric(
                'SQLite File Size',
                stats != null ? _formatBytes(stats.databaseSizeBytes) : '—',
              ),
              _buildDbMetric(
                'Active Window',
                stats != null ? '${stats.activeWindowMinutes} minutes' : '—',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDbMetric(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: AppTheme.textLightColor),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: AppTheme.textDarkColor,
          ),
        ),
      ],
    );
  }

  Widget _buildSearchAndFiltersCard(AdminProvider adminProvider, bool isWide) {
    final searchField = TextField(
      controller: _searchController,
      style: const TextStyle(color: AppTheme.textDarkColor, fontSize: 14),
      decoration: InputDecoration(
        hintText: 'Search users by name or email...',
        prefixIcon: const Icon(Icons.search, color: AppTheme.primaryColor),
        suffixIcon: _searchController.text.isNotEmpty
            ? IconButton(
                icon: const Icon(Icons.clear, size: 18),
                onPressed: () {
                  _searchController.clear();
                  adminProvider.setSearch('');
                  setState(() {});
                },
              )
            : null,
      ),
      onChanged: (val) {
        setState(() {});
        _onSearchChanged(val, adminProvider);
      },
      onSubmitted: (val) => adminProvider.setSearch(val),
    );

    final sortDropdown = DropdownButtonFormField<String>(
      initialValue: adminProvider.sortBy,
      decoration: const InputDecoration(
        labelText: 'SORT BY',
        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      ),
      items: const [
        DropdownMenuItem(value: 'created_at', child: Text('Registration Date')),
        DropdownMenuItem(value: 'last_seen', child: Text('Last Activity')),
        DropdownMenuItem(value: 'last_login', child: Text('Last Login')),
        DropdownMenuItem(value: 'name', child: Text('Name')),
        DropdownMenuItem(value: 'chat_count', child: Text('AI Chat Queries')),
        DropdownMenuItem(value: 'medicine_count', child: Text('Medicine Searches')),
      ],
      onChanged: (val) {
        if (val != null) {
          adminProvider.setSort(val, order: val == 'name' ? 'asc' : 'desc');
        }
      },
    );

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.secondaryBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isWide)
            Row(
              children: [
                Expanded(flex: 3, child: searchField),
                const SizedBox(width: 14),
                Expanded(flex: 2, child: sortDropdown),
              ],
            )
          else ...[
            searchField,
            const SizedBox(height: 12),
            sortDropdown,
          ],
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text(
                'Status:',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textMediumColor,
                ),
              ),
              _buildFilterChip(
                'All',
                adminProvider.statusFilter == 'all',
                () => adminProvider.setStatusFilter('all'),
              ),
              _buildFilterChip(
                'Active',
                adminProvider.statusFilter == 'active',
                () => adminProvider.setStatusFilter('active'),
              ),
              _buildFilterChip(
                'Inactive',
                adminProvider.statusFilter == 'inactive',
                () => adminProvider.setStatusFilter('inactive'),
              ),
              const SizedBox(width: 12),
              const Text(
                'Role:',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textMediumColor,
                ),
              ),
              _buildFilterChip(
                'All Roles',
                adminProvider.roleFilter == 'all',
                () => adminProvider.setRoleFilter('all'),
              ),
              _buildFilterChip(
                'Users',
                adminProvider.roleFilter == 'user',
                () => adminProvider.setRoleFilter('user'),
              ),
              _buildFilterChip(
                'Admins',
                adminProvider.roleFilter == 'admin',
                () => adminProvider.setRoleFilter('admin'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, bool selected, VoidCallback onTap) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: AppTheme.primaryColor.withValues(alpha: 0.18),
      checkmarkColor: AppTheme.primaryColor,
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: selected ? FontWeight.bold : FontWeight.normal,
        color: selected ? AppTheme.primaryColor : AppTheme.textMediumColor,
      ),
      side: BorderSide(
        color: selected ? AppTheme.primaryColor : Colors.black12,
      ),
    );
  }

  Widget _buildUsersSection(AdminProvider adminProvider, bool isWide) {
    if (adminProvider.isLoading && adminProvider.users.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(40),
        child: Center(child: CircularProgressIndicator(color: AppTheme.primaryColor)),
      );
    }

    if (adminProvider.users.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(36),
        decoration: BoxDecoration(
          color: AppTheme.secondaryBackground,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.black12),
        ),
        child: const Column(
          children: [
            Icon(Icons.person_search_outlined, size: 48, color: AppTheme.textLightColor),
            SizedBox(height: 10),
            Text(
              'No users match the selected search or filters.',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: AppTheme.textMediumColor,
              ),
            ),
          ],
        ),
      );
    }

    if (!isWide) {
      return Column(
        children: adminProvider.users.map(_buildMobileUserCard).toList(),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.secondaryBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black12),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            headingRowColor: WidgetStateProperty.all(AppTheme.softMintColor),
            dataRowMinHeight: 56,
            dataRowMaxHeight: 68,
            columns: const [
              DataColumn(label: Text('User', style: TextStyle(fontWeight: FontWeight.bold))),
              DataColumn(label: Text('Role', style: TextStyle(fontWeight: FontWeight.bold))),
              DataColumn(label: Text('Status', style: TextStyle(fontWeight: FontWeight.bold))),
              DataColumn(label: Text('Registered', style: TextStyle(fontWeight: FontWeight.bold))),
              DataColumn(label: Text('Last Login', style: TextStyle(fontWeight: FontWeight.bold))),
              DataColumn(label: Text('Last Activity', style: TextStyle(fontWeight: FontWeight.bold))),
              DataColumn(numeric: true, label: Text('AI Chats', style: TextStyle(fontWeight: FontWeight.bold))),
              DataColumn(numeric: true, label: Text('Medicine Searches', style: TextStyle(fontWeight: FontWeight.bold))),
            ],
            rows: adminProvider.users.map((user) {
              return DataRow(
                cells: [
                  DataCell(
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textDarkColor,
                          ),
                        ),
                        Text(
                          user.email,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.textMediumColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  DataCell(_buildRoleBadge(user.role)),
                  DataCell(_buildStatusBadge(user.isActive)),
                  DataCell(Text(_formatDateTime(user.createdAt))),
                  DataCell(Text(_formatDateTime(user.lastLogin))),
                  DataCell(
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_formatDateTime(user.lastSeen)),
                        Text(
                          _formatRelativeTime(user.lastSeen),
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppTheme.textLightColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  DataCell(
                    Text(
                      '${user.totalChatQueries}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                  DataCell(
                    Text(
                      '${user.totalMedicineSearches}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              );
            }).toList(),
          ),
        ),
      ),
    );
  }

  Widget _buildMobileUserCard(AdminUserSummaryModel user) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.secondaryBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: AppTheme.textDarkColor,
                      ),
                    ),
                    Text(
                      user.email,
                      style: const TextStyle(fontSize: 12, color: AppTheme.textMediumColor),
                    ),
                  ],
                ),
              ),
              _buildRoleBadge(user.role),
              const SizedBox(width: 6),
              _buildStatusBadge(user.isActive),
            ],
          ),
          const Divider(height: 20, color: Colors.black12),
          Wrap(
            spacing: 20,
            runSpacing: 8,
            children: [
              _buildDbMetric('Registered', _formatDateTime(user.createdAt)),
              _buildDbMetric('Last Login', _formatDateTime(user.lastLogin)),
              _buildDbMetric(
                'Last Activity',
                '${_formatDateTime(user.lastSeen)} (${_formatRelativeTime(user.lastSeen)})',
              ),
              _buildDbMetric('AI Chats', '${user.totalChatQueries}'),
              _buildDbMetric('Medicine Searches', '${user.totalMedicineSearches}'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRoleBadge(String role) {
    final isAdmin = role.toLowerCase() == 'admin';
    final color = isAdmin ? Colors.indigo : AppTheme.textMediumColor;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        role.toUpperCase(),
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }

  Widget _buildStatusBadge(bool isActive) {
    final color = isActive ? Colors.green.shade700 : Colors.grey.shade700;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isActive ? Colors.green.withValues(alpha: 0.14) : Colors.black12,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.circle,
            size: 8,
            color: color,
          ),
          const SizedBox(width: 5),
          Text(
            isActive ? 'Active' : 'Inactive',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaginationBar(AdminProvider adminProvider, bool isWide) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.secondaryBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.black12),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        runSpacing: 10,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            'Page ${adminProvider.page} of ${adminProvider.totalPages} (${adminProvider.totalUsers} users)',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppTheme.textMediumColor,
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Per page: ', style: TextStyle(fontSize: 12, color: AppTheme.textMediumColor)),
              DropdownButton<int>(
                value: adminProvider.limit,
                underline: const SizedBox.shrink(),
                items: const [
                  DropdownMenuItem(value: 10, child: Text('10')),
                  DropdownMenuItem(value: 20, child: Text('20')),
                  DropdownMenuItem(value: 50, child: Text('50')),
                ],
                onChanged: (val) {
                  if (val != null) {
                    adminProvider.setPageSize(val);
                  }
                },
              ),
              const SizedBox(width: 12),
              OutlinedButton.icon(
                onPressed: adminProvider.page > 1 && !adminProvider.isLoading
                    ? () => adminProvider.goToPage(adminProvider.page - 1)
                    : null,
                icon: const Icon(Icons.chevron_left, size: 18),
                label: const Text('Prev'),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: adminProvider.page < adminProvider.totalPages &&
                        !adminProvider.isLoading
                    ? () => adminProvider.goToPage(adminProvider.page + 1)
                    : null,
                icon: const Icon(Icons.chevron_right, size: 18),
                label: const Text('Next'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _KpiItem {
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color color;

  _KpiItem({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.color,
  });
}
