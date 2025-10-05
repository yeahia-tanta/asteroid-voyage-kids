// lib/widgets/parallax_stars.dart
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/app_config.dart';

/// Lightweight parallax starfield background to sit behind your page content.
/// Usage:
/// Scaffold(
///   body: ParallaxStars(child: YourExistingContent()),
/// )
class ParallaxStars extends StatefulWidget {
  final Widget child;
  final bool enabled;
  const ParallaxStars({
    super.key,
    required this.child,
    this.enabled = true,
  });

  @override
  State<ParallaxStars> createState() => _ParallaxStarsState();
}

class _ParallaxStarsState extends State<ParallaxStars>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _t;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    )..repeat(); // slow loop
    _t = CurvedAnimation(parent: _controller, curve: Curves.linear);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled || !FeatureFlags.enableParallax) {
      return Container(color: ThemeTokens.bg, child: widget.child);
    }
    return AnimatedBuilder(
      animation: _t,
      builder: (_, __) {
        return Stack(
          fit: StackFit.expand,
          children: [
            // Gradient space backdrop
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF0B1020), Color(0xFF0B132B)],
                ),
              ),
            ),
            // Distant stars (slow)
            CustomPaint(
              painter: _StarLayerPainter(
                seed: 11,
                density: 0.00035,
                offset: Offset(_t.value * 10, _t.value * 4), // subtle drift
                colorBias: 0.85,
              ),
            ),
            // Near stars (faster & brighter)
            CustomPaint(
              painter: _StarLayerPainter(
                seed: 29,
                density: 0.00022,
                offset: Offset(-_t.value * 18, _t.value * 9),
                colorBias: 1.05,
              ),
            ),
            // Page content on top
            Positioned.fill(child: widget.child),
          ],
        );
      },
    );
  }
}

class _StarLayerPainter extends CustomPainter {
  final int seed;
  final double density;
  final Offset offset;
  final double colorBias;

  _StarLayerPainter({
    required this.seed,
    required this.density,
    required this.offset,
    required this.colorBias,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rnd = math.Random(seed);
    final paint = Paint()..style = PaintingStyle.fill;
    final count = (size.width * size.height * density).toInt().clamp(60, 300);

    for (int i = 0; i < count; i++) {
      // base star position
      final bx = rnd.nextDouble() * size.width;
      final by = rnd.nextDouble() * size.height;

      // apply slight offset (parallax drift)
      final dx = (bx + offset.dx) % size.width;
      final dy = (by + offset.dy) % size.height;

      final baseR = rnd.nextDouble() * 1.6 + 0.4;
      final twinkle = (math.sin((bx + by) * 0.015) * 0.5 + 0.5) * 0.25;
      final r = baseR + twinkle;

      // Color mix — mostly white with a few cyan/gold stars
      final pick = rnd.nextDouble() * colorBias;
      Color c;
      if (pick < 0.75) {
        c = Colors.white.withOpacity(0.82);
      } else if (pick < 0.9) {
        c = ThemeTokens.accentAlt.withOpacity(0.75);
      } else {
        c = ThemeTokens.accent.withOpacity(0.70);
      }
      paint.color = c;
      canvas.drawCircle(Offset(dx, dy), r, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _StarLayerPainter old) {
    return old.offset != offset ||
        old.density != density ||
        old.seed != seed ||
        old.colorBias != colorBias;
  }
}
