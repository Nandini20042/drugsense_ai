import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../models/drug_model.dart';
import '../../models/protein_model.dart';
import '../../providers/prediction_provider.dart';
import 'prediction_results_screen.dart';

class ProcessingScreen extends StatefulWidget {
  final DrugModel drug;
  final ProteinModel protein;
  final String modelName;
  final int epochs;
  final int batchSize;
  final double learningRate;

  const ProcessingScreen({
    super.key,
    required this.drug,
    required this.protein,
    required this.modelName,
    required this.epochs,
    required this.batchSize,
    required this.learningRate,
  });

  @override
  State<ProcessingScreen> createState() => _ProcessingScreenState();
}

class _ProcessingScreenState extends State<ProcessingScreen> with SingleTickerProviderStateMixin {
  late AnimationController _rotationController;
  final List<String> _consoleLogs = [];
  double _percent = 0.0;
  Timer? _logTimer;

  @override
  void initState() {
    super.initState();
    _rotationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();

    _runInteractionPrediction();
  }

  void _runInteractionPrediction() async {
    final predProvider = Provider.of<PredictionProvider>(context, listen: false);

    _consoleLogs.add('[SYSTEM] Initializing Predictive GPU Kernels...');
    _consoleLogs.add('[SYSTEM] Learning Rate configured to: ${widget.learningRate}');
    _consoleLogs.add('[SYSTEM] Batch Size set to: ${widget.batchSize} | Epochs limit: ${widget.epochs}');
    _consoleLogs.add('[SMILES] Loading ligand: ${widget.drug.smiles}');
    _consoleLogs.add('[FASTA] Folding target amino sequence: ${widget.protein.uniprotId}');

    // Feed incremental fake logs to console matching prediction provider steps
    int ticks = 0;
    _logTimer = Timer.periodic(const Duration(milliseconds: 300), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      
      ticks++;
      setState(() {
        _percent = (ticks * 10).clamp(0, 95) / 100;
      });

      if (ticks == 2) {
        _consoleLogs.add('[GRAPH] Parsing SMILES into atomic nodes & bond edge lists...');
      } else if (ticks == 4) {
        _consoleLogs.add('[EMBED] Extracting FASTA sequence token matrices...');
      } else if (ticks == 6) {
        _consoleLogs.add('[ATTN] Computing multi-head cross-attention DTI matrix...');
      } else if (ticks == 8) {
        _consoleLogs.add('[DOCK] Running 10,000 spatial coordinate simulations...');
      } else if (ticks == 9) {
        _consoleLogs.add('[CALC] Calculating Kd binding dissociation affinity...');
      }
    });

    // Actually execute prediction in background
    final result = await predProvider.runDtiPrediction(
      drug: widget.drug,
      protein: widget.protein,
      modelName: widget.modelName,
    );

    _logTimer?.cancel();

    if (!mounted) return;

