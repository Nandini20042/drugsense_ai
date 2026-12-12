import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../models/prediction_model.dart';
import '../../providers/prediction_provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../visualization/molecular_viewer_screen.dart';

class PredictionResultsScreen extends StatelessWidget {
  final PredictionModel prediction;

  const PredictionResultsScreen({super.key, required this.prediction});

  @override
  Widget build(BuildContext context) {
    final predProvider = Provider.of<PredictionProvider>(context);

    // Evaluate binding tier
    String bindingTier = 'Weak / Non-Binder';
    Color tierColor = Colors.red.shade800;
    if (prediction.isActive) {
      if (prediction.affinityKd < 5.0) {
        bindingTier = 'Highly Active Binding (Strong)';
        tierColor = Colors.green.shade800;
      } else {
        bindingTier = 'Active Binding (Moderate)';
        tierColor = Colors.amber.shade800;
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('SIMULATION RESULTS'),
        titleTextStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 1.5),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.delete_outline, color: Colors.red.shade800),
            onPressed: () {
              _confirmDelete(context, predProvider);
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. TIER HEADER CARD
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppTheme.secondaryBackground,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: tierColor.withOpacity(0.3), width: 1.5),
                ),
                child: Column(
                  children: [
                    Icon(
                      prediction.isActive ? Icons.verified_user : Icons.gpp_bad,
                      color: tierColor,
                      size: 50,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      bindingTier,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: tierColor,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'AI confidence: ${(prediction.bindingConfidence * 100).toStringAsFixed(1)}%',
                      style: const TextStyle(color: AppTheme.textMediumColor, fontSize: 13),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // 2. RADIAL STATS ROW (Kd, Ki, IC50)
              Row(
                children: [
                  Expanded(
                    child: _buildMetricCard(
                      'Kd (Dissociation)',
                      '${prediction.affinityKd.toStringAsFixed(2)} nM',
                      'Lower is tighter',
                      AppTheme.primaryColor,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildMetricCard(
                      'Ki (Inhibition)',
                      '${prediction.affinityKi.toStringAsFixed(2)} nM',
                      'Enzyme inhibition',
                      AppTheme.accentColor,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildMetricCard(
                      'IC50 (Response)',
                      '${prediction.affinityIC50.toStringAsFixed(2)} nM',
                      'Half-max inhibitory',
                      Colors.purple,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 25),

              // 3. CHEMICAL COMPOUND DETAILS
              _buildExpandableCard(
                title: 'Chemical Compound: ${prediction.drug.name}',
                icon: Icons.science_outlined,
                content: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildRowDetail('Chemical Formula', prediction.drug.formula),
                    _buildRowDetail('Molecular Weight', '${prediction.drug.molecularWeight.toStringAsFixed(2)} g/mol'),
                    _buildRowDetail('cLogP (Solubility)', prediction.drug.clogP.toStringAsFixed(2)),
                    _buildRowDetail('H-Bond Donors', prediction.drug.hBondDonors.toString()),
                    _buildRowDetail('H-Bond Acceptors', prediction.drug.hBondAcceptors.toString()),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('SMILES Notation:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.textMediumColor)),
                        InkWell(
                          onTap: () async {
                            final smiles = prediction.drug.smiles;
                            final url = Uri.parse('https://pubchem.ncbi.nlm.nih.gov/#query=${Uri.encodeComponent(smiles)}');
                            if (await canLaunchUrl(url)) {
                              await launchUrl(url, mode: LaunchMode.externalApplication);
                            } else {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Could not launch PubChem link')),
                              );
                            }
                          },
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Search PubChem',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.primaryColor,
                                  decoration: TextDecoration.underline,
                                ),
                              ),
                              SizedBox(width: 4),
                              Icon(
                                Icons.open_in_new,
                                size: 12,
                                color: AppTheme.primaryColor,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.all(10),
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: AppTheme.softMintColor,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        prediction.drug.smiles,
                        style: const TextStyle(fontFamily: 'monospace', fontSize: 11, color: AppTheme.textDarkColor),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 15),

              // 4. PROTEIN TARGET DETAILS
              _buildExpandableCard(
                title: 'Target Protein: ${prediction.protein.name}',
                icon: Icons.bubble_chart_outlined,
                content: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildRowDetail('Gene Code', prediction.protein.geneName),
                    _buildRowDetail('UniProt ID', prediction.protein.uniprotId),
                    _buildRowDetail('Organism Source', prediction.protein.organism),
                    _buildRowDetail('Molecular Mass', '${prediction.protein.molecularWeight.toStringAsFixed(1)} kDa'),
                    const SizedBox(height: 8),
                    Text(
                      'Primary FASTA Sequence (${prediction.protein.fastaSequence.length} residues):',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.textMediumColor),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      constraints: const BoxConstraints(maxHeight: 80),
                      padding: const EdgeInsets.all(10),
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: AppTheme.softMintColor,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: SingleChildScrollView(
                        child: Text(
                          prediction.protein.fastaSequence,
                          style: const TextStyle(fontFamily: 'monospace', fontSize: 11, color: AppTheme.textDarkColor, letterSpacing: 0.5),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 15),

              // 5. BINDING COORDINATES DETAILS
              _buildExpandableCard(
                title: 'Docking pocket residues',
                icon: Icons.explore_outlined,
                content: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Primary coordinates predicted binding sites:',
                      style: TextStyle(color: AppTheme.textMediumColor),
                    ),
                    const SizedBox(height: 8),
                    prediction.bindingSites.isEmpty
                        ? const Text('No strong sites predicted.', style: TextStyle(color: AppTheme.textLightColor))
                        : Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: prediction.bindingSites.map((site) {
                              return Chip(
                                backgroundColor: AppTheme.softMintColor,
                                side: const BorderSide(color: Colors.black12),
                                label: Text(
                                  'Residue $site: ${prediction.protein.fastaSequence[site]}',
                                  style: const TextStyle(fontSize: 11, color: AppTheme.primaryColor, fontWeight: FontWeight.bold),
                                ),
                              );
                            }).toList(),
                          ),
                    const SizedBox(height: 12),
                    const Text('Binding notes:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppTheme.textMediumColor)),
                    const SizedBox(height: 4),
                    Text(
                      prediction.notes,
                      style: const TextStyle(fontStyle: FontStyle.italic, fontSize: 13, color: AppTheme.textDarkColor),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 30),

              // 6. ACTION BUTTONS (PDF, VISUALIZER)
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        // PDF report export
                        predProvider.exportPdfReport(prediction);
                      },
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        side: const BorderSide(color: AppTheme.primaryColor),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      icon: const Icon(Icons.picture_as_pdf, color: AppTheme.primaryColor),
                      label: const Text(
                        'PDF REPORT',
                        style: TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => MolecularViewerScreen(prediction: prediction),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        backgroundColor: AppTheme.primaryColor,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      icon: const Icon(Icons.blur_on, color: Colors.white),
                      label: const Text(
                        'VISUALIZE 3D',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMetricCard(String title, String value, String subText, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 10),
      decoration: BoxDecoration(
        color: AppTheme.secondaryBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black12),
      ),
      child: Column(
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 9, color: AppTheme.textMediumColor, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: color),
          ),
          const SizedBox(height: 6),
          Text(
            subText,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 8, color: AppTheme.textLightColor),
          ),
        ],
      ),
    );
  }

  Widget _buildExpandableCard({
    required String title,
    required IconData icon,
    required Widget content,
  }) {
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
          Row(
            children: [
              Icon(icon, color: AppTheme.primaryColor, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppTheme.textDarkColor),
                ),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8.0),
            child: Divider(color: Colors.black12),
          ),
          content,
        ],
      ),
    );
  }

  Widget _buildRowDetail(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 12, color: AppTheme.textMediumColor)),
          Text(value, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.textDarkColor)),
        ],
      ),
    );
  }

  void _confirmDelete(BuildContext context, PredictionProvider provider) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: AppTheme.secondaryBackground,
          title: const Text('Delete Simulation?', style: TextStyle(color: AppTheme.textDarkColor)),
          content: const Text(
            'Are you sure you want to delete this prediction log from history?',
            style: TextStyle(color: AppTheme.textMediumColor),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('CANCEL', style: TextStyle(color: AppTheme.textMediumColor, fontWeight: FontWeight.bold)),
            ),
            ElevatedButton(
              onPressed: () async {
                await provider.deletePrediction(prediction.id);
                if (context.mounted) {
                  Navigator.pop(context); // Pop dialog
                  Navigator.pop(context); // Pop results screen back to history/dashboard
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red.shade800),
              child: const Text('DELETE', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }
}
