import 'dart:math';
import 'package:flutter/material.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';
import '../../core/theme/app_theme.dart';
import '../auth/login_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  bool _isLastPage = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Background chemical grid/glows
          Positioned(
            top: -100,
            right: -100,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primaryColor.withOpacity(0.15),
                    blurRadius: 100,
                    spreadRadius: 10,
                  )
                ],
              ),
            ),
          ),
          Positioned(
            bottom: -50,
            left: -50,
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.accentColor.withOpacity(0.15),
                    blurRadius: 90,
                    spreadRadius: 10,
                  )
                ],
              ),
            ),
          ),

          PageView(
            controller: _pageController,
            onPageChanged: (index) {
              setState(() {
                _isLastPage = index == 2;
              });
            },
            children: [
              _buildPage(
                title: 'DrugSense AI',
                subtitle: 'Next-Gen Drug-Target Predictor',
                description: 'Leverage state-of-the-art biological graphs and cross-attention architectures to evaluate compound binding affinity in seconds.',
                isFirst: true,
              ),
              _buildPage(
                title: 'SMILES & FASTA Analysis',
                subtitle: 'Accelerated Screening Library',
                description: 'Input chemical SMILES strings and protein amino acid sequences to instantly calculate dissociation coordinates and binding sites.',
                isFirst: false,
              ),
              _buildPage(
                title: 'Comprehensive Exports',
                subtitle: 'Research PDF & Cloud Sync',
                description: 'Generate high-fidelity molecular affinity reports with standard Kd, Ki, and IC50 evaluations ready to share with your research team.',
                isFirst: false,
              ),
            ],
          ),

          // Bottom Action Bar
          Positioned(
            bottom: 40,
            left: 20,
            right: 20,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Skip Button
                TextButton(
                  onPressed: () {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(builder: (context) => const LoginScreen()),
                    );
                  },
                  child: const Text(
                    'SKIP',
                    style: TextStyle(
                      color: AppTheme.textMediumColor,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),

                // Indicator
                SmoothPageIndicator(
                  controller: _pageController,
                  count: 3,
                  effect: const ExpandingDotsEffect(
                    activeDotColor: AppTheme.primaryColor,
                    dotColor: Colors.black12,
                    dotHeight: 8,
                    dotWidth: 8,
                    expansionFactor: 3,
                  ),
                ),

                // Next or Get Started Button
                ElevatedButton(
                  onPressed: () {
                    if (_isLastPage) {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(builder: (context) => const LoginScreen()),
                      );
                    } else {
                      _pageController.nextPage(
                        duration: const Duration(milliseconds: 400),
                        curve: Curves.easeInOut,
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    _isLastPage ? 'GET STARTED' : 'NEXT',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildPage({
    required String title,
    required String subtitle,
    required String description,
    required bool isFirst,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Animation Canvas
          SizedBox(
            height: 220,
            width: double.infinity,
            child: CustomPaint(
              painter: ChemicalBondPainter(pulse: isFirst ? 1.0 : 0.6),
            ),
          ),
          const SizedBox(height: 40),

          // Titles
          Text(
            title,
            style: const TextStyle(
              color: AppTheme.primaryColor,
              fontSize: 32,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.0,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 10),
          Text(
            subtitle,
            style: const TextStyle(
              color: AppTheme.textDarkColor,
              fontSize: 18,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          Text(
            description,
            style: const TextStyle(
              color: AppTheme.textMediumColor,
              fontSize: 14,
              height: 1.5,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 60), // spacer for bottom action bar
        ],
      ),
    );
  }
}

// Beautiful particle painter simulating chemical compound nodes
class ChemicalBondPainter extends CustomPainter {
  final double pulse;
  ChemicalBondPainter({required this.pulse});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final paintLine = Paint()
      ..color = AppTheme.accentColor.withOpacity(0.3)
      ..strokeWidth = 2;

    final paintNode = Paint()
      ..color = AppTheme.primaryColor
      ..style = PaintingStyle.fill;

    final paintGlow = Paint()
      ..color = AppTheme.primaryColor.withOpacity(0.3)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);

    // Molecular locations
    final List<Offset> nodes = [
      center,
      center + const Offset(-60, -40),
      center + const Offset(60, -40),
      center + const Offset(-80, 40),
      center + const Offset(80, 40),
      center + const Offset(0, -80),
    ];

    // Draw connecting chemical bonds
    canvas.drawLine(nodes[0], nodes[1], paintLine);
    canvas.drawLine(nodes[0], nodes[2], paintLine);
    canvas.drawLine(nodes[1], nodes[3], paintLine);
    canvas.drawLine(nodes[2], nodes[4], paintLine);
    canvas.drawLine(nodes[0], nodes[5], paintLine);

    // Draw atom nodes with glows
    for (int i = 0; i < nodes.length; i++) {
      double radius = (i == 0) ? 14.0 : 8.0;
      if (i == 0) {
        // Pulse main node
        radius += sin(DateTime.now().millisecondsSinceEpoch / 400.0) * 2;
      }
      canvas.drawCircle(nodes[i], radius + 4, paintGlow);
      canvas.drawCircle(
        nodes[i],
        radius,
        paintNode..color = (i == 0) ? AppTheme.primaryColor : AppTheme.accentColor,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
