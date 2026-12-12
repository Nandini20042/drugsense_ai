import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:drugsense_ai/providers/admin_provider.dart';
import 'package:drugsense_ai/providers/auth_provider.dart';
import 'package:drugsense_ai/providers/database_provider.dart';
import 'package:drugsense_ai/providers/history_sync_provider.dart';
import 'package:drugsense_ai/providers/prediction_provider.dart';
import 'package:drugsense_ai/screens/admin/admin_dashboard_screen.dart';
import 'package:drugsense_ai/screens/auth/login_screen.dart';
import 'package:drugsense_ai/screens/chatbot/chatbot_screen.dart';
import 'package:drugsense_ai/screens/history/history_screen.dart';
import 'package:drugsense_ai/widgets/auth_guard.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Widget buildTestApp(Widget child, {AuthProvider? authProvider}) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => authProvider ?? AuthProvider(),
        ),
        ChangeNotifierProvider(create: (_) => DatabaseProvider()),
        ChangeNotifierProvider(create: (_) => PredictionProvider()),
        ChangeNotifierProvider(create: (_) => HistorySyncProvider()),
        ChangeNotifierProvider(create: (_) => AdminProvider()),
      ],
      child: MaterialApp(home: child),
    );
  }

  testWidgets('Unauthenticated user on protected Home route sees Sign In',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      buildTestApp(
        const AuthGuard(
          child: Scaffold(body: Text('PROTECTED_HOME_CONTENT')),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.text('SIGN IN'), findsOneWidget);
    expect(find.text('Sign Up'), findsOneWidget);
    expect(find.text('PROTECTED_HOME_CONTENT'), findsNothing);
  });

  testWidgets('Unauthenticated user cannot access AI Chat, History, or Admin',
      (WidgetTester tester) async {
    for (final protected in [
      const AuthGuard(child: ChatbotScreen()),
      const AuthGuard(child: HistoryScreen()),
      const AuthGuard(requireAdmin: true, child: AdminDashboardScreen()),
    ]) {
      await tester.pumpWidget(buildTestApp(protected));
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.text('DrugSense Copilot'), findsNothing);
      expect(find.text('SIMULATION HISTORY'), findsNothing);
      expect(find.text('ADMIN DATABASE MONITOR'), findsNothing);
    }
  });
}
