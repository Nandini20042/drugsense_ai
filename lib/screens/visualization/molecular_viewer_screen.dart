import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../models/prediction_model.dart';

class MolecularViewerScreen extends StatefulWidget {
  final PredictionModel? prediction;

  const MolecularViewerScreen({super.key, this.prediction});

  @override
  State<MolecularViewerScreen> createState() => _MolecularViewerScreenState();
}

class _MolecularViewerScreenState extends State<MolecularViewerScreen> with SingleTickerProviderStateMixin {
  late PredictionModel _prediction;
  double _rotationX = -0.4;
  double _rotationY = 0.5;
  double _zoom = 1.0;
  bool _showBonds = true;
  bool _showSurface = true;
  bool _showLabels = false;
  bool _isAutoSpinning = true;
  bool _isScanning = false;
  
  // Custom color palettes: 0 = Cyan/Blue, 1 = Neon Green, 2 = Hot Pink, 3 = Amber
  int _colorPalette = 0;

  // Selected residue index to highlight
  int? _highlightedResidueIndex;
  
  // Scanning overlay animation controller
  late AnimationController _scanController;
  Timer? _autoSpinTimer;

  @override
  void initState() {
    super.initState();
    
    _scanController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );

    // Setup auto-spin loop
    _autoSpinTimer = Timer.periodic(const Duration(milliseconds: 16), (timer) {
      if (_isAutoSpinning && !mounted) {
        timer.cancel();
        return;
      }
      if (_isAutoSpinning) {
        setState(() {
          _rotationY += 0.005;
        });
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    
    // Resolve prediction model from constructor or named route arguments
    if (widget.prediction != null) {
      _prediction = widget.prediction!;
    } else {
      final args = ModalRoute.of(context)?.settings.arguments;
      if (args is PredictionModel) {
        _prediction = args;
      } else {
        // Fallback or error state handling
        throw Exception('PredictionModel argument required for MolecularViewerScreen');
      }
    }
  }

  @override
  void dispose() {
    _scanController.dispose();
    _autoSpinTimer?.cancel();
    super.dispose();
  }

  void _triggerScan() {
    if (_isScanning) return;
    setState(() {
      _isScanning = true;
    });
    _scanController.forward(from: 0.0).then((_) {
      setState(() {
        _isScanning = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Spatial docking pocket scanning analysis complete.'),
          backgroundColor: AppTheme.primaryColor,
          duration: Duration(seconds: 1),
        ),
      );
    });
  }

  Color _getPaletteColor(int index) {
    switch (index) {
      case 1:
        return Colors.green.shade800; // Biotech Emerald
      case 2:
        return const Color(0xFFC2185B); // Hot Magenta
      case 3:
        return Colors.orange.shade800; // Nuclear Amber
      case 0:
      default:
        return AppTheme.primaryColor; // Cyan
    }
  }

  @override
  Widget build(BuildContext context) {
    final coreColor = _getPaletteColor(_colorPalette);

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: Stack(
        children: [
          // 1. DRAGGABLE 3D RENDERING CANVAS
          GestureDetector(
            onScaleStart: (_) {
              setState(() {
                _isAutoSpinning = false;
              });
            },
            onScaleUpdate: (details) {
              setState(() {
                if (details.scale != 1.0) {
                  _zoom = (_zoom * details.scale).clamp(0.4, 2.5);
                } else {
                  _rotationY += details.focalPointDelta.dx * 0.007;
                  _rotationX += details.focalPointDelta.dy * 0.007;
                }
              });
            },
            child: Container(
              color: Colors.transparent,
              width: double.infinity,
              height: double.infinity,
              child: CustomPaint(
                painter: AdvancedMolecularPainter(
                  rotationX: _rotationX,
                  rotationY: _rotationY,
                  zoom: _zoom,
                  showBonds: _showBonds,
                  showSurface: _showSurface,
                  showLabels: _showLabels,
                  highlightedResidue: _highlightedResidueIndex,
                  paletteIndex: _colorPalette,
                  bindingSites: _prediction.bindingSites,
                  fasta: _prediction.protein.fastaSequence,
                  smiles: _prediction.drug.smiles,
                ),
              ),
            ),
          ),

          // 2. TECH HUD SCANNING OVERLAY (Laser scan effect)
          if (_isScanning)
            AnimatedBuilder(
              animation: _scanController,
              builder: (context, child) {
                final height = MediaQuery.of(context).size.height;
                final scanPos = _scanController.value * height;
                return Stack(
                  children: [
                    // Horizontal scanning line
                    Positioned(
                      top: scanPos,
                      left: 0,
                      right: 0,
                      child: Container(
                        height: 3,
                        decoration: BoxDecoration(
                          color: coreColor,
                          boxShadow: [
                            BoxShadow(
                              color: coreColor,
                              blurRadius: 15,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                      ),
                    ),
                    // Light transparency sweep
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      height: scanPos,
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              coreColor.withOpacity(0.0),
                              coreColor.withOpacity(0.08),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),

          // 3. TOP GLOWING STATUS BAR (Floating back and stats)
          Positioned(
            top: MediaQuery.of(context).padding.top + 10,
            left: 20,
            right: 20,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Glassmorphic floating back button
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.secondaryBackground,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.black12),
                    ),
                    child: const Icon(Icons.arrow_back_ios_new, color: AppTheme.textDarkColor, size: 18),
                  ),
                ),
                // Center Title
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppTheme.secondaryBackground,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: coreColor.withOpacity(0.3)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: _isAutoSpinning ? Colors.green : Colors.amber.shade800,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: _isAutoSpinning ? Colors.green : Colors.amber.shade800,
                              blurRadius: 6,
                            )
                          ]
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '3D DOCKING TELEMETRY',
                        style: TextStyle(
                          color: AppTheme.textDarkColor,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.5,
                          shadows: [
                            Shadow(color: coreColor.withOpacity(0.3), blurRadius: 4),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                // Info dialog button
                GestureDetector(
                  onTap: () => _showPocketTelemetryDialog(context),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.secondaryBackground,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.black12),
                    ),
                    child: Icon(Icons.info_outline, color: coreColor, size: 18),
                  ),
                ),
              ],
            ),
          ),

          // 4. VERTICAL TOOLBAR PANEL (Right Side)
          Positioned(
            right: 20,
            top: MediaQuery.of(context).size.height * 0.20,
            child: Column(
              children: [
                // Scan Trigger Button
                _buildSidebarButton(
                  icon: Icons.biotech,
                  label: 'Scan',
                  isActive: _isScanning,
                  onTap: _triggerScan,
                  coreColor: coreColor,
                ),
                const SizedBox(height: 12),
                // Auto Spin Button
                _buildSidebarButton(
                  icon: Icons.sync,
                  label: 'Spin',
                  isActive: _isAutoSpinning,
                  onTap: () => setState(() => _isAutoSpinning = !_isAutoSpinning),
                  coreColor: coreColor,
                ),
                const SizedBox(height: 12),
                // Toggle H-Bonds
                _buildSidebarButton(
                  icon: Icons.alt_route,
                  label: 'Bonds',
                  isActive: _showBonds,
                  onTap: () => setState(() => _showBonds = !_showBonds),
                  coreColor: coreColor,
                ),
                const SizedBox(height: 12),
                // Toggle cloud surface
                _buildSidebarButton(
                  icon: Icons.blur_on,
                  label: 'Cloud',
                  isActive: _showSurface,
                  onTap: () => setState(() => _showSurface = !_showSurface),
                  coreColor: coreColor,
                ),
                const SizedBox(height: 12),
                // Toggle labels
                _buildSidebarButton(
                  icon: Icons.label_outline,
                  label: 'Labels',
                  isActive: _showLabels,
                  onTap: () => setState(() => _showLabels = !_showLabels),
                  coreColor: coreColor,
                ),
                const SizedBox(height: 12),
                // Reset Cam
                _buildSidebarButton(
                  icon: Icons.center_focus_strong,
                  label: 'Reset',
                  isActive: false,
                  onTap: () {
                    setState(() {
                      _rotationX = -0.4;
                      _rotationY = 0.5;
                      _zoom = 1.0;
                      _highlightedResidueIndex = null;
                    });
                  },
                  coreColor: coreColor,
                ),
              ],
            ),
          ),

          // 5. COLOR PALETTE SWAPPER (Left Floating controls)
          Positioned(
            left: 20,
            top: MediaQuery.of(context).size.height * 0.25,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
              decoration: BoxDecoration(
                color: AppTheme.secondaryBackground,
                borderRadius: BorderRadius.circular(25),
                border: Border.all(color: Colors.black12),
              ),
              child: Column(
                children: [
                  const Icon(Icons.palette, color: AppTheme.textMediumColor, size: 14),
                  const SizedBox(height: 12),
                  _buildColorDot(0, AppTheme.primaryColor),
                  const SizedBox(height: 10),
                  _buildColorDot(1, Colors.green.shade800),
                  const SizedBox(height: 10),
                  _buildColorDot(2, const Color(0xFFC2185B)),
                  const SizedBox(height: 10),
                  _buildColorDot(3, Colors.orange.shade800),
                ],
              ),
            ),
          ),

          // 6. BOTTOM TELEMETRY BOARD AND RESIDUES LIST
          Positioned(
            bottom: 20,
            left: 20,
            right: 20,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Top telemetrics readout row
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppTheme.secondaryBackground,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.black12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Azimuth: ${(_rotationY * 180 / pi % 360).toStringAsFixed(0)}° | Elevation: ${(_rotationX * 180 / pi % 360).toStringAsFixed(0)}°',
                        style: const TextStyle(fontFamily: 'monospace', fontSize: 10, color: AppTheme.textMediumColor),
                      ),
                      Text(
                        'Scale: ${(_zoom * 100).toStringAsFixed(0)}%',
                        style: TextStyle(fontFamily: 'monospace', fontSize: 10, color: coreColor, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                // Main Info HUD Panel
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.secondaryBackground,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.black12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Bio-Complex Details
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _prediction.drug.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppTheme.textDarkColor),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Gene: ${_prediction.protein.geneName} | UniProt: ${_prediction.protein.uniprotId}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(color: AppTheme.textMediumColor, fontSize: 11),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          // Binding Affinity Chip
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              color: _prediction.isActive ? Colors.green.withOpacity(0.15) : Colors.red.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: _prediction.isActive ? Colors.green : Colors.red,
                                width: 1,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  'Kd: ${_prediction.affinityKd.toStringAsFixed(2)} nM',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                    color: _prediction.isActive ? Colors.green.shade800 : Colors.red.shade800,
                                  ),
                                ),
                                Text(
                                  'Conf: ${(_prediction.bindingConfidence * 100).toStringAsFixed(1)}%',
                                  style: const TextStyle(
                                    fontSize: 8,
                                    color: AppTheme.textMediumColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      
                      // Divider
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 10.0),
                        child: Divider(color: Colors.black12, height: 1),
                      ),

