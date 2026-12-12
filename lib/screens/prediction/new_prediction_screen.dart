import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../models/drug_model.dart';
import '../../models/protein_model.dart';
import '../../providers/database_provider.dart';
import '../../providers/prediction_provider.dart';
import 'prediction_results_screen.dart';

class NewPredictionScreen extends StatefulWidget {
  const NewPredictionScreen({super.key});

  @override
  State<NewPredictionScreen> createState() => _NewPredictionScreenState();
}

class _NewPredictionScreenState extends State<NewPredictionScreen> {
  final _formKey = GlobalKey<FormState>();

  // Drug Inputs
  bool _useCustomDrug = false;
  DrugModel? _selectedDrug;
  final _drugNameController = TextEditingController();
  final _drugSmilesController = TextEditingController();
  final _drugFormulaController = TextEditingController();
  final _drugWeightController = TextEditingController();
  final _drugLogpController = TextEditingController();

  // Protein Inputs
  bool _useCustomProtein = false;
  ProteinModel? _selectedProtein;
  final _proteinNameController = TextEditingController();
  final _proteinFastaController = TextEditingController();
  final _proteinUniprotController = TextEditingController();
  final _proteinWeightController = TextEditingController();

  // Model Config
  String _selectedModel = 'DeepDTI (Default)';
  final List<String> _models = ['DeepDTI (Default)', 'GraphDTA (Bio-Graphs)', 'TransformerCPI (Cross-Attention)'];

  bool _isValidSmiles(String smiles) {
    if (smiles.trim().isEmpty) return false;
    if (smiles.contains(RegExp(r'\s'))) return false;
    // SMILES must contain elements
    return smiles.contains(RegExp(r'[C,c,N,n,O,o,S,s,F,Cl,Br,I,P]'));
  }

  bool _isValidFasta(String fasta) {
    String cleanSeq = fasta.trim();
    if (cleanSeq.isEmpty) return false;
    
    // Parse fasta header if present
    if (cleanSeq.startsWith('>')) {
      final lines = cleanSeq.split('\n');
      if (lines.length > 1) {
        cleanSeq = lines.sublist(1).join('');
      } else {
        return false;
      }
    }
    
    // Clean whitespaces & uppercase
    cleanSeq = cleanSeq.replaceAll(RegExp(r'\s+'), '').toUpperCase();
    if (cleanSeq.isEmpty) return false;
    
    // Match only standard IUPAC amino acid characters
    final validAA = RegExp(r'^[ACDEFGHIKLMNPQRSTVWY]+$');
    return validAA.hasMatch(cleanSeq);
  }

  void _runSimulation() async {
    if (!_formKey.currentState!.validate()) return;

    final dbProvider = Provider.of<DatabaseProvider>(context, listen: false);
    final predProvider = Provider.of<PredictionProvider>(context, listen: false);

    DrugModel drug;
    if (_useCustomDrug) {
      drug = DrugModel(
        id: 'drug_custom_${DateTime.now().millisecondsSinceEpoch}',
        name: _drugNameController.text.trim(),
        smiles: _drugSmilesController.text.trim(),
        formula: _drugFormulaController.text.trim().isEmpty ? 'C12H18O2' : _drugFormulaController.text.trim(),
        molecularWeight: double.tryParse(_drugWeightController.text) ?? 250.0,
        clogP: double.tryParse(_drugLogpController.text) ?? 2.1,
        hBondDonors: 2,
        hBondAcceptors: 4,
        description: 'Custom user defined compound.',
      );
      // Save to database library
      await dbProvider.addCustomDrug(drug);
    } else {
      if (_selectedDrug == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select a drug compound')),
        );
        return;
      }
      drug = _selectedDrug!;
    }

