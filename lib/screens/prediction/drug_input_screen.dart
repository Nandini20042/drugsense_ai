import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../models/drug_model.dart';
import '../../models/protein_model.dart';
import '../../providers/database_provider.dart';
import '../../providers/history_sync_provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'model_selection_screen.dart';

class DrugInputScreen extends StatefulWidget {
  const DrugInputScreen({super.key});

  @override
  State<DrugInputScreen> createState() => _DrugInputScreenState();
}

class _DrugInputScreenState extends State<DrugInputScreen> {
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

  bool _isValidSmiles(String smiles) {
    if (smiles.trim().isEmpty) return false;
    if (smiles.contains(RegExp(r'\s'))) return false;
    return smiles.contains(RegExp(r'[C,c,N,n,O,o,S,s,F,Cl,Br,I,P]'));
  }

  bool _isValidFasta(String fasta) {
    String cleanSeq = fasta.trim();
    if (cleanSeq.isEmpty) return false;
    
    if (cleanSeq.startsWith('>')) {
      final lines = cleanSeq.split('\n');
      if (lines.length > 1) {
        cleanSeq = lines.sublist(1).join('');
      } else {
        return false;
      }
    }
    
    cleanSeq = cleanSeq.replaceAll(RegExp(r'\s+'), '').toUpperCase();
    if (cleanSeq.isEmpty) return false;
    
    final validAA = RegExp(r'^[ACDEFGHIKLMNPQRSTVWY]+$');
    return validAA.hasMatch(cleanSeq);
  }