                      // Docking Residues Quick Selector List
                      const Text(
                        'Active Pocket Residues (Tap to target)',
                        style: TextStyle(fontSize: 11, color: AppTheme.textMediumColor, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 6),
                      SizedBox(
                        height: 38,
                        child: _prediction.bindingSites.isEmpty
                            ? const Center(child: Text('No residues mapped.', style: TextStyle(color: AppTheme.textLightColor, fontSize: 11)))
                            : ListView.builder(
                                scrollDirection: Axis.horizontal,
                                itemCount: _prediction.bindingSites.length,
                                itemBuilder: (context, index) {
                                  final site = _prediction.bindingSites[index];
                                  final isHighlighted = _highlightedResidueIndex == site;
                                  
                                  return Container(
                                    margin: const EdgeInsets.only(right: 8),
                                    child: ChoiceChip(
                                      selectedColor: coreColor.withOpacity(0.2),
                                      backgroundColor: AppTheme.softMintColor,
                                      label: Text(
                                        'Res $site: ${_prediction.protein.fastaSequence[site]}',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                          color: isHighlighted ? coreColor : AppTheme.textMediumColor,
                                        ),
                                      ),
                                      selected: isHighlighted,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                        side: BorderSide(
                                          color: isHighlighted ? coreColor : Colors.black12,
                                          width: 1,
                                        ),
                                      ),
                                      onSelected: (selected) {
                                        setState(() {
                                          if (selected) {
                                            _highlightedResidueIndex = site;
                                            _isAutoSpinning = false;
                                            // Focus rotation camera angles towards specific site projection sector
                                            final siteVal = site % 5;
                                            _rotationX = -0.3 + (siteVal * 0.1);
                                            _rotationY = 0.4 + (siteVal * 0.2);
                                            _zoom = 1.3;
                                          } else {
                                            _highlightedResidueIndex = null;
                                          }
                                        });
                                      },
                                    ),
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSidebarButton({
    required IconData icon,
    required String label,
    required bool isActive,
    required VoidCallback onTap,
    required Color coreColor,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: isActive ? coreColor.withOpacity(0.15) : AppTheme.secondaryBackground,
              shape: BoxShape.circle,
              border: Border.all(
                color: isActive ? coreColor : Colors.black12,
                width: 1.5,
              ),
              boxShadow: isActive
                  ? [BoxShadow(color: coreColor.withOpacity(0.3), blurRadius: 8, spreadRadius: 1)]
                  : [],
            ),
            child: Icon(icon, color: isActive ? coreColor : AppTheme.textMediumColor, size: 20),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: TextStyle(
              fontSize: 9,
              color: isActive ? coreColor : AppTheme.textMediumColor,
              fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildColorDot(int index, Color color) {
    final bool isSelected = _colorPalette == index;
    return GestureDetector(
      onTap: () {
        setState(() {
          _colorPalette = index;
        });
      },
      child: Container(
        width: 18,
        height: 18,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(
            color: isSelected ? AppTheme.textDarkColor : Colors.transparent,
            width: 1.5,
          ),
          boxShadow: isSelected
              ? [BoxShadow(color: color.withOpacity(0.5), blurRadius: 4)]
              : [],
        ),
      ),
    );
  }

  void _showPocketTelemetryDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: AppTheme.secondaryBackground,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: [
              Icon(Icons.query_stats, color: _getPaletteColor(_colorPalette)),
              const SizedBox(width: 10),
              const Text('Biotech Complex Metrics', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.textDarkColor)),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildMetricDetail('Chemical Formula', _prediction.drug.formula),
              _buildMetricDetail('Molecular Weight', '${_prediction.drug.molecularWeight.toStringAsFixed(2)} g/mol'),
              _buildMetricDetail('Calculated cLogP', _prediction.drug.clogP.toStringAsFixed(2)),
              _buildMetricDetail('H-Bond Donors', _prediction.drug.hBondDonors.toString()),
              _buildMetricDetail('H-Bond Acceptors', _prediction.drug.hBondAcceptors.toString()),
              const Divider(color: Colors.black12, height: 20),
              _buildMetricDetail('Inhibition Const. (Ki)', '${_prediction.affinityKi.toStringAsFixed(2)} nM'),
              _buildMetricDetail('Response Limit (IC50)', '${_prediction.affinityIC50.toStringAsFixed(2)} nM'),
              _buildMetricDetail('Calculations Core', _prediction.modelName),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                'DISMISS',
                style: TextStyle(color: _getPaletteColor(_colorPalette), fontWeight: FontWeight.bold),
              ),
            )
          ],
        );
      },
    );
  }

  Widget _buildMetricDetail(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 11, color: AppTheme.textMediumColor)),
          Text(value, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppTheme.textDarkColor)),
        ],
      ),
    );
  }
}