    ProteinModel protein;
    if (_useCustomProtein) {
      protein = ProteinModel(
        id: 'prot_custom_${DateTime.now().millisecondsSinceEpoch}',
        name: _proteinNameController.text.trim(),
        uniprotId: _proteinUniprotController.text.trim().isEmpty ? 'CUSTOM' : _proteinUniprotController.text.trim().toUpperCase(),
        geneName: _proteinNameController.text.trim().split(' ')[0].toUpperCase(),
        organism: 'Homo Sapiens (Human)',
        fastaSequence: _proteinFastaController.text.replaceAll(RegExp(r'\s+'), '').toUpperCase(),
        molecularWeight: double.tryParse(_proteinWeightController.text) ?? 55.0,
        description: 'Custom target sequence.',
      );
      // Save to database library
      await dbProvider.addCustomProtein(protein);
    } else {
      if (_selectedProtein == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select a target protein')),
        );
        return;
      }
      protein = _selectedProtein!;
    }

    // Trigger full fullscreen progress dialog overlay
    _showProgressOverlay();

    final result = await predProvider.runDtiPrediction(
      drug: drug,
      protein: protein,
      modelName: _selectedModel,
    );

    if (mounted) {
      Navigator.pop(context); // Pop loading dialog
      if (result != null) {
        // Direct to prediction detail
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => PredictionResultsScreen(prediction: result),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(predProvider.errorMessage ?? 'Interaction simulation failed'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  void _showProgressOverlay() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return WillPopScope(
          onWillPop: () async => false, // Disable physical back button during simulation
          child: Dialog(
            backgroundColor: Colors.transparent,
            insetPadding: EdgeInsets.zero,
            child: Consumer<PredictionProvider>(
              builder: (context, provider, child) {
                return Container(
                  width: double.infinity,
                  height: double.infinity,
                  color: AppTheme.backgroundColor.withOpacity(0.95),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Loading indicator / chemical particles mock
                      SizedBox(
                        width: 120,
                        height: 120,
                        child: Stack(
                          children: [
                            const Center(
                              child: SizedBox(
                                width: 90,
                                height: 90,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation(AppTheme.primaryColor),
                                ),
                              ),
                            ),
                            Center(
                              child: Container(
                                width: 50,
                                height: 50,
                                decoration: BoxDecoration(
                                  color: AppTheme.primaryColor.withOpacity(0.1),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.biotech,
                                  color: AppTheme.primaryColor,
                                  size: 30,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 40),
                      const Text(
                        'ANALYZING INTERACTIONS',
                        style: TextStyle(
                          color: AppTheme.primaryColor,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 2.0,
                        ),
                      ),
                      const SizedBox(height: 15),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 40.0),
                        child: Text(
                          provider.predictionStatus,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 14,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }

  void _openNcbiSearchDialog(DatabaseProvider dbProvider) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        final queryController = TextEditingController();
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              backgroundColor: AppTheme.secondaryBackground,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: const Row(
                children: [
                  Icon(Icons.cloud_download, color: AppTheme.primaryColor),
                  SizedBox(width: 10),
                  Text('NCBI Protein Search', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ],
              ),
              content: SizedBox(
                width: 400,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Search bar
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: queryController,
                            decoration: const InputDecoration(
                              hintText: 'Enter protein name (e.g. insulin)',
                              hintStyle: TextStyle(fontSize: 12, color: Colors.white30),
                            ),
                            onSubmitted: (val) async {
                              if (val.trim().isNotEmpty) {
                                setStateDialog(() {});
                                await dbProvider.searchNcbiProteins(val.trim());
                                setStateDialog(() {});
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        IconButton(
                          icon: const Icon(Icons.search, color: AppTheme.primaryColor),
                          onPressed: () async {
                            final query = queryController.text.trim();
                            if (query.isNotEmpty) {
                              setStateDialog(() {});
                              await dbProvider.searchNcbiProteins(query);
                              setStateDialog(() {});
                            }
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 15),

                    // Results or loaders
                    if (dbProvider.isSearchingNcbi)
                      const Padding(
                        padding: EdgeInsets.all(20.0),
                        child: CircularProgressIndicator(color: AppTheme.primaryColor),
                      )
                    else if (dbProvider.ncbiErrorMessage != null)
                      Text(
                        dbProvider.ncbiErrorMessage!,
                        style: const TextStyle(color: Colors.redAccent, fontSize: 12),
                      )
                    else if (dbProvider.ncbiResults.isEmpty)
                      const Text(
                        'Search to load reference target proteins.',
                        style: TextStyle(color: Colors.white30, fontSize: 12),
                      )
                    else
                      Flexible(
                        child: Container(
                          constraints: const BoxConstraints(maxHeight: 250),
                          child: ListView.builder(
                            shrinkWrap: true,
                            itemCount: dbProvider.ncbiResults.length,
                            itemBuilder: (context, index) {
                              final result = dbProvider.ncbiResults[index];
                              return ListTile(
                                onTap: () async {
                                  Navigator.pop(context); // Pop search dialog
                                  _showNcbiFetchOverlay(dbProvider, result);
                                },
                                contentPadding: EdgeInsets.zero,
                                title: Text(
                                  result['title'] ?? '',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                                ),
                                subtitle: Text(
                                  'Accession: ${result['accession']}  |  Length: ${result['length']} aa',
                                  style: const TextStyle(fontSize: 11, color: Colors.white54),
                                ),
                                trailing: const Icon(Icons.download, color: AppTheme.primaryColor, size: 18),
                              );
                            },
                          ),
                        ),
                      )
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    dbProvider.clearNcbiSearch();
                    Navigator.pop(context);
                  },
                  child: const Text('CANCEL', style: TextStyle(color: Colors.white60)),
                )
              ],
            );
          },
        );
      },
    );
  }

  void _showNcbiFetchOverlay(DatabaseProvider dbProvider, Map<String, String> result) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return const Dialog(
          backgroundColor: Colors.transparent,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: AppTheme.primaryColor),
              SizedBox(height: 15),
              Text(
                'Downloading FASTA Sequence...',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        );
      },
    );

    final String? fasta = await dbProvider.fetchNcbiFasta(result['uid'] ?? '');
    
    if (mounted) {
      Navigator.pop(context); // Pop progress dialog
      if (fasta != null && fasta.isNotEmpty) {
        setState(() {
          _proteinNameController.text = result['title'] ?? '';
          _proteinUniprotController.text = result['accession'] ?? '';
          _proteinFastaController.text = fasta;
          
          final double length = double.tryParse(result['length'] ?? '0') ?? 0.0;
          _proteinWeightController.text = ((length * 110) / 1000).toStringAsFixed(1);
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Target ${result['accession']} imported successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(dbProvider.ncbiErrorMessage ?? 'Failed to download NCBI sequence'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final dbProvider = Provider.of<DatabaseProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('NEW DTI PREDICTION'),
        titleTextStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 1.5),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // DRUG SELECTION CARD
                _buildSectionHeader('1. Chemical Compound (Drug)', _useCustomDrug, (val) {
                  setState(() => _useCustomDrug = val);
                }),
                const SizedBox(height: 12),
                _useCustomDrug ? _buildCustomDrugFields() : _buildPreloadedDrugDropdown(dbProvider),
                const SizedBox(height: 25),

                // PROTEIN SELECTION CARD
                _buildSectionHeader('2. Target Protein receptor', _useCustomProtein, (val) {
                  setState(() => _useCustomProtein = val);
                }),
                const SizedBox(height: 12),
                if (_useCustomProtein) ...[
                  ElevatedButton.icon(
                    onPressed: () => _openNcbiSearchDialog(dbProvider),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryColor.withOpacity(0.15),
                      foregroundColor: AppTheme.primaryColor,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      side: const BorderSide(color: AppTheme.primaryColor, width: 1),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    icon: const Icon(Icons.cloud_download_outlined, size: 20),
                    label: const Text('SEARCH & IMPORT FROM NCBI DATABASE', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                  ),
                  const SizedBox(height: 12),
                ],
                _useCustomProtein ? _buildCustomProteinFields() : _buildPreloadedProteinDropdown(dbProvider),
                const SizedBox(height: 25),

                // MODEL CONFIGURATION CARD
                const Text(
                  '3. Predictive Model Architecture',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white70),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.secondaryBackground,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.white10),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _selectedModel,
                      isExpanded: true,
                      dropdownColor: AppTheme.secondaryBackground,
                      icon: const Icon(Icons.keyboard_arrow_down, color: AppTheme.primaryColor),
                      items: _models.map((model) {
                        return DropdownMenuItem<String>(
                          value: model,
                          child: Text(model),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) setState(() => _selectedModel = val);
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 40),

                // Run Button
                ElevatedButton(
                  onPressed: _runSimulation,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    shadowColor: AppTheme.primaryColor.withOpacity(0.3),
                    elevation: 5,
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.bolt, color: Colors.black),
                      SizedBox(width: 10),
                      Text(
                        'RUN AI BINDING SIMULATION',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 0.5),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, bool isCustom, Function(bool) onToggle) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white70),
        ),
        Row(
          children: [
            Text(
              isCustom ? 'Custom Text' : 'Select Library',
              style: const TextStyle(fontSize: 12, color: AppTheme.primaryColor, fontWeight: FontWeight.bold),
            ),
            Switch(
              value: isCustom,
              activeColor: AppTheme.primaryColor,
              onChanged: onToggle,
            ),
          ],
        )
      ],
    );
  }

  Widget _buildPreloadedDrugDropdown(DatabaseProvider dbProvider) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: AppTheme.secondaryBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white10),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<DrugModel>(
          hint: const Text('Select a drug from reference database'),
          value: _selectedDrug,
          isExpanded: true,
          dropdownColor: AppTheme.secondaryBackground,
          icon: const Icon(Icons.keyboard_arrow_down, color: AppTheme.primaryColor),
          items: dbProvider.allDrugs.map((drug) {
            return DropdownMenuItem<DrugModel>(
              value: drug,
              child: Text('${drug.name} (${drug.formula})'),
            );
          }).toList(),
          onChanged: (val) => setState(() => _selectedDrug = val),
        ),
      ),
    );
  }

  Widget _buildCustomDrugFields() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.secondaryBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        children: [
          TextFormField(
            controller: _drugNameController,
            decoration: const InputDecoration(
              labelText: 'COMPOUND NAME',
              labelStyle: TextStyle(fontSize: 10, letterSpacing: 0.5),
            ),
            validator: (v) => (v == null || v.trim().isEmpty) ? 'Name is required' : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _drugSmilesController,
            decoration: const InputDecoration(
              labelText: 'SMILES FORMAT (CHEMICAL STRUCTURE)',
              labelStyle: TextStyle(fontSize: 10, letterSpacing: 0.5),
              hintText: 'e.g., CC(=O)Oc1ccccc1C(=O)O',
            ),
            validator: (v) {
              if (v == null || v.trim().isEmpty) return 'SMILES notation is required';
              if (!_isValidSmiles(v)) return 'Invalid SMILES sequence characters';
              return null;
            },
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _drugFormulaController,
                  decoration: const InputDecoration(
                    labelText: 'MOLECULAR FORMULA',
                    labelStyle: TextStyle(fontSize: 10, letterSpacing: 0.5),
                    hintText: 'C9H8O4',
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: _drugWeightController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'MOL. WEIGHT (g/mol)',
                    labelStyle: TextStyle(fontSize: 10, letterSpacing: 0.5),
                    hintText: '180.16',
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: _drugLogpController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'cLogP',
                    labelStyle: TextStyle(fontSize: 10, letterSpacing: 0.5),
                    hintText: '1.19',
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPreloadedProteinDropdown(DatabaseProvider dbProvider) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: AppTheme.secondaryBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white10),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<ProteinModel>(
          hint: const Text('Select a protein from reference database'),
          value: _selectedProtein,
          isExpanded: true,
          dropdownColor: AppTheme.secondaryBackground,
          icon: const Icon(Icons.keyboard_arrow_down, color: AppTheme.primaryColor),
          items: dbProvider.allProteins.map((prot) {
            return DropdownMenuItem<ProteinModel>(
              value: prot,
              child: Text('${prot.name} (${prot.uniprotId})'),
            );
          }).toList(),
          onChanged: (val) => setState(() => _selectedProtein = val),
        ),
      ),
    );
  }

  Widget _buildCustomProteinFields() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.secondaryBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        children: [
          TextFormField(
            controller: _proteinNameController,
            decoration: const InputDecoration(
              labelText: 'PROTEIN TARGET NAME',
              labelStyle: TextStyle(fontSize: 10, letterSpacing: 0.5),
            ),
            validator: (v) => (v == null || v.trim().isEmpty) ? 'Protein name is required' : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _proteinFastaController,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'FASTA AMINO ACID SEQUENCE',
              labelStyle: TextStyle(fontSize: 10, letterSpacing: 0.5),
              hintText: 'e.g., MRPSGTAGAALLALLAALCPASR...',
            ),
            validator: (v) {
              if (v == null || v.trim().isEmpty) return 'FASTA sequence is required';
              if (!_isValidFasta(v)) return 'Invalid sequence. Must only contain IUPAC peptide letters.';
              return null;
            },
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _proteinUniprotController,
                  decoration: const InputDecoration(
                    labelText: 'UNIPROT ID',
                    labelStyle: TextStyle(fontSize: 10, letterSpacing: 0.5),
                    hintText: 'P00533',
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: TextFormField(
                  controller: _proteinWeightController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'MOL. WEIGHT (kDa)',
                    labelStyle: TextStyle(fontSize: 10, letterSpacing: 0.5),
                    hintText: '134.3',
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
