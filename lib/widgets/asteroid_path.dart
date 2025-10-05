// lib/widgets/asteroid_path.dart
import 'package:flutter/material.dart';

/// Data for each asteroid node on the path.
class AsteroidNode {
  final Widget child;
  final bool unlocked;
  final bool completed;
  const AsteroidNode({
    required this.child,
    required this.unlocked,
    required this.completed,
  });
}

/// Snake-like path of asteroids with animated dashed line and rocket marker.
/// Now supports: nextTarget halo + scroll hint.
class AsteroidPath extends StatefulWidget {
  final List<AsteroidNode> nodes;
  final double rowHeight;
  final EdgeInsets padding;
  final double nodeWidth;
  final double nodeAspectRatio;

  /// Index of the last unlocked node (for rocket marker)
  final int? lastUnlockedIndex;

  /// Index of the next target (first locked after last unlocked)
  final int? nextTargetIndex;

  const AsteroidPath({
    super.key,
    required this.nodes,
    this.rowHeight = 180,
    this.padding = const EdgeInsets.fromLTRB(16, 12, 16, 24),
    this.nodeWidth = 180,
    this.nodeAspectRatio = 0.92,
    this.lastUnlockedIndex,
    this.nextTargetIndex,
  });

  @override
  State<AsteroidPath> createState() => _AsteroidPathState();
}

class _AsteroidPathState extends State<AsteroidPath>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: const Duration(seconds: 4))
        ..repeat();

  final ScrollController _scrollCtl = ScrollController();
  bool _showScrollHint = false;

  @override
  void initState() {
    super.initState();
    _scrollCtl.addListener(_onScroll);
  }

  void _onScroll() {
    if (!_scrollCtl.hasClients) return;
    final atEnd = _scrollCtl.offset >= _scrollCtl.position.maxScrollExtent - 8;
    if (_showScrollHint == atEnd) {
      setState(() => _showScrollHint = !atEnd);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollCtl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (_, cons) {
        final maxW = cons.maxWidth;
        final maxH = cons.maxHeight;

        final columns = maxW >= 1100
            ? 5
            : maxW >= 880
                ? 4
                : maxW >= 640
                    ? 3
                    : 2;

        final positions = <Offset>[];
        final sizes = <Size>[];
        final usableW = maxW - widget.padding.left - widget.padding.right;
        final gaps = (columns - 1).clamp(1, 9999);
        final colSpacing = (usableW - (columns * widget.nodeWidth)) / gaps;
        final childH = widget.nodeWidth / widget.nodeAspectRatio;

        int lastRow = 0;
        for (int i = 0; i < widget.nodes.length; i++) {
          final rowIndex = i ~/ columns;
          final leftToRight = rowIndex.isEven;
          final colInRow = i % columns;
          final logicalCol = leftToRight ? colInRow : (columns - 1 - colInRow);

          final dx = widget.padding.left + logicalCol * (widget.nodeWidth + colSpacing);
          final dy = widget.padding.top + rowIndex * widget.rowHeight;

          positions.add(Offset(dx, dy));
          sizes.add(Size(widget.nodeWidth, childH));
          lastRow = rowIndex;
        }

        final totalHeight =
            widget.padding.top + (lastRow + 1) * widget.rowHeight + widget.padding.bottom;

        // Centers for the path
        final centers = <Offset>[];
        for (var i = 0; i < positions.length; i++) {
          final p = positions[i];
          final s = sizes[i];
          centers.add(Offset(p.dx + s.width / 2, p.dy + s.height / 2));
        }

        final rocketIndex = widget.lastUnlockedIndex != null &&
                widget.lastUnlockedIndex! < centers.length
            ? widget.lastUnlockedIndex!
            : null;

        final targetIndex = widget.nextTargetIndex != null &&
                widget.nextTargetIndex! < centers.length
            ? widget.nextTargetIndex!
            : null;

        // ضبط تلميحة الـ scroll بعد الإنشاء الأول
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_scrollCtl.hasClients) {
            final needScroll = totalHeight > maxH + 8;
            if (_showScrollHint != needScroll) {
              setState(() => _showScrollHint = needScroll);
            }
          }
        });

        return SingleChildScrollView(
          controller: _scrollCtl,
          padding: EdgeInsets.zero,
          child: SizedBox(
            height: totalHeight,
            child: AnimatedBuilder(
              animation: _controller,
              builder: (_, __) {
                final phase = (_controller.value * 18) % 18; // dash phase shift
                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // animated dashed path
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _SnakePathPainter(points: centers, dashPhase: phase),
                      ),
                    ),

                    // pulsing halo behind next target (if any)
                    if (targetIndex != null)
                      _PulsingHalo(
                        center: centers[targetIndex],
                        radius: widget.nodeWidth * 0.70,
                      ),

                    // rocket hovering above last unlocked (progress marker)
                    if (rocketIndex != null)
                      _RocketMarker(position: centers[rocketIndex]),

                    // place nodes
                    for (var i = 0; i < widget.nodes.length; i++)
                      Positioned(
                        left: positions[i].dx,
                        top: positions[i].dy,
                        width: sizes[i].width,
                        height: sizes[i].height,
                        child: widget.nodes[i].child,
                      ),

                    // scroll hint arrow at bottom center
                    if (_showScrollHint)
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 8,
                        child: const _ScrollHint(),
                      ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }
}

class _SnakePathPainter extends CustomPainter {
  final List<Offset> points;
  final double dashPhase;
  _SnakePathPainter({required this.points, this.dashPhase = 0});

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;

    final pathPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = Colors.white.withOpacity(.45);

    final p = Path()..moveTo(points.first.dx, points.first.dy);
    for (int i = 1; i < points.length; i++) {
      p.lineTo(points[i].dx, points[i].dy);
    }

    _drawDashedPath(canvas, p, pathPaint, dash: 10, gap: 8, phase: dashPhase);

    // glowing dots
    final dotPaint = Paint()
      ..style = PaintingStyle.fill
      ..color = Colors.amberAccent.withOpacity(.9);
    for (final pt in points) {
      canvas.drawCircle(pt, 2.4, dotPaint);
    }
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
  bool shouldRepaint(covariant _SnakePathPainter oldDelegate) =>
      oldDelegate.points != points || oldDelegate.dashPhase != dashPhase;
}

/// Little rocket marker that hovers slightly over the target asteroid.
class _RocketMarker extends StatelessWidget {
  final Offset position;
  const _RocketMarker({required this.position});

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: position.dx - 16,
      top: position.dy - 60,
      child: const _FloatingRocket(),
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
        final dy = (0.5 - _ctl.value) * 6; // float motion
        return Transform.translate(
          offset: Offset(0, dy),
          child: const Icon(Icons.rocket_launch_rounded,
              size: 30, color: Colors.amberAccent),
        );
      },
    );
  }
}

/// Pulsing halo behind a target node to attract attention.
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
        final scale = 0.9 + 0.15 * (1 - (2 * (t - 0.5)).abs());
        final opacity = 0.35 + 0.25 * (1 - (2 * (t - 0.5)).abs());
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
                  blurRadius: 24,
                  spreadRadius: 8,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// A small bouncing arrow hint to indicate scroll.
class _ScrollHint extends StatefulWidget {
  const _ScrollHint();

  @override
  State<_ScrollHint> createState() => _ScrollHintState();
}

class _ScrollHintState extends State<_ScrollHint>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctl =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 900))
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
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: const [
              Icon(Icons.keyboard_double_arrow_down_rounded,
                  color: Colors.white70, size: 28),
            ],
          ),
        );
      },
    );
  }
}