  void _proceedToModelSelection() async {
    if (!_formKey.currentState!.validate()) return;

    final dbProvider = Provider.of<DatabaseProvider>(context, listen: false);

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

    // Save medicine search/selection to shared SQLite backend
    await Provider.of<HistorySyncProvider>(context, listen: false).saveMedicineSearch(
      drug.name,
      '${drug.formula} | SMILES: ${drug.smiles} | ${drug.description}',
    );

    // Navigate to model selection page
    if (mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ModelSelectionScreen(
            drug: drug,
            protein: protein,
          ),
        ),
      );
    }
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
                  Text(
                    'NCBI Protein Search',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textDarkColor,
                    ),
                  ),
                ],
              ),
              content: SizedBox(
                width: 400,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: queryController,
                            style: const TextStyle(color: AppTheme.textDarkColor),
                            decoration: const InputDecoration(
                              hintText: 'Enter protein name (e.g. insulin)',
                              hintStyle: TextStyle(fontSize: 12, color: AppTheme.textLightColor),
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
                        style: TextStyle(color: AppTheme.textMediumColor, fontSize: 12),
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
                                  Navigator.pop(context);
                                  _showNcbiFetchOverlay(dbProvider, result);
                                },
                                contentPadding: EdgeInsets.zero,
                                title: Text(
                                  result['title'] ?? '',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.textDarkColor,
                                  ),
                                ),
                                subtitle: Text(
                                  'Accession: ${result['accession']}  |  Length: ${result['length']} aa',
                                  style: const TextStyle(fontSize: 11, color: AppTheme.textMediumColor),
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
                  child: const Text('CANCEL', style: TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.bold)),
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
        return AlertDialog(
          backgroundColor: AppTheme.secondaryBackground,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          content: Padding(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(color: AppTheme.primaryColor),
                const SizedBox(height: 20),
                Text(
                  'Downloading FASTA Sequence...',
                  style: TextStyle(color: AppTheme.textDarkColor, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
        );
      },
    );

    final String? fasta = await dbProvider.fetchNcbiFasta(result['uid'] ?? '');
    
    if (mounted) {
      Navigator.pop(context);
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
        title: const Text('INTERACTION INPUTS'),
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
                 _useCustomDrug
                    ? _buildCustomDrugFields()
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildPreloadedDrugDropdown(dbProvider),
                          if (_selectedDrug != null) ...[
                            const SizedBox(height: 6),
                            Align(
                              alignment: Alignment.centerRight,
                              child: InkWell(
                                onTap: () async {
                                  final smiles = _selectedDrug!.smiles;
                                  final url = Uri.parse('https://pubchem.ncbi.nlm.nih.gov/#query=${Uri.encodeComponent(smiles)}');
                                  if (await canLaunchUrl(url)) {
                                    await launchUrl(url, mode: LaunchMode.externalApplication);
                                  } else {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('Could not open PubChem link')),
                                    );
                                  }
                                },
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      'View selected compound on PubChem',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: AppTheme.primaryColor,
                                        fontWeight: FontWeight.bold,
                                        decoration: TextDecoration.underline,
                                      ),
                                    ),
                                    SizedBox(width: 4),
                                    Icon(
                                      Icons.open_in_new,
                                      size: 11,
                                      color: AppTheme.primaryColor,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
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
                    label: const Text('SEARCH & IMPORT FROM NCBI DATABASE', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11)),
                  ),
                  const SizedBox(height: 12),
                ],
                _useCustomProtein ? _buildCustomProteinFields() : _buildPreloadedProteinDropdown(dbProvider),
                const SizedBox(height: 40),

                // Continue Button
                ElevatedButton(
                  onPressed: _proceedToModelSelection,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    shadowColor: AppTheme.primaryColor.withOpacity(0.3),
                    elevation: 5,
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'SELECT AI PREDICTION MODEL',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, letterSpacing: 0.5),
                      ),
                      SizedBox(width: 8),
                      Icon(Icons.arrow_forward, color: Colors.white, size: 20),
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
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppTheme.textDarkColor),
        ),
        Row(
          children: [
            Text(
              isCustom ? 'Custom Text' : 'Select Library',
              style: const TextStyle(fontSize: 11, color: AppTheme.primaryColor, fontWeight: FontWeight.bold),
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
        border: Border.all(color: Colors.black12),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<DrugModel>(
          hint: const Text('Select a drug from reference database', style: TextStyle(color: AppTheme.textMediumColor, fontSize: 13)),
          value: _selectedDrug,
          isExpanded: true,
          dropdownColor: AppTheme.secondaryBackground,
          style: const TextStyle(color: AppTheme.textDarkColor, fontSize: 14),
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
        border: Border.all(color: Colors.black12),
      ),
      child: Column(
        children: [
          TextFormField(
            controller: _drugNameController,
            style: const TextStyle(color: AppTheme.textDarkColor),
            decoration: const InputDecoration(
              labelText: 'COMPOUND NAME',
              labelStyle: TextStyle(fontSize: 10, letterSpacing: 0.5),
            ),
            validator: (v) => (v == null || v.trim().isEmpty) ? 'Name is required' : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _drugSmilesController,
            style: const TextStyle(color: AppTheme.textDarkColor),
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
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerRight,
            child: InkWell(
              onTap: () async {
                final url = Uri.parse('https://pubchem.ncbi.nlm.nih.gov/');
                if (await canLaunchUrl(url)) {
                  await launchUrl(url, mode: LaunchMode.externalApplication);
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Could not open PubChem')),
                  );
                }
              },
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Search structures on PubChem',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppTheme.primaryColor,
                      fontWeight: FontWeight.bold,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                  SizedBox(width: 4),
                  Icon(
                    Icons.open_in_new,
                    size: 11,
                    color: AppTheme.primaryColor,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _drugFormulaController,
                  style: const TextStyle(color: AppTheme.textDarkColor),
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
                  style: const TextStyle(color: AppTheme.textDarkColor),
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
                  style: const TextStyle(color: AppTheme.textDarkColor),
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
        border: Border.all(color: Colors.black12),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<ProteinModel>(
          hint: const Text('Select a protein from reference database', style: TextStyle(color: AppTheme.textMediumColor, fontSize: 13)),
          value: _selectedProtein,
          isExpanded: true,
          dropdownColor: AppTheme.secondaryBackground,
          style: const TextStyle(color: AppTheme.textDarkColor, fontSize: 14),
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
        border: Border.all(color: Colors.black12),
      ),
      child: Column(
        children: [
          TextFormField(
            controller: _proteinNameController,
            style: const TextStyle(color: AppTheme.textDarkColor),
            decoration: const InputDecoration(
              labelText: 'PROTEIN TARGET NAME',
              labelStyle: TextStyle(fontSize: 10, letterSpacing: 0.5),
            ),
            validator: (v) => (v == null || v.trim().isEmpty) ? 'Protein name is required' : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _proteinFastaController,
            style: const TextStyle(color: AppTheme.textDarkColor),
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
                  style: const TextStyle(color: AppTheme.textDarkColor),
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
                  style: const TextStyle(color: AppTheme.textDarkColor),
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
