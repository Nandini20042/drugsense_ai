import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:provider/provider.dart';
import 'core/theme/app_theme.dart';
import 'services/db_service.dart';
import 'providers/auth_provider.dart';
import 'providers/prediction_provider.dart';
import 'providers/database_provider.dart';
import 'providers/history_sync_provider.dart';
import 'providers/admin_provider.dart';
import 'widgets/auth_guard.dart';
import 'screens/splash/splash_screen.dart';
import 'screens/onboarding/onboarding_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/dashboard/dashboard_screen.dart';
import 'screens/chatbot/chatbot_screen.dart';
import 'screens/history/history_screen.dart';
import 'screens/prediction/drug_input_screen.dart';
import 'screens/prediction/dataset_upload_screen.dart';
import 'screens/visualization/molecular_viewer_screen.dart';
import 'screens/admin/admin_dashboard_screen.dart';

void main() async {
  // Ensure Flutter framework binding is initialized
  WidgetsFlutterBinding.ensureInitialized();
  SemanticsBinding.instance.ensureSemantics();

  // Initialize local Hive Database
  await DbService.initDb();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()..ensureInitialized()),
        ChangeNotifierProvider(create: (_) => DatabaseProvider()),
        ChangeNotifierProvider(create: (_) => PredictionProvider()),
        ChangeNotifierProvider(create: (_) => HistorySyncProvider()),
        ChangeNotifierProvider(create: (_) => AdminProvider()),
      ],
      child: const DrugSenseAI(),
    ),
  );
}

class DrugSenseAI extends StatelessWidget {
  const DrugSenseAI({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'DrugSense AI',
      theme: AppTheme.lightTheme,
      initialRoute: '/',
      routes: {
        '/': (context) => const SplashScreen(),
        '/onboarding': (context) => const OnboardingScreen(),
        '/login': (context) => const LoginScreen(),
        '/register': (context) => const RegisterScreen(),
        '/dashboard': (context) => const AuthGuard(child: DashboardScreen()),
        '/chatbot': (context) => const AuthGuard(child: ChatbotScreen()),
        '/history': (context) => const AuthGuard(child: HistoryScreen()),
        '/drug-input': (context) => const AuthGuard(child: DrugInputScreen()),
        '/dataset-upload': (context) => const AuthGuard(child: DatasetUploadScreen()),
        '/molecular-viewer': (context) => const AuthGuard(child: MolecularViewerScreen()),
        '/admin': (context) => const AuthGuard(
              requireAdmin: true,
              child: AdminDashboardScreen(),
            ),
      },
      onUnknownRoute: (settings) {
        return MaterialPageRoute(builder: (context) => const SplashScreen());
      },
    );
  }
}
