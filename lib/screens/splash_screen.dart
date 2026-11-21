import 'dart:io' show Platform;
import 'dart:math' as math;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:ramdan/screens/force_update_screen.dart';
import 'package:ramdan/screens/main_layout_screen.dart';
import 'package:ramdan/theme/app_theme.dart';
import 'package:quran_library/quran_library.dart';
import 'package:shimmer/shimmer.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late AnimationController _mainController;
  late AnimationController _backgroundController;
  late AnimationController _particleController;

  late Animation<double> _textOpacity;
  late Animation<double> _textScale;

  final List<Particle> _particles = [];
  final math.Random _random = math.Random();

  @override
  void initState() {
    super.initState();
    _initAnimations();
    _initParticles();
    _initApp();
  }

  void _initAnimations() {
    // Main Entry Animation
    _mainController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2500),
    );

    // Background Rotation/Pulse
    _backgroundController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    )..repeat(); // Slowly rotates forever

    // Particle Animation
    _particleController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(); // Particles simulation loop

    _textOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: const Interval(0.3, 0.8, curve: Curves.easeIn),
      ),
    );

    _textScale = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: const Interval(0.3, 1.0, curve: Curves.easeOutBack),
      ),
    );

    _mainController.forward();
  }

  void _initParticles() {
    for (int i = 0; i < 40; i++) {
      _particles.add(Particle(_random));
    }
  }

  Future<void> _initApp() async {
    try {
      final minDelay = Future.delayed(const Duration(seconds: 5));

      // Initialize background tasks silently
      QuranLibrary.init().catchError((e) {
        debugPrint('QuranLibrary init failed: $e');
      });

      await minDelay;
    } catch (e) {
      debugPrint('Error during splash initialization: $e');
    } finally {
      if (mounted) {
        Widget target = const MainLayoutScreen();

        // تحديث إجباري — يظهر فقط عند وجود إصدار أحدث في Google Play (أندرويد فقط)
        if (!kIsWeb && Platform.isAndroid) {
          try {
            final info = await InAppUpdate.checkForUpdate();
            if (info.updateAvailability == UpdateAvailability.updateAvailable) {
              target = ForceUpdateScreen(updateInfo: info);
            }
          } catch (e) {
            debugPrint('In-app update check failed: $e');
          }
        }

        Navigator.of(context).pushReplacement(
          PageRouteBuilder(
            pageBuilder: (_, __, ___) => target,
            transitionsBuilder: (_, animation, __, child) {
              return FadeTransition(opacity: animation, child: child);
            },
            transitionDuration: const Duration(milliseconds: 1000),
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _mainController.dispose();
    _backgroundController.dispose();
    _particleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // 1. Animated Gradient Background
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _backgroundController,
              builder: (context, child) {
                return Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: const [
                        Color(0xFF001510), // Deep Dark Green
                        Color(0xFF0D5D40), // Emerald
                        Color(0xFF000000), // Black
                      ],
                      stops: const [0.0, 0.5, 1.0],
                      transform: GradientRotation(
                        _backgroundController.value * 2 * math.pi,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          // 2. Rotating Geometric Pattern Overlay
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _backgroundController,
              builder: (context, child) {
                return Transform.rotate(
                  angle: _backgroundController.value * math.pi / 4, // Slow turn
                  child: CustomPaint(
                    painter: GeometricBackgroundPainter(
                      color: Colors.white.withOpacity(0.05),
                    ),
                  ),
                );
              },
            ),
          ),

          // 3. Gold Particles (Dust)
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _particleController,
              builder: (context, child) {
                return CustomPaint(
                  painter: ParticlePainter(
                    particles: _particles,
                    animationValue: _particleController.value,
                  ),
                );
              },
            ),
          ),

          // 4. Main Text Center
          Center(
            child: FadeTransition(
              opacity: _textOpacity,
              child: ScaleTransition(
                scale: _textScale,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Main Ramadan Text using Shimmer
                    Shimmer.fromColors(
                      baseColor: AppTheme.primaryGold,
                      highlightColor: Colors.white,
                      period: const Duration(seconds: 3),
                      child: Text(
                        "رمضان كريم",
                        textAlign: TextAlign.center,
                        style: GoogleFonts.amiri(
                          fontSize: 64, // Large size
                          fontWeight: FontWeight.bold,
                          height: 1.0,
                          shadows: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.3),
                              blurRadius: 20,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Subtitle
                    Text(
                      "تقبل الله منا ومنكم صالح الأعمال",
                      textAlign: TextAlign.center,
                      style: GoogleFonts.cairo(
                        fontSize: 16,
                        color: Colors.white70,
                        letterSpacing: 1.2,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // 5. Bottom Loading/Copyright
          Positioned(
            bottom: 60,
            left: 0,
            right: 0,
            child: FadeTransition(
              opacity: _textOpacity,
              child: Column(
                children: [
                  const SizedBox(
                    width: 30,
                    height: 30,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        AppTheme.primaryGold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    "نسخة عام ${HijriCalendar.now().hYear}هـ",
                    style: GoogleFonts.cairo(
                      fontSize: 12,
                      color: Colors.white38,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// HELPER CLASSES & PAINTERS
// -----------------------------------------------------------------------------

class Particle {
  late double x;
  late double y;
  late double size;
  late double speed;
  late double opacity;

  Particle(math.Random random) {
    reset(random, firstRun: true);
  }

  void reset(math.Random random, {bool firstRun = false}) {
    x = random.nextDouble();
    y = firstRun ? random.nextDouble() : 1.2; // Start from bottom if resetting
    size = random.nextDouble() * 3 + 1; // 1 to 4 size
    speed = random.nextDouble() * 0.005 + 0.002;
    opacity = random.nextDouble() * 0.5 + 0.2;
  }

  void update() {
    y -= speed;
    if (y < -0.1) {
      y = 1.1; // Loop back
    }
  }
}

class ParticlePainter extends CustomPainter {
  final List<Particle> particles;
  final double animationValue; // Just to trigger repaint

  ParticlePainter({required this.particles, required this.animationValue});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;

    for (var particle in particles) {
      particle.update(); // Update position

      paint.color = AppTheme.primaryGold.withOpacity(particle.opacity);
      canvas.drawCircle(
        Offset(particle.x * size.width, particle.y * size.height),
        particle.size,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant ParticlePainter oldDelegate) => true;
}

class GeometricBackgroundPainter extends CustomPainter {
  final Color color;
  GeometricBackgroundPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    final double patternSize = 80;

    // Draw Islamic Geometric Pattern Grid
    // Extend slightly beyond screen to handle rotation without gaps
    final diag = math.sqrt(size.width * size.width + size.height * size.height);
    final offset = (diag - size.width) / 2;

    // Simple 8-point star approximation grid
    for (double x = -offset; x < size.width + offset; x += patternSize) {
      for (double y = -offset; y < size.height + offset; y += patternSize) {
        _drawPatternUnit(canvas, Offset(x, y), patternSize, paint);
      }
    }
  }

  void _drawPatternUnit(
    Canvas canvas,
    Offset center,
    double size,
    Paint paint,
  ) {
    final r = size / 2.5;

    // Draw two overlapping squares (Rub el Hizb style base)
    canvas.save();
    canvas.translate(center.dx, center.dy);

    canvas.drawRect(
      Rect.fromCenter(center: Offset.zero, width: r, height: r),
      paint,
    );

    canvas.rotate(math.pi / 4);
    canvas.drawRect(
      Rect.fromCenter(center: Offset.zero, width: r, height: r),
      paint,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