// Custom 3D Projection Painter representing advanced molecular structure docking
class AdvancedMolecularPainter extends CustomPainter {
  final double rotationX;
  final double rotationY;
  final double zoom;
  final bool showBonds;
  final bool showSurface;
  final bool showLabels;
  final int? highlightedResidue;
  final int paletteIndex;
  
  final List<int> bindingSites;
  final String fasta;
  final String smiles;

  AdvancedMolecularPainter({
    required this.rotationX,
    required this.rotationY,
    required this.zoom,
    required this.showBonds,
    required this.showSurface,
    required this.showLabels,
    required this.highlightedResidue,
    required this.paletteIndex,
    required this.bindingSites,
    required this.fasta,
    required this.smiles,
  });

  Color _getPaletteColor(int index) {
    switch (index) {
      case 1:
        return Colors.green.shade800; // Emerald
      case 2:
        return const Color(0xFFC2185B); // Magenta
      case 3:
        return Colors.orange.shade800; // Amber
      case 0:
      default:
        return AppTheme.primaryColor; // Cyan
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2 - 30);
    final coreColor = _getPaletteColor(paletteIndex);

    // Draw tech background grid lines
    final paintGrid = Paint()
      ..color = coreColor.withOpacity(0.05)
      ..strokeWidth = 0.8;
    for (int i = 0; i < size.width; i += 40) {
      canvas.drawLine(Offset(i.toDouble(), 0), Offset(i.toDouble(), size.height), paintGrid);
    }
    for (int i = 0; i < size.height; i += 40) {
      canvas.drawLine(Offset(0, i.toDouble()), Offset(size.width, i.toDouble()), paintGrid);
    }

    // 3D Matrix Projection Transform
    Offset project3D(double x, double y, double z) {
      // Rotation Y (horizontal sweep)
      double x1 = x * cos(rotationY) - z * sin(rotationY);
      double z1 = x * sin(rotationY) + z * cos(rotationY);
      
      // Rotation X (vertical tilt)
      double y2 = y * cos(rotationX) - z1 * sin(rotationX);
      double z2 = y * sin(rotationX) + z1 * cos(rotationX);
      
      // Depth perspective ratio
      double perspective = 500 / (500 + z2);
      return Offset(
        center.dx + x1 * zoom * perspective * 2.8,
        center.dy + y2 * zoom * perspective * 2.8,
      );
    }

    // 1. COMPUTE PROTEIN RECEPTOR CLOUD
    final random = Random(fasta.hashCode);
    final List<Map<String, dynamic>> proteinAtoms = [];
    
    // Allocate 80 residues to represent the target protein pocket sphere
    for (int i = 0; i < 80; i++) {
      double radius = 80.0 + random.nextDouble() * 35.0;
      double theta = random.nextDouble() * pi * 2;
      double phi = random.nextDouble() * pi;
      
      double x = radius * sin(phi) * cos(theta);
      double y = radius * sin(phi) * sin(theta);
      double z = radius * cos(phi);
      
      // Detect if this is one of our primary binding sites
      bool isBindingResidue = false;
      int mappingResidueId = -1;
      if (bindingSites.isNotEmpty) {
        int index = i % bindingSites.length;
        if (i % 6 == 0) {
          isBindingResidue = true;
          mappingResidueId = bindingSites[index];
        }
      }

      proteinAtoms.add({
        'x': x,
        'y': y,
        'z': z,
        'isResidue': isBindingResidue,
        'residueId': mappingResidueId,
        'aminoLetter': fasta.isNotEmpty ? fasta[i % fasta.length] : 'A',
      });
    }

    // Sort by depth (Z order)
    proteinAtoms.sort((a, b) {
      double za = a['x'] * sin(rotationY) + a['z'] * cos(rotationY);
      double zb = b['x'] * sin(rotationY) + b['z'] * cos(rotationY);
      return zb.compareTo(za);
    });

    // Draw receptor clouds
    if (showSurface) {
      for (var atom in proteinAtoms) {
        final screenPos = project3D(atom['x'], atom['y'], atom['z']);
        final isResidue = atom['isResidue'] as bool;
        final resId = atom['residueId'] as int;
        
        bool isHighlighted = highlightedResidue != null && highlightedResidue == resId;
        
        Color atomColor = Colors.black.withOpacity(0.07);
        double radValue = 5.0;

        if (isResidue) {
          atomColor = isHighlighted 
              ? Colors.amber.shade800.withOpacity(0.8) 
              : coreColor.withOpacity(0.35);
          radValue = isHighlighted ? 13.0 : 8.0;
        }

        final paintAtom = Paint()
          ..color = atomColor
          ..style = PaintingStyle.fill;

        canvas.drawCircle(screenPos, radValue * zoom, paintAtom);

        if (isResidue && (showLabels || isHighlighted)) {
          final textPainter = TextPainter(
            text: TextSpan(
              text: '${atom['aminoLetter']}$resId',
              style: TextStyle(
                color: isHighlighted ? Colors.amber.shade900 : AppTheme.textDarkColor,
                fontSize: isHighlighted ? 9.5 : 7.5,
                fontWeight: FontWeight.bold,
              ),
            ),
            textDirection: TextDirection.ltr,
          );
          textPainter.layout();
          canvas.drawCircle(screenPos, (radValue + 2) * zoom, Paint()..color = Colors.black12..style = PaintingStyle.stroke..strokeWidth = 1);
          textPainter.paint(
            canvas,
            screenPos + Offset(6, -8),
          );
        }
      }
    }

    // 2. COMPUTE DRUG LIGAND ATOMS
    final List<Map<String, dynamic>> drugAtoms = [];
    final smilesClean = smiles.replaceAll(RegExp(r'[^a-zA-Z]'), '');
    final ligandLength = min(smilesClean.length, 24);

    for (int i = 0; i < ligandLength; i++) {
      double t = i / ligandLength;
      double angle = t * pi * 5;
      double radius = 30.0 * sin(t * pi);
      
      double x = radius * cos(angle);
      double y = -40.0 + t * 80.0;
      double z = radius * sin(angle);
      
      Color atomColor = Colors.grey;
      double radiusAtom = 7.0;
      String char = smilesClean[i].toUpperCase();

      if (char == 'C') {
        atomColor = const Color(0xFF444444); // Carbon
      } else if (char == 'O') {
        atomColor = Colors.redAccent; // Oxygen
        radiusAtom = 8.0;
      } else if (char == 'N') {
        atomColor = const Color(0xFF3B82F6); // Nitrogen
        radiusAtom = 8.0;
      } else if (char == 'F') {
        atomColor = Colors.green.shade800;
        radiusAtom = 9.0;
      } else if (char == 'S') {
        atomColor = Colors.orange.shade800;
        radiusAtom = 10.0;
      }

      drugAtoms.add({
        'x': x,
        'y': y,
        'z': z,
        'color': atomColor,
        'radius': radiusAtom,
        'symbol': char,
      });
    }

    // Draw ligand chemical bond structures
    final paintBond = Paint()
      ..color = Colors.black26
      ..strokeWidth = 2.5;

    for (int i = 0; i < drugAtoms.length - 1; i++) {
      final p1 = project3D(drugAtoms[i]['x'], drugAtoms[i]['y'], drugAtoms[i]['z']);
      final p2 = project3D(drugAtoms[i + 1]['x'], drugAtoms[i + 1]['y'], drugAtoms[i + 1]['z']);
      canvas.drawLine(p1, p2, paintBond);
    }

    // Draw drug atoms & glowing layers
    for (int i = 0; i < drugAtoms.length; i++) {
      final atom = drugAtoms[i];
      final screenPos = project3D(atom['x'], atom['y'], atom['z']);
      
      final paintGlow = Paint()
        ..color = atom['color'].withOpacity(0.3)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
      canvas.drawCircle(screenPos, (atom['radius'] + 3) * zoom, paintGlow);

      final paintAtom = Paint()
        ..color = atom['color']
        ..style = PaintingStyle.fill;
      canvas.drawCircle(screenPos, atom['radius'] * zoom, paintAtom);

      if (zoom > 0.7) {
        final textPainter = TextPainter(
          text: TextSpan(
            text: atom['symbol'],
            style: const TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold),
          ),
          textDirection: TextDirection.ltr,
        );
        textPainter.layout();
        textPainter.paint(
          canvas,
          screenPos - Offset(textPainter.width / 2, textPainter.height / 2),
        );
      }
    }

