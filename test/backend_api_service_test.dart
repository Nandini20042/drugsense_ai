import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:drugsense_ai/models/admin_dashboard_models.dart';
import 'package:drugsense_ai/models/chat_history_model.dart';
import 'package:drugsense_ai/models/medicine_history_model.dart';
import 'package:drugsense_ai/models/user_model.dart';
import 'package:drugsense_ai/services/backend_api_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('BackendApiService & SQLite History Models', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('parses ChatHistoryModel from SQLite API JSON', () {
      final model = ChatHistoryModel.fromJson({
        'id': 1,
        'user_id': 7,
        'question': 'What is Kd?',
        'answer': 'Dissociation constant',
        'created_at': '2026-12-11 10:30:00',
      });

      expect(model.id, 1);
      expect(model.userId, 7);
      expect(model.question, 'What is Kd?');
      expect(model.answer, 'Dissociation constant');
    });

    test('parses MedicineHistoryModel from SQLite API JSON', () {
      final model = MedicineHistoryModel.fromJson({
        'id': 4,
        'user_id': 7,
        'medicine_name': 'Aspirin',
        'description': 'COX-2 inhibitor',
        'searched_at': '2026-12-11 10:35:00',
      });

      expect(model.id, 4);
      expect(model.userId, 7);
      expect(model.medicineName, 'Aspirin');
      expect(model.description, 'COX-2 inhibitor');
    });

    test('stores and clears custom backend URL and JWT token', () async {
      final api = BackendApiService();

      expect(await api.getToken(), isNull);
      await api.saveToken('sample.jwt.token');
      expect(await api.getToken(), 'sample.jwt.token');

      await api.setCustomBaseUrl('http://192.168.1.50:3000/');
      expect(await api.getBaseUrl(), 'http://192.168.1.50:3000');

      await api.setCustomBaseUrl('');
      expect(await api.getBaseUrl(), BackendApiService.defaultBaseUrl);

      // Stale localhost / emulator URLs must auto-upgrade to production URL
      await api.setCustomBaseUrl('http://localhost:3000');
      expect(
        await api.getBaseUrl(),
        'https://drugsense-ai-production.up.railway.app',
      );
      await api.setCustomBaseUrl('http://10.0.2.2:3000');
      expect(
        await api.getBaseUrl(),
        'https://drugsense-ai-production.up.railway.app',
      );

      await api.clearToken();
      expect(await api.getToken(), isNull);
    });

    test('parses AdminStatsModel, AdminUsersPageModel, and UserModel role', () {
      final adminUser = UserModel(
        uid: '1',
        email: 'admin@drugsense.ai',
        displayName: 'Admin',
        joinedDate: DateTime.now(),
        role: 'admin',
      );
      final regularUser = UserModel(
        uid: '2',
        email: 'user@drugsense.ai',
        displayName: 'User',
        joinedDate: DateTime.now(),
      );
      expect(adminUser.isAdmin, isTrue);
      expect(regularUser.isAdmin, isFalse);

      final stats = AdminStatsModel.fromJson({
        'total_users': 12,
        'active_users': 5,
        'inactive_users': 7,
        'admin_users': 1,
        'total_chat_queries': 42,
        'total_medicine_searches': 19,
        'active_window_minutes': 15,
        'database_size_bytes': 24576,
      });
      expect(stats.totalUsers, 12);
      expect(stats.activeUsers, 5);
      expect(stats.inactiveUsers, 7);
      expect(stats.totalChatQueries, 42);
      expect(stats.totalMedicineSearches, 19);

      final page = AdminUsersPageModel.fromJson({
        'users': [
          {
            'id': 1,
            'name': 'Alice',
            'email': 'alice@drugsense.ai',
            'role': 'user',
            'created_at': '2026-12-11 10:00:00',
            'last_login': '2026-12-11 11:00:00',
            'last_seen': '2026-12-11 11:05:00',
            'is_active': true,
            'total_chat_queries': 3,
            'total_medicine_searches': 2,
          }
        ],
        'pagination': {
          'page': 1,
          'limit': 10,
          'total': 1,
          'total_pages': 1,
        },
        'active_window_minutes': 15,
      });
      expect(page.users.length, 1);
      expect(page.users.first.isActive, isTrue);
      expect(page.users.first.totalChatQueries, 3);
      expect(page.users.first.totalMedicineSearches, 2);
    });
  });
}
