import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../models/drug_model.dart';
import '../../models/protein_model.dart';
import '../../providers/database_provider.dart';
import '../../providers/history_sync_provider.dart';

class DatabaseScreen extends StatefulWidget {
  const DatabaseScreen({super.key});

  @override
  State<DatabaseScreen> createState() => _DatabaseScreenState();
}

class _DatabaseScreenState extends State<DatabaseScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  Widget build(BuildContext context) {
    final dbProvider = Provider.of<DatabaseProvider>(context);

    // Search Filtering
    final filteredDrugs = dbProvider.allDrugs.where((drug) {
      return drug.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          drug.formula.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          drug.smiles.toLowerCase().contains(_searchQuery.toLowerCase());
    }).toList();

    final filteredProteins = dbProvider.allProteins.where((prot) {
      return prot.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          prot.geneName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          prot.uniprotId.toLowerCase().contains(_searchQuery.toLowerCase());
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'COMPOUND CATALOG',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 1),
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppTheme.primaryColor,
          labelColor: AppTheme.primaryColor,
          unselectedLabelColor: Colors.white54,
          labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, letterSpacing: 0.5),
          tabs: const [
            Tab(text: 'CHEMICAL DRUGS', icon: Icon(Icons.science_outlined, size: 20)),
            Tab(text: 'TARGET PROTEINS', icon: Icon(Icons.bubble_chart_outlined, size: 20)),
          ],
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
          children: [
            // SEARCH FIELD
            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search catalog parameters...',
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
              onSubmitted: (val) async {
                final query = val.trim();
                if (query.isEmpty) return;
                final matchedDrugs = dbProvider.allDrugs.where((drug) {
                  return drug.name.toLowerCase().contains(query.toLowerCase()) ||
                      drug.formula.toLowerCase().contains(query.toLowerCase()) ||
                      drug.smiles.toLowerCase().contains(query.toLowerCase());
                }).toList();
                final matchedProteins = dbProvider.allProteins.where((prot) {
                  return prot.name.toLowerCase().contains(query.toLowerCase()) ||
                      prot.geneName.toLowerCase().contains(query.toLowerCase()) ||
                      prot.uniprotId.toLowerCase().contains(query.toLowerCase());
                }).toList();

                final String description = matchedDrugs.isNotEmpty
                    ? '${matchedDrugs.first.formula} | ${matchedDrugs.first.description}'
                    : matchedProteins.isNotEmpty
                        ? '${matchedProteins.first.uniprotId} | ${matchedProteins.first.description}'
                        : 'Catalog search (${matchedDrugs.length} drugs, ${matchedProteins.length} proteins matched)';

                await Provider.of<HistorySyncProvider>(context, listen: false)
                    .saveMedicineSearch(query, description);
              },
            ),
            const SizedBox(height: 16),

            // TAB PAGE DETAILS
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  // tab 1: drugs
                  filteredDrugs.isEmpty
                      ? _buildEmptyState()
                      : ListView.builder(
                          itemCount: filteredDrugs.length,
                          itemBuilder: (context, index) {
                            final item = filteredDrugs[index];
                            return _buildDrugCard(item);
                          },
                        ),

                  // tab 2: proteins
                  filteredProteins.isEmpty
                      ? _buildEmptyState()
                      : ListView.builder(
                          itemCount: filteredProteins.length,
                          itemBuilder: (context, index) {
                            final item = filteredProteins[index];
                            return _buildProteinCard(item);
                          },
                        ),
                ],
              ),
            ),
          ],
        ),
          ),
        ),
      ),
    );
  }

  Widget _buildDrugCard(DrugModel drug) {
    return GestureDetector(
      onTap: () async {
        final saved = await Provider.of<HistorySyncProvider>(context, listen: false)
            .saveMedicineSearch(
          drug.name,
          '${drug.formula} | MW: ${drug.molecularWeight.toStringAsFixed(1)} g/mol | ${drug.description}',
        );
        if (saved != null && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Saved "${drug.name}" to Medicine History'),
              duration: const Duration(seconds: 2),
            ),
          );
        }
      },
      child: Container(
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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                drug.name,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppTheme.primaryColor),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.softMintColor,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  drug.formula,
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            drug.description,
            style: const TextStyle(fontSize: 13, color: AppTheme.textMediumColor, height: 1.4),
          ),
          const Divider(color: Colors.black12, height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildMetricDetail('MW', '${drug.molecularWeight.toStringAsFixed(1)} g/mol'),
              _buildMetricDetail('cLogP', drug.clogP.toStringAsFixed(2)),
              _buildMetricDetail('H-Donors', drug.hBondDonors.toString()),
              _buildMetricDetail('H-Acceptors', drug.hBondAcceptors.toString()),
            ],
          ),
        ],
      ),
      ),
    );
  }

  Widget _buildProteinCard(ProteinModel protein) {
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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  protein.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppTheme.accentColor),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.softMintColor,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  protein.geneName,
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppTheme.primaryColor),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'UniProt ID: ${protein.uniprotId}  |  Source: ${protein.organism}',
            style: const TextStyle(fontSize: 11, color: AppTheme.textLightColor),
          ),
          const SizedBox(height: 10),
          Text(
            protein.description,
            style: const TextStyle(fontSize: 13, color: AppTheme.textMediumColor, height: 1.4),
          ),
          const Divider(color: Colors.black12, height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildMetricDetail('Mol. Mass', '${protein.molecularWeight.toStringAsFixed(1)} kDa'),
              _buildMetricDetail('Sequence Length', '${protein.fastaSequence.length} aa'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetricDetail(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 10, color: AppTheme.textLightColor, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.textDarkColor)),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.inventory_2_outlined, size: 60, color: Colors.black.withOpacity(0.06)),
          const SizedBox(height: 16),
          const Text(
            'No Matches Found',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppTheme.textMediumColor),
          ),
          const SizedBox(height: 6),
          Text(
            'Try altering your search query: "$_searchQuery"',
            style: const TextStyle(fontSize: 13, color: AppTheme.textLightColor),
          ),
        ],
      ),
    );
  }
}
