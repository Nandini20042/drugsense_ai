import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/auth_provider.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  double _progressValue = 0.0;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    _startLoading();
  }

  void _startLoading() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final authFuture = authProvider.ensureInitialized();

    // Quick startup progress animation while verifying JWT token with GET /api/auth/profile
    for (int i = 1; i <= 5; i++) {
      await Future.delayed(const Duration(milliseconds: 80));
      if (mounted) {
        setState(() {
          _progressValue = i / 5;
        });
      }
    }

    await authFuture;
    if (!mounted) return;

    Navigator.pushReplacementNamed(
      context,
      authProvider.isAuthenticated ? '/dashboard' : '/login',
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        alignment: CenterPlaygroundModel.centerAlignment,
        children: [
          // Background soft color gradient glows
          Positioned(
            top: -50,
            left: -50,
            child: Container(
              width: 280,
              height: 280,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primaryColor.withOpacity(0.08),
                    blurRadius: 120,
                    spreadRadius: 10,
                  )
                ],
              ),
            ),
          ),
          
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Rotating/Pulsing Core Painter
              AnimatedBuilder(
                animation: _pulseController,
                builder: (context, child) {
                  return SizedBox(
                    width: 140,
                    height: 140,
                    child: CustomPaint(
                      painter: SplashLogoPainter(pulse: _pulseController.value),
                    ),
                  );
                },
              ),
              const SizedBox(height: 35),

              // Title text
              const Text(
                'DrugSense AI',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2.0,
                  color: AppTheme.textDarkColor,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Predictive Bioinformatics Suite',
                style: TextStyle(
                  fontSize: 13,
                  color: AppTheme.textMediumColor,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 60),

              // Glowing progress bar
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 60.0),
                child: Column(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: _progressValue,
                        backgroundColor: Colors.black12,
                        valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.primaryColor),
                        minHeight: 4,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'System initializing... ${(_progressValue * 100).toInt()}%',
                      style: const TextStyle(
                        fontSize: 11,
                        fontFamily: 'monospace',
                        color: AppTheme.textMediumColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// Abstract alignment constant helper to prevent compiler/layout naming errors
class CenterPlaygroundModel {
  static const Alignment centerAlignment = Alignment.center;
}

// Custom painter that draws a molecular orbit structure
class SplashLogoPainter extends CustomPainter {
  final double pulse;
  SplashLogoPainter({required this.pulse});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final paintRing = Paint()
      ..color = AppTheme.primaryColor.withOpacity(0.15 + (0.15 * pulse))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    final paintCore = Paint()
      ..color = AppTheme.primaryColor
      ..style = PaintingStyle.fill;

    final paintGlow = Paint()
      ..color = AppTheme.primaryColor.withOpacity(0.4)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);

    // Draw central nucleus with pulsating glow
    canvas.drawCircle(center, 12 + (4 * pulse), paintGlow);
    canvas.drawCircle(center, 12 + (3 * pulse), paintCore);

    // Draw orbits
    canvas.save();
    canvas.translate(center.dx, center.dy);
    
    // Orbit 1 (horizontal ellipse)
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: 90 + (10 * pulse), height: 35),
      paintRing,
    );

    // Orbit 2 (60 degrees angle)
    canvas.rotate(pi / 3);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: 90 + (10 * pulse), height: 35),
      paintRing,
    );

    // Orbit 3 (-60 degrees angle)
    canvas.rotate(-2 * pi / 3);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: 90 + (10 * pulse), height: 35),
      paintRing,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
