import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../core/theme/app_theme.dart';
import '../../models/prediction_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/prediction_provider.dart';
import '../../providers/history_sync_provider.dart';
import '../../providers/admin_provider.dart';
import '../prediction/prediction_results_screen.dart';
import '../history/history_screen.dart';
import '../database/database_screen.dart';
import '../settings/settings_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _currentIndex = 0;

  // The sub-screens loaded in navigation tabs
  late final List<Widget> _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = [
      const DashboardHomeTab(),
      const HistoryScreen(),
      const DatabaseScreen(),
      const SettingsScreen(),
    ];
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.isAuthenticated) {
        Provider.of<HistorySyncProvider>(context, listen: false).loadAll();
      }
    });
  }

  void changeTab(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _tabs,
      ),
      bottomNavigationBar: BottomAppBar(
        color: AppTheme.secondaryBackground,
        shape: const CircularNotchedRectangle(),
        notchMargin: 8,
        child: Container(
          height: 60,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Home Tab Button
              IconButton(
                icon: Icon(
                  Icons.dashboard_outlined,
                  color: _currentIndex == 0 ? AppTheme.primaryColor : AppTheme.textLightColor,
                ),
                onPressed: () => setState(() => _currentIndex = 0),
                tooltip: 'Dashboard',
              ),
              // History Tab Button
              IconButton(
                icon: Icon(
                  Icons.history,
                  color: _currentIndex == 1 ? AppTheme.primaryColor : AppTheme.textLightColor,
                ),
                onPressed: () => setState(() => _currentIndex = 1),
                tooltip: 'History Log',
              ),
              const SizedBox(width: 40), // Spacer for central FAB
              // Database Tab Button
              IconButton(
                icon: Icon(
                  Icons.biotech,
                  color: _currentIndex == 2 ? AppTheme.primaryColor : AppTheme.textLightColor,
                ),
                onPressed: () => setState(() => _currentIndex = 2),
                tooltip: 'Compound Library',
              ),
              // Settings Tab Button
              IconButton(
                icon: Icon(
                  Icons.settings_outlined,
                  color: _currentIndex == 3 ? AppTheme.primaryColor : AppTheme.textLightColor,
                ),
                onPressed: () => setState(() => _currentIndex = 3),
                tooltip: 'Settings',
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.pushNamed(context, '/drug-input');
        },
        backgroundColor: AppTheme.primaryColor,
        elevation: 6,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: const Icon(Icons.add, color: Colors.white, size: 28),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
    );
  }
}

// Home Tab Content
class DashboardHomeTab extends StatelessWidget {
  const DashboardHomeTab({super.key});

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final predictionProvider = Provider.of<PredictionProvider>(context);

    final recentList = predictionProvider.predictions.take(3).toList();
    final totalPredictions = predictionProvider.predictions.length;
    final activeBindsCount = predictionProvider.predictions.where((p) => p.isActive).length;
    
