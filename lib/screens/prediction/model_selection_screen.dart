import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../models/drug_model.dart';
import '../../models/protein_model.dart';
import 'processing_screen.dart';

class ModelSelectionScreen extends StatefulWidget {
  final DrugModel drug;
  final ProteinModel protein;

  const ModelSelectionScreen({
    super.key,
    required this.drug,
    required this.protein,
  });

  @override
  State<ModelSelectionScreen> createState() => _ModelSelectionScreenState();
}

class _ModelSelectionScreenState extends State<ModelSelectionScreen> {
  String _selectedModel = 'DeepDTI (MLP)';
  
  // Hyperparameters
  double _learningRate = 0.001;
  double _epochs = 50.0;
  double _batchSize = 32.0;

  final List<Map<String, dynamic>> _modelStats = [
    {
      'name': 'DeepDTI (MLP)',
      'type': 'Multi-Layer Perceptron',
      'auroc': 0.89,
      'auprc': 0.86,
      'speed': 'Fast',
      'size': '12 MB',
      'color': AppTheme.primaryColor,
      'desc': 'Traditional neural network structure projecting chemical properties onto sequence domains. Lightweight and quick.',
    },
    {
      'name': 'GraphDTA (Bio-Graphs)',
      'type': 'Graph Convolutional (GCN)',
      'auroc': 0.93,
      'auprc': 0.90,
      'speed': 'Medium',
      'size': '45 MB',
      'color': AppTheme.accentColor,
      'desc': 'Models chemical structures as graphs (atoms as nodes, bonds as edges). Captures spatial descriptors with high accuracy.',
    },
    {
      'name': 'TransformerCPI (Cross-Attention)',
      'type': 'Sequence Transformer',
      'auroc': 0.95,
      'auprc': 0.92,
      'speed': 'Slow (GPU recommended)',
      'size': '180 MB',
      'color': Colors.purpleAccent,
      'desc': 'Leverages multi-head attention layers to learn raw text embeddings of SMILES and FASTA letters directly. State of the art.',
    },
  ];

  void _startAnalysis() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ProcessingScreen(
          drug: widget.drug,
          protein: widget.protein,
          modelName: _selectedModel,
          epochs: _epochs.toInt(),
          batchSize: _batchSize.toInt(),
          learningRate: _learningRate,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeModelDetails = _modelStats.firstWhere((element) => element['name'] == _selectedModel);

    return Scaffold(
      appBar: AppBar(
        title: const Text('AI MODEL CONFIG'),
        titleTextStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 1.5),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. COMPOUND CORNER SUMMARY
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: AppTheme.secondaryBackground,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.black12),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.compare_arrows, color: AppTheme.primaryColor),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Ligand: ${widget.drug.name}',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.textDarkColor),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Receptor: ${widget.protein.name}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 11, color: AppTheme.textMediumColor),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 25),

              // 2. MODEL SELECTOR CARDS
              const Text(
                '1. Select Predictive Core',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppTheme.textDarkColor),
              ),
              const SizedBox(height: 12),

              Column(
                children: _modelStats.map((item) {
                  final bool isSelected = item['name'] == _selectedModel;
                  final Color activeColor = item['color'] as Color;

                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: AppTheme.secondaryBackground,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isSelected ? activeColor : Colors.black12,
                        width: isSelected ? 1.5 : 1,
                      ),
                    ),
                    child: ListTile(
                      onTap: () {
                        setState(() {
                          _selectedModel = item['name'] as String;
                        });
                      },
                      contentPadding: const EdgeInsets.all(16),
                      title: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            item['name'] as String,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: isSelected ? activeColor : AppTheme.textDarkColor,
                            ),
                          ),
                          Text(
                            'AUROC: ${item['auroc']}',
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.green.shade800),
                          ),
                        ],
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 6),
                          Text(
                            item['type'] as String,
                            style: const TextStyle(fontSize: 11, color: AppTheme.textMediumColor),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            item['desc'] as String,
                            style: const TextStyle(fontSize: 11, color: AppTheme.textLightColor, height: 1.4),
                          ),
                          if (isSelected) ...[
                            const Divider(color: Colors.black12, height: 20),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                _buildBadge('SIZE: ${item['size']}'),
                                _buildBadge('SPEED: ${item['speed']}'),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),

              // 3. SLIDER CONTROLS
              const Text(
                '2. Training Hyperparameters Configuration',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppTheme.textDarkColor),
              ),
              const SizedBox(height: 12),

              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.secondaryBackground,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.black12),
                ),
                child: Column(
                  children: [
                    // LR Slider
                    _buildSliderRow(
                      label: 'Learning Rate',
                      valueText: _learningRate.toString(),
                      value: _learningRate,
                      min: 0.0001,
                      max: 0.01,
                      onChanged: (v) => setState(() => _learningRate = double.parse(v.toStringAsFixed(4))),
                    ),
                    const SizedBox(height: 16),

                    // Epochs Slider
                    _buildSliderRow(
                      label: 'Maximum Epochs',
                      valueText: _epochs.toInt().toString(),
                      value: _epochs,
                      min: 10,
                      max: 200,
                      onChanged: (v) => setState(() => _epochs = v.roundToDouble()),
                    ),
                    const SizedBox(height: 16),

                    // Batch Size Slider
                    _buildSliderRow(
                      label: 'Batch Size',
                      valueText: _batchSize.toInt().toString(),
                      value: _batchSize,
                      min: 8,
                      max: 128,
                      onChanged: (v) => setState(() => _batchSize = v.roundToDouble()),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 40),

              // RUN PREDICTION BUTTON
              ElevatedButton(
                onPressed: _startAnalysis,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  backgroundColor: AppTheme.primaryColor,
                  shadowColor: AppTheme.primaryColor.withOpacity(0.3),
                  elevation: 5,
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.bolt, color: Colors.white),
                    SizedBox(width: 8),
                    Text(
                      'ANALYZE INTERACTION CODES',
                      style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold, letterSpacing: 0.5),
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

  Widget _buildBadge(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppTheme.softMintColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.black12, width: 1),
      ),
      child: Text(
        text,
        style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.bold, color: AppTheme.textMediumColor),
      ),
    );
  }

  Widget _buildSliderRow({
    required String label,
    required String valueText,
    required double value,
    required double min,
    required double max,
    required ValueChanged<double> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.textDarkColor)),
            Text(valueText, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.primaryColor)),
          ],
        ),
        SliderTheme(
          data: SliderThemeData(
            activeTrackColor: AppTheme.primaryColor,
            inactiveTrackColor: Colors.black12,
            thumbColor: AppTheme.primaryColor,
            overlayColor: AppTheme.primaryColor.withOpacity(0.1),
            trackHeight: 3.0,
            valueIndicatorColor: AppTheme.primaryColor,
          ),
          child: Slider(
            value: value,
            min: min,
            max: max,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}
