import 'dart:math';
import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../models/prediction_model.dart';

class InteractionVisualizer extends StatefulWidget {
  final PredictionModel prediction;

  const InteractionVisualizer({super.key, required this.prediction});

  @override
  State<InteractionVisualizer> createState() => _InteractionVisualizerState();
}

class _InteractionVisualizerState extends State<InteractionVisualizer> {
  double _rotationX = 0.0;
  double _rotationY = 0.0;
  double _zoom = 1.0;
  bool _showBonds = true;
  bool _showSurface = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('INTERACTION DOCKING'),
        titleTextStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 1.5),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Stack(
        children: [
          // 1. DRAG CANVAS FOR 3D RENDER
          GestureDetector(
            onScaleUpdate: (details) {
              setState(() {
                if (details.scale != 1.0) {
                  _zoom = (_zoom * details.scale).clamp(0.5, 2.0);
                } else {
                  _rotationY += details.focalPointDelta.dx * 0.01;
                  _rotationX += details.focalPointDelta.dy * 0.01;
                }
              });
            },
            child: Container(
              color: AppTheme.backgroundColor,
              width: double.infinity,
              height: double.infinity,
              child: CustomPaint(
                painter: Docking3DPainter(
                  rotationX: _rotationX,
                  rotationY: _rotationY,
                  zoom: _zoom,
                  showBonds: _showBonds,
                  showSurface: _showSurface,
                  bindingSites: widget.prediction.bindingSites,
                  fasta: widget.prediction.protein.fastaSequence,
                  smiles: widget.prediction.drug.smiles,
                ),
              ),
            ),
          ),

          // 2. INTERACTIVE INFO PANEL (BOTTOM)
          Positioned(
            bottom: 20,
            left: 20,
            right: 20,
            child: Column(
              children: [
                // Real-time telemetry
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Azimuth: ${(_rotationY * 180 / pi % 360).toStringAsFixed(0)}°  |  Elevation: ${(_rotationX * 180 / pi % 360).toStringAsFixed(0)}°',
                        style: const TextStyle(fontFamily: 'monospace', fontSize: 10, color: Colors.white70),
                      ),
                      Text(
                        'Scale: ${(_zoom * 100).toStringAsFixed(0)}%',
                        style: const TextStyle(fontFamily: 'monospace', fontSize: 10, color: AppTheme.primaryColor),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                // Controls & metrics
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.secondaryBackground.withOpacity(0.9),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white10),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.prediction.drug.name,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Target: ${widget.prediction.protein.geneName}',
                                style: const TextStyle(color: Colors.white60, fontSize: 12),
                              ),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: widget.prediction.isActive ? Colors.green.withOpacity(0.2) : Colors.red.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              'Kd: ${widget.prediction.affinityKd.toStringAsFixed(2)} nM',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: widget.prediction.isActive ? Colors.greenAccent : Colors.redAccent,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const Divider(color: Colors.white10, height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _buildToggleButton(
                            icon: _showBonds ? Icons.link : Icons.link_off,
                            label: 'H-Bonds',
                            isActive: _showBonds,
                            onTap: () => setState(() => _showBonds = !_showBonds),
                          ),
                          _buildToggleButton(
                            icon: _showSurface ? Icons.blur_circular : Icons.radio_button_unchecked,
                            label: 'Receptor Cloud',
                            isActive: _showSurface,
                            onTap: () => setState(() => _showSurface = !_showSurface),
                          ),
                          _buildToggleButton(
                            icon: Icons.refresh,
                            label: 'Reset Camera',
                            isActive: false,
                            onTap: () {
                              setState(() {
                                _rotationX = 0;
                                _rotationY = 0;
                                _zoom = 1.0;
                              });
                            },
                          ),
                        ],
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

  Widget _buildToggleButton({
    required IconData icon,
    required String label,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isActive ? AppTheme.primaryColor.withOpacity(0.1) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isActive ? AppTheme.primaryColor : Colors.white12,
            width: 1,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: isActive ? AppTheme.primaryColor : Colors.white60, size: 16),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                color: isActive ? AppTheme.primaryColor : Colors.white60,
                fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Custom 3D Projection Painter
class Docking3DPainter extends CustomPainter {
  final double rotationX;
  final double rotationY;
  final double zoom;
  final bool showBonds;
  final bool showSurface;
  final List<int> bindingSites;
  final String fasta;
  final String smiles;

  Docking3DPainter({
    required this.rotationX,
    required this.rotationY,
    required this.zoom,
    required this.showBonds,
    required this.showSurface,
    required this.bindingSites,
    required this.fasta,
    required this.smiles,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2 - 40);
    
    // Draw background grid lines
    final paintGrid = Paint()
      ..color = Colors.white.withOpacity(0.03)
      ..strokeWidth = 1;
    for (int i = 0; i < size.width; i += 40) {
      canvas.drawLine(Offset(i.toDouble(), 0), Offset(i.toDouble(), size.height), paintGrid);
    }
    for (int i = 0; i < size.height; i += 40) {
      canvas.drawLine(Offset(0, i.toDouble()), Offset(size.width, i.toDouble()), paintGrid);
    }

    // Mathematical projection helper
    Offset project(double x, double y, double z) {
      // Apply rotation Y (horizontal spin)
      double x1 = x * cos(rotationY) - z * sin(rotationY);
      double z1 = x * sin(rotationY) + z * cos(rotationY);
      
      // Apply rotation X (vertical spin)
      double y2 = y * cos(rotationX) - z1 * sin(rotationX);
      double z2 = y * sin(rotationX) + z1 * cos(rotationX);
      
      // Perspective projection
      double perspective = 400 / (400 + z2);
      return Offset(
        center.dx + x1 * zoom * perspective * 2.5,
        center.dy + y2 * zoom * perspective * 2.5,
      );
    }

    // 1. GENERATE PROTEIN CLOUD (Receptor site)
    final random = Random(fasta.hashCode);
    final List<Map<String, dynamic>> proteinAtoms = [];
    
    // Create pre-allocated atoms around a sphere representing the binding pocket
    for (int i = 0; i < 60; i++) {
      double radius = 70.0 + random.nextDouble() * 30.0;
      double theta = random.nextDouble() * pi * 2;
      double phi = random.nextDouble() * pi;
      
      double x = radius * sin(phi) * cos(theta);
      double y = radius * sin(phi) * sin(theta);
      double z = radius * cos(phi);
      
      // Highlight binding residues
      bool isBindingResidue = i % 8 == 0;
      proteinAtoms.add({
        'x': x,
        'y': y,
        'z': z,
        'color': isBindingResidue
            ? AppTheme.accentColor.withOpacity(0.4)
            : Colors.grey.withOpacity(0.15),
        'radius': isBindingResidue ? 10.0 : 6.0,
      });
    }

    // Sort receptor atoms by z-order so we paint correctly
    proteinAtoms.sort((a, b) {
      // Estimate projected z
      double za = a['x'] * sin(rotationY) + a['z'] * cos(rotationY);
      double zb = b['x'] * sin(rotationY) + b['z'] * cos(rotationY);
      return zb.compareTo(za); // back-to-front
    });

    // Draw receptor cloud
    if (showSurface) {
      for (var atom in proteinAtoms) {
        final screenPos = project(atom['x'], atom['y'], atom['z']);
        final paint = Paint()
          ..color = atom['color']
          ..style = PaintingStyle.fill;
        canvas.drawCircle(screenPos, atom['radius'] * zoom, paint);
      }
    }

    // 2. GENERATE LIGAND ATOMS (Drug)
    final List<Map<String, dynamic>> drugAtoms = [];
    final smilesClean = smiles.replaceAll(RegExp(r'[^a-zA-Z]'), '');
    final ligandLength = min(smilesClean.length, 18);
    
    // Draw ligand as a branch structure
    for (int i = 0; i < ligandLength; i++) {
      // Arrange drug atoms in a helical molecule chain in the center of the pocket
      double t = i / ligandLength;
      double angle = t * pi * 4;
      double radius = 25.0 * sin(t * pi);
      
      double x = radius * cos(angle);
      double y = -30.0 + t * 60.0;
      double z = radius * sin(angle);
      
      Color atomColor = Colors.grey;
      double radiusAtom = 7.0;
      
      String char = smilesClean[i].toUpperCase();
      if (char == 'C') {
        atomColor = const Color(0xFF555555); // Carbon (dark grey)
      } else if (char == 'O') {
        atomColor = Colors.redAccent; // Oxygen (red)
        radiusAtom = 8.0;
      } else if (char == 'N') {
        atomColor = Colors.blueAccent; // Nitrogen (blue)
        radiusAtom = 8.0;
      } else if (char == 'F') {
        atomColor = Colors.greenAccent; // Fluorine
        radiusAtom = 9.0;
      } else if (char == 'S') {
        atomColor = Colors.orangeAccent; // Sulfur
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

    // Draw ligand chemical bonds
    final paintBond = Paint()
      ..color = Colors.white70
      ..strokeWidth = 3;
    
    for (int i = 0; i < drugAtoms.length - 1; i++) {
      final p1 = project(drugAtoms[i]['x'], drugAtoms[i]['y'], drugAtoms[i]['z']);
      final p2 = project(drugAtoms[i + 1]['x'], drugAtoms[i + 1]['y'], drugAtoms[i + 1]['z']);
      canvas.drawLine(p1, p2, paintBond);
    }

    // Draw ligand atoms
    for (int i = 0; i < drugAtoms.length; i++) {
      final atom = drugAtoms[i];
      final screenPos = project(atom['x'], atom['y'], atom['z']);
      
      // Draw Glow
      final paintGlow = Paint()
        ..color = atom['color'].withOpacity(0.3)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
      canvas.drawCircle(screenPos, (atom['radius'] + 3) * zoom, paintGlow);

      // Draw Main atom circle
      final paintAtom = Paint()
        ..color = atom['color']
        ..style = PaintingStyle.fill;
      canvas.drawCircle(screenPos, atom['radius'] * zoom, paintAtom);

      // Label symbols on atoms (e.g. C, O, N)
      if (zoom > 0.8) {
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

    // 3. DRAW HYDROGEN BONDS (Connections between ligand atoms and binding residues)
    if (showBonds && showSurface) {
      final paintHBond = Paint()
        ..color = AppTheme.primaryColor
        ..strokeWidth = 1.5;
      
      // Draw dotted binding lines
      for (int i = 0; i < min(bindingSites.length, 3); i++) {
        // Link first few drug atoms to the pre-designated binding receptor atoms
        final drugAtomIndex = min(i * 4, drugAtoms.length - 1);
        final proteinAtomIndex = min((i + 1) * 8, proteinAtoms.length - 1);

        final pDrug = project(
          drugAtoms[drugAtomIndex]['x'],
          drugAtoms[drugAtomIndex]['y'],
          drugAtoms[drugAtomIndex]['z'],
        );
        
        final pProt = project(
          proteinAtoms[proteinAtomIndex]['x'],
          proteinAtoms[proteinAtomIndex]['y'],
          proteinAtoms[proteinAtomIndex]['z'],
        );

        // Draw dotted line
        double dx = pProt.dx - pDrug.dx;
        double dy = pProt.dy - pDrug.dy;
        double distance = sqrt(dx * dx + dy * dy);
        int dashCount = (distance / 8).floor();
        
        for (int j = 0; j < dashCount; j += 2) {
          final start = Offset(
            pDrug.dx + (dx * j / dashCount),
            pDrug.dy + (dy * j / dashCount),
          );
          final end = Offset(
            pDrug.dx + (dx * (j + 1) / dashCount),
            pDrug.dy + (dy * (j + 1) / dashCount),
          );
          canvas.drawLine(start, end, paintHBond);
        }

        // Draw small glowing interaction target ring
        canvas.drawCircle(pProt, 12 * zoom, Paint()
          ..color = AppTheme.primaryColor.withOpacity(0.15)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