    double avgConfidence = 0.0;
    if (totalPredictions > 0) {
      final totalConf = predictionProvider.predictions.fold<double>(0, (sum, item) => sum + item.bindingConfidence);
      avgConfidence = (totalConf / totalPredictions) * 100;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'DrugSense AI Suite',
          style: TextStyle(
            color: AppTheme.primaryColor,
            fontWeight: FontWeight.bold,
            letterSpacing: 1,
            fontSize: 20,
          ),
        ),
        actions: [
          if (kIsWeb && authProvider.currentUser?.isAdmin == true)
            IconButton(
              icon: const Icon(Icons.admin_panel_settings_outlined, color: AppTheme.primaryColor, size: 22),
              tooltip: 'Admin Dashboard',
              onPressed: () {
                Navigator.pushNamed(context, '/admin');
              },
            ),
          IconButton(
            icon: const Icon(Icons.chat_bubble_outline, color: AppTheme.primaryColor, size: 20),
            tooltip: 'AI Copilot',
            onPressed: () {
              Navigator.pushNamed(context, '/chatbot');
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout, color: AppTheme.textMediumColor, size: 20),
            tooltip: 'Logout',
            onPressed: () async {
              Provider.of<HistorySyncProvider>(context, listen: false).clearLocalState();
              Provider.of<AdminProvider>(context, listen: false).clearLocalState();
              await authProvider.signOut();
              if (context.mounted) {
                Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
              }
            },
          )
        ],
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // User greeting card
              Text(
                'Welcome, ${authProvider.currentUser?.displayName ?? "Researcher"}',
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppTheme.textDarkColor),
              ),
              const SizedBox(height: 5),
              Text(
                'System Status: Connected (${authProvider.currentUser?.useMockMode == true ? "Local Sim" : "SQLite Sync"})',
                style: const TextStyle(fontSize: 13, color: AppTheme.textMediumColor),
              ),
              const SizedBox(height: 20),

              // Summary Stats Row
              Row(
                children: [
                  Expanded(
                    child: _buildStatCard(
                      'TOTAL RUNS',
                      totalPredictions.toString(),
                      Icons.analytics_outlined,
                      AppTheme.primaryColor,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildStatCard(
                      'ACTIVE BINDS',
                      activeBindsCount.toString(),
                      Icons.verified_user_outlined,
                      Colors.greenAccent,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildStatCard(
                      'AVG CONF.',
                      '${avgConfidence.toStringAsFixed(1)}%',
                      Icons.insights,
                      AppTheme.accentColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 25),

              // Quick Actions Panel
              const Text(
                'Predictive Pipelines',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.textDarkColor),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _buildActionCard(
                      context: context,
                      title: 'Single Docking',
                      subtitle: 'SMILES & NCBI FASTA',
                      icon: Icons.science_outlined,
                      color: AppTheme.primaryColor,
                      onTap: () {
                        Navigator.pushNamed(context, '/drug-input');
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildActionCard(
                      context: context,
                      title: 'Batch Screening',
                      subtitle: 'Upload CSV / SDF',
                      icon: Icons.folder_zip_outlined,
                      color: AppTheme.accentColor,
                      onTap: () {
                        Navigator.pushNamed(context, '/dataset-upload');
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // AI Chatbot Banner/Card
              GestureDetector(
                onTap: () {
                  Navigator.pushNamed(context, '/chatbot');
                },
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [AppTheme.primaryColor.withOpacity(0.08), AppTheme.primaryColor.withOpacity(0.01)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppTheme.primaryColor.withOpacity(0.18)),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: AppTheme.primaryColor.withOpacity(0.12),
                        child: const Icon(Icons.psychology, color: AppTheme.primaryColor, size: 24),
                      ),
                      const SizedBox(width: 14),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'DrugSense AI Copilot',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppTheme.textDarkColor),
                            ),
                            SizedBox(height: 3),
                            Text(
                              'Analyze SMILES, Kd values, IC50, cLogP and biological targets with AI',
                              style: TextStyle(fontSize: 11, color: AppTheme.textMediumColor),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.arrow_forward_ios, size: 14, color: AppTheme.primaryColor),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 25),

              // Interactive Chart Section
              if (totalPredictions > 0) ...[
                const Text(
                  'Simulation Analytics',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.textDarkColor),
                ),
                const SizedBox(height: 12),
                Container(
                  height: 200,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.secondaryBackground,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.black12),
                  ),
                  child: LineChart(
                    LineChartData(
                      gridData: const FlGridData(show: false),
                      titlesData: const FlTitlesData(show: false),
                      borderData: FlBorderData(show: false),
                      lineBarsData: [
                        LineChartBarData(
                          spots: _generateChartSpots(predictionProvider.predictions),
                          isCurved: true,
                          color: AppTheme.primaryColor,
                          barWidth: 3,
                          dotData: const FlDotData(show: true),
                          belowBarData: BarAreaData(
                            show: true,
                            color: AppTheme.primaryColor.withOpacity(0.1),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 25),
              ],

              // Recent Predictions List
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Recent Simulations',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  if (predictionProvider.predictions.isNotEmpty)
                    TextButton(
                      onPressed: () {
                        // Switch to History tab in parent state
                        final state = context.findAncestorStateOfType<_DashboardScreenState>();
                        state?.changeTab(1);
                      },
                      child: const Text(
                        'View All',
                        style: TextStyle(color: AppTheme.primaryColor),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),

              if (recentList.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(30),
                  decoration: BoxDecoration(
                    color: AppTheme.secondaryBackground,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.black12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.015),
                        blurRadius: 10,
                        spreadRadius: 1,
                      )
                    ],
                  ),
                  child: const Column(
                    children: [
                      Icon(Icons.bubble_chart_outlined, size: 60, color: AppTheme.textLightColor),
                      SizedBox(height: 15),
                      Text(
                        'No Predictions Logged Yet',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.textDarkColor),
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Tap the "+" button below to run your first Drug-Target Interaction prediction.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 13, color: AppTheme.textMediumColor),
                      ),
                    ],
                  ),
                )
              else
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: recentList.length,
                  itemBuilder: (context, index) {
                    final item = recentList[index];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: AppTheme.secondaryBackground,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: item.isActive
                              ? AppTheme.primaryColor.withOpacity(0.3)
                              : Colors.black12,
                          width: 1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.015),
                            blurRadius: 10,
                            spreadRadius: 1,
                          )
                        ],
                      ),
                      child: ListTile(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => PredictionResultsScreen(prediction: item),
                            ),
                          );
                        },
                        leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: item.isActive
                                ? AppTheme.primaryColor.withOpacity(0.1)
                                : Colors.black.withOpacity(0.04),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            item.isActive ? Icons.verified : Icons.close,
                            color: item.isActive ? AppTheme.primaryColor : AppTheme.textLightColor,
                            size: 20,
                          ),
                        ),
                        title: Text(
                          '${item.drug.name} ── ${item.protein.name}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.textDarkColor),
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 4.0),
                          child: Text(
                            'Kd: ${item.affinityKd.toStringAsFixed(2)} nM  |  Conf: ${(item.bindingConfidence * 100).toStringAsFixed(1)}%',
                            style: const TextStyle(fontSize: 12, color: AppTheme.textMediumColor),
                          ),
                        ),
                        trailing: const Icon(Icons.arrow_forward_ios, size: 14, color: AppTheme.textLightColor),
                      ),
                    );
                  },
                ),
              const SizedBox(height: 30), // Padding for FloatingActionButton
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
      decoration: BoxDecoration(
        color: AppTheme.secondaryBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 10,
            spreadRadius: 1,
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(icon, color: color, size: 20),
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              )
            ],
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppTheme.textDarkColor),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w600, color: AppTheme.textMediumColor, letterSpacing: 0.5),
          ),
        ],
      ),
    );
  }

  Widget _buildActionCard({
    required BuildContext context,
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.secondaryBackground,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.15)),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.02),
              blurRadius: 10,
              spreadRadius: 1,
            )
          ]
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(icon, color: color, size: 24),
                const Icon(Icons.arrow_forward_sharp, color: AppTheme.textLightColor, size: 16),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              title,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppTheme.textDarkColor),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: const TextStyle(fontSize: 10, color: AppTheme.textMediumColor),
            ),
          ],
        ),
      ),
    );
  }

  List<FlSpot> _generateChartSpots(List<PredictionModel> predictions) {
    // Generate spots based on predictions list
    final List<FlSpot> spots = [];
    final items = predictions.reversed.toList();
    for (int i = 0; i < items.length; i++) {
      // Map index to affinity or index to confidence
      spots.add(FlSpot(i.toDouble(), items[i].bindingConfidence * 10));
    }
    return spots;
  }
}