    // 3. COMPUTE DOCKING INTERACTION HYDROGEN BONDS
    if (showBonds && showSurface && bindingSites.isNotEmpty) {
      final paintHBond = Paint()
        ..color = coreColor
        ..strokeWidth = 1.8;

      final pResidues = proteinAtoms.where((element) => element['isResidue'] == true).toList();

      for (int i = 0; i < min(pResidues.length, 4); i++) {
        final drugIndex = min(i * 5, drugAtoms.length - 1);
        final pDrug = project3D(drugAtoms[drugIndex]['x'], drugAtoms[drugIndex]['y'], drugAtoms[drugIndex]['z']);
        
        final pProt = project3D(pResidues[i]['x'], pResidues[i]['y'], pResidues[i]['z']);
        
        bool isFocusedResidue = highlightedResidue != null && highlightedResidue == pResidues[i]['residueId'];

        // Dotted connection line calculation
        double dx = pProt.dx - pDrug.dx;
        double dy = pProt.dy - pDrug.dy;
        double distance = sqrt(dx * dx + dy * dy);
        int dashCount = (distance / 6).floor();
        
        final targetBondColor = isFocusedResidue ? Colors.amber.shade800 : coreColor;
        paintHBond.color = targetBondColor;

        for (int j = 0; j < dashCount; j += 2) {
          final start = Offset(pDrug.dx + (dx * j / dashCount), pDrug.dy + (dy * j / dashCount));
          final end = Offset(pDrug.dx + (dx * (j + 1) / dashCount), pDrug.dy + (dy * (j + 1) / dashCount));
          canvas.drawLine(start, end, paintHBond);
        }

        // Glowing interaction halo
        canvas.drawCircle(
          pProt, 
          (isFocusedResidue ? 20.0 : 14.0) * zoom, 
          Paint()
            ..color = targetBondColor.withOpacity(0.18)
            ..style = PaintingStyle.stroke
            ..strokeWidth = isFocusedResidue ? 1.8 : 1.0,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