    if (result != null) {
      setState(() {
        _percent = 1.0;
        _consoleLogs.add('[DOCK SUCCESS] Dissociation affinity Kd solved: ${result.affinityKd.toStringAsFixed(3)} nM.');
        _consoleLogs.add('[SYSTEM] Redirecting to results dashboard...');
      });

      // Quick delay to let user see 100% completed state before redirecting
      await Future.delayed(const Duration(milliseconds: 500));

      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => PredictionResultsScreen(prediction: result),
          ),
        );
      }
    } else {
      setState(() {
        _consoleLogs.add('[ERROR] DTI solver crashed: ${predProvider.errorMessage ?? "Unknown network disruption"}');
      });

      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: AppTheme.secondaryBackground,
          title: const Text('Simulation Failed', style: TextStyle(color: AppTheme.textDarkColor)),
          content: Text(
            predProvider.errorMessage ?? 'Interaction analysis crashed due to a model error.',
            style: const TextStyle(color: AppTheme.textMediumColor),
          ),
          actions: [
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context); // Pop dialog
                Navigator.pop(context); // Pop back to model config
              },
              child: const Text('GO BACK'),
            )
          ],
        ),
      );
    }
  }

  @override
  void dispose() {
    _rotationController.dispose();
    _logTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: WillPopScope(
        onWillPop: () async => false, // Prevent navigation interrupts
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 40.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 20),
              // Header
              const Text(
                'SOLVING INTERACTIONS',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppTheme.primaryColor,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2.0,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'AI Model: ${widget.modelName}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppTheme.textMediumColor,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 40),

              // 1. ROTATING 3D MOLECULAR CANVAS
              Expanded(
                flex: 4,
                child: AnimatedBuilder(
                  animation: _rotationController,
                  builder: (context, child) {
                    return CustomPaint(
                      painter: MolecularPulsePainter(
                        angle: _rotationController.value * 2 * pi,
                        progress: _percent,
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 30),

              // Progress metrics
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Docking Pocket Solver',
                    style: TextStyle(color: AppTheme.textMediumColor, fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    '${(_percent * 100).toInt()}%',
                    style: const TextStyle(color: AppTheme.primaryColor, fontSize: 13, fontWeight: FontWeight.bold, fontFamily: 'monospace'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: _percent,
                  minHeight: 6,
                  backgroundColor: Colors.black12,
                  valueColor: const AlwaysStoppedAnimation(AppTheme.primaryColor),
                ),
              ),
              const SizedBox(height: 25),

              // 2. CONSOLE LOG PANEL
              const Text(
                'Kernel Diagnostics Logs',
                style: TextStyle(color: AppTheme.textMediumColor, fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 0.5),
              ),
              const SizedBox(height: 8),
              Expanded(
                flex: 3,
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.softMintColor,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.black12),
                  ),
                  child: ListView.builder(
                    itemCount: _consoleLogs.length,
                    itemBuilder: (context, index) {
                      final log = _consoleLogs[index];
                      Color color = AppTheme.textDarkColor;
                      if (log.startsWith('[ERROR]')) {
                        color = Colors.redAccent;
                      } else if (log.startsWith('[SYSTEM]')) {
                        color = AppTheme.textLightColor;
                      } else if (log.startsWith('[DOCK SUCCESS]')) {
                        color = Colors.green.shade800;
                      }
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 6.0),
                        child: Text(
                          log,
                          style: TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 10,
                            color: color,
                            height: 1.4,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}

// Draws a spinning atomic structure showing interaction status
class MolecularPulsePainter extends CustomPainter {
  final double angle;
  final double progress;

  MolecularPulsePainter({required this.angle, required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final paintRing = Paint()
      ..color = AppTheme.primaryColor.withOpacity(0.12)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    final paintLine = Paint()
      ..color = AppTheme.accentColor.withOpacity(0.35)
      ..strokeWidth = 2.0;

    final paintAtom = Paint()
      ..color = AppTheme.primaryColor
      ..style = PaintingStyle.fill;

    // Draw reference orbit lines
    canvas.drawCircle(center, 70, paintRing);
    canvas.drawCircle(center, 40, paintRing);

    // Coordinate projection based on angle
    final List<Offset> outerNodes = [];
    final List<Offset> innerNodes = [];

    // Outer orbital atoms
    for (int i = 0; i < 4; i++) {
      double localAngle = angle + (i * pi / 2);
      outerNodes.add(center + Offset(70 * cos(localAngle), 70 * sin(localAngle)));
    }

    // Inner orbital atoms
    for (int i = 0; i < 3; i++) {
      double localAngle = -angle + (i * 2 * pi / 3);
      innerNodes.add(center + Offset(40 * cos(localAngle), 40 * sin(localAngle)));
    }

    // Connect chemical bonds (outer to inner)
    for (int i = 0; i < outerNodes.length; i++) {
      int innerIndex = i % innerNodes.length;
      canvas.drawLine(outerNodes[i], innerNodes[innerIndex], paintLine);
    }

    // Draw outer atoms
    for (var node in outerNodes) {
      canvas.drawCircle(node, 6, paintAtom..color = AppTheme.primaryColor);
      canvas.drawCircle(
        node,
        10,
        Paint()
          ..color = AppTheme.primaryColor.withOpacity(0.2)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
    }

    // Draw inner atoms
    for (var node in innerNodes) {
      canvas.drawCircle(node, 5, paintAtom..color = AppTheme.accentColor);
    }

    // Central target nucleus
    canvas.drawCircle(center, 14, paintAtom..color = progress > 0.8 ? Colors.green : AppTheme.primaryColor);
    canvas.drawCircle(
      center,
      20,
      Paint()
        ..color = (progress > 0.8 ? Colors.green : AppTheme.primaryColor).withOpacity(0.15)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
