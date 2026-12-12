import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/prediction_provider.dart';
import '../../providers/history_sync_provider.dart';
import '../prediction/prediction_results_screen.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _activeFilter = 'All'; // 'All', 'Active Binds', 'Inactive'
  String _modelFilter = 'All'; // 'All', 'DeepDTI', 'GraphDTA', 'TransformerCPI'

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final predictionProvider = Provider.of<PredictionProvider>(context);
    final historySyncProvider = Provider.of<HistorySyncProvider>(context);
    
    // Process search & filters
    final filteredList = predictionProvider.predictions.where((pred) {
      final matchesSearch = pred.drug.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          pred.protein.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          pred.protein.uniprotId.toLowerCase().contains(_searchQuery.toLowerCase());
      
      bool matchesStatus = true;
      if (_activeFilter == 'Active Binds') {
        matchesStatus = pred.isActive;
      } else if (_activeFilter == 'Inactive') {
        matchesStatus = !pred.isActive;
      }

      bool matchesModel = true;
      if (_modelFilter != 'All') {
        matchesModel = pred.modelName.contains(_modelFilter);
      }

      return matchesSearch && matchesStatus && matchesModel;
    }).toList();

    final filteredMedicineList = historySyncProvider.medicineHistory.where((med) {
      return med.medicineName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          med.description.toLowerCase().contains(_searchQuery.toLowerCase());
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'SIMULATION HISTORY',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 1),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: AppTheme.textMediumColor),
            tooltip: 'Sync Medicine History',
            onPressed: () {
              historySyncProvider.loadMedicineHistory();
            },
          ),
          if (predictionProvider.predictions.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep, color: AppTheme.textMediumColor),
              onPressed: () {
                _confirmClearAll(context, predictionProvider);
              },
            ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppTheme.primaryColor,
          labelColor: AppTheme.primaryColor,
          unselectedLabelColor: AppTheme.textMediumColor,
          labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, letterSpacing: 0.5),
          tabs: const [
            Tab(text: 'SIMULATIONS'),
            Tab(text: 'MEDICINE HISTORY'),
          ],
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20.0),
        child: Column(
          children: [
            // 1. SEARCH BAR
            TextField(
              controller: _searchController,
              style: const TextStyle(color: AppTheme.textDarkColor),
              decoration: InputDecoration(
                hintText: 'Search by drug or target sequence...',
                hintStyle: const TextStyle(color: AppTheme.textLightColor),
                prefixIcon: const Icon(Icons.search, color: AppTheme.textLightColor),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 16, color: AppTheme.textMediumColor),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
                filled: true,
                fillColor: AppTheme.secondaryBackground,
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Colors.black12),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppTheme.primaryColor),
                ),
              ),
              onChanged: (val) {
                setState(() => _searchQuery = val);
              },
            ),
            const SizedBox(height: 12),

            // 2. FILTER PIPES & TAB VIEWS
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  Column(
                    children: [
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _buildFilterChip('All Statuses', _activeFilter == 'All', () {
                              setState(() => _activeFilter = 'All');
                            }),
                            const SizedBox(width: 8),
                            _buildFilterChip('Active Binds', _activeFilter == 'Active Binds', () {
                              setState(() => _activeFilter = 'Active Binds');
                            }),
                            const SizedBox(width: 8),
                            _buildFilterChip('Inactive', _activeFilter == 'Inactive', () {
                              setState(() => _activeFilter = 'Inactive');
                            }),
                            const SizedBox(width: 15),
                            Container(width: 1, height: 20, color: Colors.black12),
                            const SizedBox(width: 15),
                            _buildFilterChip('All Models', _modelFilter == 'All', () {
                              setState(() => _modelFilter = 'All');
                            }),
                            const SizedBox(width: 8),
                            _buildFilterChip('DeepDTI', _modelFilter == 'DeepDTI', () {
                              setState(() => _modelFilter = 'DeepDTI');
                            }),
                            const SizedBox(width: 8),
                            _buildFilterChip('GraphDTA', _modelFilter == 'GraphDTA', () {
                              setState(() => _modelFilter = 'GraphDTA');
                            }),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Expanded(
                        child: predictionProvider.isLoading
                            ? const Center(child: CircularProgressIndicator(color: AppTheme.primaryColor))
                            : filteredList.isEmpty
                                ? _buildEmptyState()
                                : ListView.builder(
                                    itemCount: filteredList.length,
                                    itemBuilder: (context, index) {
                                      final item = filteredList[index];
                                      return Container(
                                        margin: const EdgeInsets.only(bottom: 12),
                                        decoration: BoxDecoration(
                                          color: AppTheme.secondaryBackground,
                                          borderRadius: BorderRadius.circular(16),
                                          border: Border.all(
                                            color: item.isActive
                                                ? Colors.green.withOpacity(0.3)
                                                : Colors.black12,
                                            width: 1,
                                          ),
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
                                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                          leading: Container(
                                            padding: const EdgeInsets.all(10),
                                            decoration: BoxDecoration(
                                              color: item.isActive
                                                  ? Colors.green.withOpacity(0.15)
                                                  : Colors.black.withOpacity(0.05),
                                              shape: BoxShape.circle,
                                            ),
                                            child: Icon(
                                              item.isActive ? Icons.verified_user : Icons.gpp_bad,
                                              color: item.isActive ? Colors.green : AppTheme.textLightColor,
                                              size: 22,
                                            ),
                                          ),
                                          title: Text(
                                            '${item.drug.name} ── ${item.protein.geneName}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.textDarkColor),
                                          ),
                                          subtitle: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              const SizedBox(height: 6),
                                              Text(
                                                'Kd: ${item.affinityKd.toStringAsFixed(2)} nM  |  Conf: ${(item.bindingConfidence * 100).toStringAsFixed(1)}%',
                                                style: const TextStyle(fontSize: 12, color: AppTheme.textMediumColor),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                'Model: ${item.modelName}  |  ${item.predictionDate.toString().substring(0, 10)}',
                                                style: const TextStyle(fontSize: 10, color: AppTheme.textLightColor),
                                              ),
                                            ],
                                          ),
                                          trailing: PopupMenuButton<String>(
                                            icon: const Icon(Icons.more_vert, color: AppTheme.textMediumColor),
                                            color: AppTheme.secondaryBackground,
                                            onSelected: (action) {
                                              if (action == 'pdf') {
                                                predictionProvider.exportPdfReport(item);
                                              } else if (action == 'delete') {
                                                predictionProvider.deletePrediction(item.id);
                                              }
                                            },
                                            itemBuilder: (context) => [
                                              const PopupMenuItem(
                                                value: 'pdf',
                                                child: Row(
                                                  children: [
                                                    Icon(Icons.picture_as_pdf, size: 16, color: AppTheme.primaryColor),
                                                    SizedBox(width: 8),
                                                    Text('Export PDF', style: TextStyle(fontSize: 13, color: AppTheme.textDarkColor)),
                                                  ],
                                                ),
                                              ),
                                              PopupMenuItem(
                                                value: 'delete',
                                                child: Row(
                                                  children: [
                                                    Icon(Icons.delete, size: 16, color: Colors.red.shade800),
                                                    const SizedBox(width: 8),
                                                    Text('Delete Log', style: TextStyle(fontSize: 13, color: Colors.red.shade800)),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                      ),
                    ],
                  ),
                  _buildMedicineHistoryTab(historySyncProvider, filteredMedicineList),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMedicineHistoryTab(
    HistorySyncProvider historySyncProvider,
    List<dynamic> filteredMedicineList,
  ) {
    if (historySyncProvider.isLoadingMedicine) {
      return const Center(
        child: CircularProgressIndicator(color: AppTheme.primaryColor),
      );
    }

    if (historySyncProvider.medicineError != null && filteredMedicineList.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.cloud_off, size: 48, color: AppTheme.textLightColor),
              const SizedBox(height: 12),
              Text(
                historySyncProvider.medicineError!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppTheme.textMediumColor, fontSize: 13),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () => historySyncProvider.loadMedicineHistory(),
                child: const Text('RETRY'),
              ),
            ],
          ),
        ),
      );
    }

    if (filteredMedicineList.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.medication_outlined, size: 60, color: AppTheme.textLightColor),
            const SizedBox(height: 16),
            const Text(
              'No Medicine Searches Saved',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppTheme.textMediumColor),
            ),
            const SizedBox(height: 6),
            Text(
              _searchQuery.isNotEmpty
                  ? 'Try adjusting your search query.'
                  : 'Search or select compounds in Catalog or Prediction Input.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: AppTheme.textLightColor),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      itemCount: filteredMedicineList.length,
      itemBuilder: (context, index) {
        final item = filteredMedicineList[index];
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: AppTheme.secondaryBackground,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.black12),
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            leading: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withOpacity(0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.medication, color: AppTheme.primaryColor, size: 22),
            ),
            title: Text(
              item.medicineName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.textDarkColor),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (item.description.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    item.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: AppTheme.textMediumColor),
                  ),
                ],
                const SizedBox(height: 4),
                Text(
                  'Searched: ${item.searchedAt.toString().substring(0, 16)}',
                  style: const TextStyle(fontSize: 10, color: AppTheme.textLightColor),
                ),
              ],
            ),
            trailing: IconButton(
              icon: Icon(Icons.delete_outline, color: Colors.red.shade800),
              tooltip: 'Delete medicine record',
              onPressed: () async {
                await historySyncProvider.deleteMedicine(item.id);
              },
            ),
          ),
        );
      },
    );
  }

  Widget _buildFilterChip(String label, bool isSelected, VoidCallback onTap) {
    return ChoiceChip(
      label: Text(label),
      labelStyle: TextStyle(
        fontSize: 11,
        color: isSelected ? AppTheme.primaryColor : AppTheme.textMediumColor,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
      selected: isSelected,
      onSelected: (val) => onTap(),
      selectedColor: AppTheme.primaryColor.withOpacity(0.15),
      disabledColor: Colors.transparent,
      backgroundColor: Colors.transparent,
      checkmarkColor: AppTheme.primaryColor,
      side: BorderSide(
        color: isSelected ? AppTheme.primaryColor : Colors.black12,
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.history_toggle_off, size: 60, color: AppTheme.textLightColor),
          const SizedBox(height: 16),
          const Text(
            'No History Log Found',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppTheme.textMediumColor),
          ),
          const SizedBox(height: 6),
          Text(
            _searchQuery.isNotEmpty ? 'Try adjusting your search criteria.' : 'Run some predictions to populate details.',
            style: const TextStyle(fontSize: 13, color: AppTheme.textLightColor),
          ),
        ],
      ),
    );
  }

  void _confirmClearAll(BuildContext context, PredictionProvider provider) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: AppTheme.secondaryBackground,
          title: const Text('Clear All History?', style: TextStyle(color: AppTheme.textDarkColor)),
          content: const Text(
            'This will delete all saved Drug-Target interaction simulation records forever. Proceed?',
            style: TextStyle(color: AppTheme.textMediumColor),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('CANCEL', style: TextStyle(color: AppTheme.textMediumColor, fontWeight: FontWeight.bold)),
            ),
            ElevatedButton(
              onPressed: () async {
                await provider.clearAllPredictions();
                if (context.mounted) Navigator.pop(context);
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red.shade800),
              child: const Text('CLEAR ALL', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }
}
