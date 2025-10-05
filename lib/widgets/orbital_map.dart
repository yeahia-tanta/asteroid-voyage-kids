// lib/widgets/orbital_map.dart
import 'dart:math' as math;
import 'package:flutter/material.dart';

class OrbitalNode {
  final Widget child;
  final bool unlocked;
  final bool completed;

  const OrbitalNode({
    required this.child,
    required this.unlocked,
    required this.completed,
  });
}

/// Lays nodes evenly on a circular orbit with an animated dashed ring,
/// optional rocket over lastUnlockedIndex, and pulsing halo on nextTargetIndex.
class OrbitalMap extends StatefulWidget {
  final List<OrbitalNode> nodes;

  /// Diameter factor of the ring relative to the shortest side.
  /// 0.0..1.0 (e.g., 0.78 means 78% of min(width,height))
  final double ringFactor;

  /// Visual node size in logical pixels (diameter of each node box).
  final double nodeSize;

  /// Index markers
  final int? lastUnlockedIndex;
  final int? nextTargetIndex;

  const OrbitalMap({
    super.key,
    required this.nodes,
    this.ringFactor = 0.78,
    this.nodeSize = 120,
    this.lastUnlockedIndex,
    this.nextTargetIndex,
  });

  @override
  State<OrbitalMap> createState() => _OrbitalMapState();
}

class _OrbitalMapState extends State<OrbitalMap>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctl =
      AnimationController(vsync: this, duration: const Duration(seconds: 6))
        ..repeat();

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (_, cons) {
      final w = cons.maxWidth;
      final h = cons.maxHeight;
      final size = math.min(w, h);

      // If space is tight, shrink nodes automatically.
      final nodeSize = math.min(widget.nodeSize, size * 0.22);

      final ringDiameter = size * widget.ringFactor;
      final radius = ringDiameter / 2;
      final cx = w / 2;
      final cy = h / 2;

      // Precompute positions
      final n = widget.nodes.length;
      final positions = <Offset>[];
      for (int i = 0; i < n; i++) {
        final angle = (2 * math.pi * i) / n - math.pi / 2; // start at top
        final x = cx + radius * math.cos(angle);
        final y = cy + radius * math.sin(angle);
        positions.add(Offset(x - nodeSize / 2, y - nodeSize / 2));
      }

      // Centers for halo/rocket
      final centers = <Offset>[
        for (int i = 0; i < positions.length; i++)
          positions[i] + Offset(nodeSize / 2, nodeSize / 2),
      ];

      final lastIdx = (widget.lastUnlockedIndex != null &&
              widget.lastUnlockedIndex! >= 0 &&
              widget.lastUnlockedIndex! < n)
          ? widget.lastUnlockedIndex
          : null;

      final nextIdx = (widget.nextTargetIndex != null &&
              widget.nextTargetIndex! >= 0 &&
              widget.nextTargetIndex! < n)
          ? widget.nextTargetIndex
          : null;

      return AnimatedBuilder(
        animation: _ctl,
        builder: (_, __) {
          final phase = (_ctl.value * 18) % 18;
          return Stack(
            fit: StackFit.expand,
            children: [
              // Dashed orbit ring
              CustomPaint(
                painter: _OrbitPainter(
                  center: Offset(cx, cy),
                  radius: radius,
                  dashPhase: phase,
                ),
              ),

              // Halo behind next target
              if (nextIdx != null)
                _PulsingHalo(
                  center: centers[nextIdx],
                  radius: nodeSize * 0.95,
                ),

              // Rocket over last unlocked
              if (lastIdx != null)
                Positioned(
                  left: centers[lastIdx].dx - 14,
                  top: centers[lastIdx].dy - (nodeSize / 2) - 24,
                  child: const _FloatingRocket(),
                ),

              // Place nodes
              for (int i = 0; i < n; i++)
                Positioned(
                  left: positions[i].dx,
                  top: positions[i].dy,
                  width: nodeSize,
                  height: nodeSize,
                  child: Center(child: widget.nodes[i].child),
                ),
            ],
          );
        },
      );
    });
  }
}

class _OrbitPainter extends CustomPainter {
  final Offset center;
  final double radius;
  final double dashPhase;

  _OrbitPainter({
    required this.center,
    required this.radius,
    this.dashPhase = 0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..addOval(Rect.fromCircle(center: center, radius: radius));

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = Colors.white.withOpacity(.45);

    _drawDashedPath(canvas, path, paint, dash: 12, gap: 10, phase: dashPhase);
  }

  void _drawDashedPath(Canvas canvas, Path path, Paint paint,
      {required double dash, required double gap, double phase = 0}) {
    for (final metric in path.computeMetrics()) {
      double dist = phase % (dash + gap);
      while (dist < metric.length) {
        final next = dist + dash;
        final extract = metric.extractPath(dist, next.clamp(0, metric.length));
        canvas.drawPath(extract, paint);
        dist += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _OrbitPainter oldDelegate) =>
      oldDelegate.center != center ||
      oldDelegate.radius != radius ||
      oldDelegate.dashPhase != dashPhase;
}

class _PulsingHalo extends StatefulWidget {
  final Offset center;
  final double radius;
  const _PulsingHalo({required this.center, required this.radius});

  @override
  State<_PulsingHalo> createState() => _PulsingHaloState();
}

class _PulsingHaloState extends State<_PulsingHalo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctl =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))
        ..repeat();

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctl,
      builder: (_, __) {
        final t = _ctl.value; // 0..1
        final scale = 0.92 + 0.18 * (1 - (2 * (t - 0.5)).abs());
        final opacity = 0.28 + 0.20 * (1 - (2 * (t - 0.5)).abs());
        final size = widget.radius * scale;

        return Positioned(
          left: widget.center.dx - size / 2,
          top: widget.center.dy - size / 2,
          width: size,
          height: size,
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.amberAccent.withOpacity(opacity),
              boxShadow: [
                BoxShadow(
                  color: Colors.amberAccent.withOpacity(opacity),
                  blurRadius: 28,
                  spreadRadius: 10,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _FloatingRocket extends StatefulWidget {
  const _FloatingRocket();

  @override
  State<_FloatingRocket> createState() => _FloatingRocketState();
}

class _FloatingRocketState extends State<_FloatingRocket>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctl =
      AnimationController(vsync: this, duration: const Duration(seconds: 2))
        ..repeat(reverse: true);

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctl,
      builder: (_, __) {
        final dy = (0.5 - _ctl.value) * 6;
        return Transform.translate(
          offset: Offset(0, dy),
          child: const Icon(
            Icons.rocket_launch_rounded,
            size: 28,
            color: Colors.amberAccent,
          ),
        );
      },
    );
  }
}
