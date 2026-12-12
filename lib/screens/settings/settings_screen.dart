import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/theme/app_theme.dart';
import '../../core/constants/app_constants.dart';
import '../../providers/auth_provider.dart';
import '../../providers/prediction_provider.dart';
import '../../providers/history_sync_provider.dart';
import '../../providers/admin_provider.dart';
import '../../services/backend_api_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _apiController = TextEditingController();
  final _backendUrlController = TextEditingController();
  bool _mockMode = true;
  String? _backendStatusMessage;
  bool _isTestingBackend = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  void _loadSettings() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final prefs = await SharedPreferences.getInstance();
    final currentBackendUrl = await authProvider.getBackendBaseUrl();
    if (!mounted) return;
    setState(() {
      _mockMode = prefs.getBool(AppConstants.useMockModeKey) ?? false;
      _apiController.text = prefs.getString(AppConstants.apiEndpointKey) ?? AppConstants.defaultApiUrl;
      _backendUrlController.text = currentBackendUrl;
    });
  }

  void _saveSettings() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(AppConstants.apiEndpointKey, _apiController.text.trim());
    await authProvider.setBackendBaseUrl(_backendUrlController.text.trim());
    await authProvider.setMockMode(_mockMode);
    await authProvider.updateApiEndpoint(_apiController.text.trim());

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('System configuration saved successfully'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  Future<void> _testBackendConnection() async {
    setState(() {
      _isTestingBackend = true;
      _backendStatusMessage = null;
    });
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    await authProvider.setBackendBaseUrl(_backendUrlController.text.trim());
    try {
      final result = await authProvider.testBackendHealth();
      if (!mounted) return;
      setState(() {
        _backendStatusMessage =
            'Connected (${result['database'] ?? 'ok'})';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _backendStatusMessage = e.toString();
      });
    } finally {
      if (mounted) {
        setState(() => _isTestingBackend = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final predictionProvider = Provider.of<PredictionProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'SYSTEM CONFIGURATION',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 1),
        ),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. PROFILE PROFILE CARD
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.secondaryBackground,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white10),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 30,
                      backgroundColor: AppTheme.primaryColor.withOpacity(0.1),
                      child: const Icon(Icons.person, color: AppTheme.primaryColor, size: 30),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            authProvider.currentUser?.displayName ?? 'Guest Scientist',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            authProvider.currentUser?.email ?? 'Not signed in',
                            style: const TextStyle(color: AppTheme.textMediumColor, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.refresh, color: AppTheme.primaryColor),
                      tooltip: 'Refresh Profile',
                      onPressed: () => authProvider.refreshProfile(),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 25),

              // 2. CONFIG SETTINGS
              const Text(
                'PREDICTIVE ENGINE SETTINGS',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white30, letterSpacing: 0.5),
              ),
              const SizedBox(height: 10),

              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.secondaryBackground,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white10),
                ),
                child: Column(
                  children: [
                    // Mock Mode Switch
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Offline Simulation Mode',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Mimics AI calculations locally',
                              style: TextStyle(color: Colors.white38, fontSize: 11),
                            ),
                          ],
                        ),
                        Switch(
                          value: _mockMode,
                          activeColor: AppTheme.primaryColor,
                          onChanged: (val) {
                            setState(() => _mockMode = val);
                          },
                        ),
                      ],
                    ),
                    const Divider(color: Colors.white10, height: 24),

                    // Custom API field
                    TextFormField(
                      controller: _apiController,
                      enabled: !_mockMode,
                      decoration: InputDecoration(
                        labelText: 'REST AI PREDICTION SERVER ENDPOINT',
                        labelStyle: const TextStyle(fontSize: 10, letterSpacing: 0.5),
                        suffixIcon: Icon(
                          Icons.dns,
                          color: _mockMode ? Colors.white24 : AppTheme.primaryColor,
                          size: 18,
                        ),
                      ),
                    ),
                    const Divider(color: Colors.black12, height: 24),
                    TextFormField(
                      controller: _backendUrlController,
                      decoration: InputDecoration(
                        labelText: 'SHARED SQLITE BACKEND URL',
                        hintText: BackendApiService.defaultBaseUrl,
                        labelStyle: const TextStyle(fontSize: 10, letterSpacing: 0.5),
                        helperText: 'Web: http://localhost:3000 | Android Emulator: http://10.0.2.2:3000 | Physical: LAN IP',
                        helperMaxLines: 2,
                        suffixIcon: _isTestingBackend
                            ? const Padding(
                                padding: EdgeInsets.all(12),
                                child: SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                ),
                              )
                            : IconButton(
                                icon: const Icon(Icons.network_check, color: AppTheme.primaryColor, size: 20),
                                tooltip: 'Test Connection',
                                onPressed: _testBackendConnection,
                              ),
                      ),
                    ),
                    if (_backendStatusMessage != null) ...[
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          _backendStatusMessage!,
                          style: TextStyle(
                            fontSize: 12,
                            color: _backendStatusMessage!.startsWith('Connected')
                                ? Colors.green.shade700
                                : Colors.redAccent,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 15),

              // Save Button
              ElevatedButton(
                onPressed: _saveSettings,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  backgroundColor: AppTheme.primaryColor,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text(
                  'SAVE CONFIGURATION',
                  style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, letterSpacing: 0.5),
                ),
              ),
              const SizedBox(height: 25),

              // 3. STORAGE & ACTIONS
              const Text(
                'MAINTENANCE ACTIONS',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white30, letterSpacing: 0.5),
              ),
              const SizedBox(height: 10),

              Container(
                decoration: BoxDecoration(
                  color: AppTheme.secondaryBackground,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white10),
                ),
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.cleaning_services_outlined, color: Colors.redAccent),
                      title: const Text('Clear Prediction Cache'),
                      subtitle: const Text('Delete all simulation history permanently'),
                      onTap: () {
                        _confirmClear(context, predictionProvider);
                      },
                    ),
                    const Divider(color: Colors.white10, height: 1),
                    ListTile(
                      leading: const Icon(Icons.info_outline, color: AppTheme.textMediumColor),
                      title: const Text('App Version Details'),
                      subtitle: const Text('DrugSense AI Suite v1.0.0'),
                      onTap: () {
                        // show dialog
                        showAboutDialog(
                          context: context,
                          applicationName: 'DrugSense AI Suite',
                          applicationVersion: '1.0.0',
                          applicationIcon: const Icon(Icons.biotech, color: AppTheme.primaryColor, size: 40),
                          applicationLegalese: '© 2026 DrugSense AI Technologies. All rights reserved.',
                        );
                      },
                    ),
                    const Divider(color: Colors.black12, height: 1),
                    if (kIsWeb && authProvider.currentUser?.isAdmin == true) ...[
                      ListTile(
                        leading: const Icon(Icons.admin_panel_settings_outlined, color: AppTheme.primaryColor),
                        title: const Text('Admin Dashboard'),
                        subtitle: const Text('Monitor registered users, activity, and SQLite usage'),
                        onTap: () {
                          Navigator.pushNamed(context, '/admin');
                        },
                      ),
                      const Divider(color: Colors.black12, height: 1),
                    ],
                    ListTile(
                      leading: const Icon(Icons.logout, color: Colors.redAccent),
                      title: const Text('Logout'),
                      subtitle: const Text('End authenticated session'),
                      onTap: () async {
                        Provider.of<HistorySyncProvider>(context, listen: false)
                            .clearLocalState();
                        Provider.of<AdminProvider>(context, listen: false)
                            .clearLocalState();
                        await authProvider.signOut();
                        if (context.mounted) {
                          Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
                        }
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  void _confirmClear(BuildContext context, PredictionProvider provider) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: AppTheme.secondaryBackground,
          title: const Text('Clear Cached Predictions?'),
          content: const Text('This action will delete all prediction logs saved locally. This cannot be undone.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('CANCEL', style: TextStyle(color: Colors.white54)),
            ),
            ElevatedButton(
              onPressed: () async {
                await provider.clearAllPredictions();
                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Local prediction cache wiped')),
                  );
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
              child: const Text('CLEAR CACHE', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }
}
