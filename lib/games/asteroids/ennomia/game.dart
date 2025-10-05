import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/registry.dart';
import '../_router.dart';

/// Eunomia mini-game: Lunar-lander style.
/// Win if you land on the pad with safe vertical speed and small horizontal offset before fuel runs out.
class EunomiaGame extends StatefulWidget {
  final StageMeta stage;
  const EunomiaGame({super.key, required this.stage});

  @override
  State<EunomiaGame> createState() => _EunomiaGameState();
}

class _EunomiaGameState extends State<EunomiaGame> {
  // Tuning
  static const double g = 0.12;          // gravity
  static const double thrust = 0.28;     // up thrust
  static const double hAccel = 0.08;     // horizontal acceleration
  static const double hFriction = 0.98;  // horizontal damping
  static const double safeVy = 1.0;      // max safe vertical speed
  static const double safeOffset = 24;   // max horizontal offset from pad center
  static const int tickMs = 16;
  static const double shipW = 28, shipH = 34;
  static const double padW = 90, padH = 10;

  // World
  double _w = 360, _h = 640;
  Rect _pad = Rect.zero; // بدل late

  // Ship state
  double x = 0, y = 0;    // top-left
  double vx = 0, vy = 0;
  double fuel = 100;      // %
  bool thrusting = false;
  bool left = false, right = false;

  // Loop
  bool running = false;
  Timer? _tick;

  // Keyboard
  final FocusNode _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  @override
  void dispose() {
    _stop();
    _focus.dispose();
    super.dispose();
  }

  void _stop() {
    running = false;
    _tick?.cancel();
    _tick = null;
  }

  void _resetWorld() {
    // لو المنصّة لسه مش متعرّفة، حطها مبدئياً
    if (_pad == Rect.zero) {
      _pad = Rect.fromCenter(center: Offset(_w / 2, _h - 50), width: padW, height: padH);
    }

    final cx = _pad.center.dx;
    x = cx - shipW / 2;
    y = 40;
    vx = 0;
    vy = 0;
    fuel = 100;
    thrusting = left = right = false;
  }

  void _start() {
    if (!mounted) return;
    _focus.requestFocus();
    _resetWorld();
    running = true;
    _tick = Timer.periodic(const Duration(milliseconds: tickMs), (_) {
      if (!mounted || !running) return;
      setState(_step);
    });
  }

  void _finish({required bool success, required String reason}) {
    if (!running) return;
    _stop();
    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (d) => AlertDialog(
        title: Text(success ? 'Soft Landing!' : 'Hard Landing'),
        content: Text(reason),
        actions: [
          if (!success)
            TextButton(
              onPressed: () {
                Navigator.of(d).pop();
                Future.microtask(() {
                  if (!mounted) return;
                  _start();
                });
              },
              child: const Text('Retry'),
            ),
          if (success)
            TextButton(
              onPressed: () {
                Navigator.of(d).pop();
                Future.microtask(() {
                  if (!mounted) return;
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(builder: (_) => ToQuizScreen(stage: widget.stage)),
                  );
                });
              },
              child: const Text('Continue'),
            ),
        ],
      ),
    );
  }

  void _step() {
    // Input -> forces
    if (fuel > 0 && thrusting) {
      vy -= thrust;
      fuel = (fuel - 0.35).clamp(0, 100);
    }
    if (left) vx -= hAccel;
    if (right) vx += hAccel;

    // Integrate
    vy += g;
    vx *= hFriction;

    x += vx;
    y += vy;

    // Bounds (walls)
    if (x < 0) { x = 0; vx = 0; }
    if (x > _w - shipW) { x = _w - shipW; vx = 0; }
    if (y < 0) { y = 0; vy = 0; }

    // Touchdown
    final shipRect = Rect.fromLTWH(x, y, shipW, shipH);
    final floorY = _h - shipH - 5;

    if (y >= floorY) {
      final shipCenterX = x + shipW / 2;
      final padCenterX = _pad.center.dx;
      final offset = (shipCenterX - padCenterX).abs();

      if (shipRect.overlaps(_pad.inflate(2))) {
        if (vy.abs() <= safeVy && offset <= safeOffset) {
          _finish(success: true, reason: 'Vertical speed: ${vy.abs().toStringAsFixed(2)}  | Offset: ${offset.toStringAsFixed(1)}');
        } else {
          _finish(success: false, reason: 'Too fast or off-center.\nV: ${vy.abs().toStringAsFixed(2)}  | Offset: ${offset.toStringAsFixed(1)}');
        }
      } else {
        _finish(success: false, reason: 'Missed the pad. Try centering first.');
      }
      return;
    }
  }

  // Keyboard input
  KeyEventResult _onKey(FocusNode node, KeyEvent e) {
    final isDown = e is KeyDownEvent;
    if (e.logicalKey == LogicalKeyboardKey.arrowUp) {
      thrusting = isDown;
      return KeyEventResult.handled;
    }
    if (e.logicalKey == LogicalKeyboardKey.arrowLeft) {
      left = isDown;
      return KeyEventResult.handled;
    }
    if (e.logicalKey == LogicalKeyboardKey.arrowRight) {
      right = isDown;
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Game - ${widget.stage.title}'),
        leading: BackButton(onPressed: () {
          _stop();
          if (mounted) Navigator.of(context).maybePop();
        }),
      ),
      body: LayoutBuilder(
        builder: (_, cons) {
          _w = cons.maxWidth;
          _h = cons.maxHeight;

          // أول مرة فقط: نزبط المنصة
          if (_pad == Rect.zero) {
            _pad = Rect.fromCenter(center: Offset(_w / 2, _h - 50), width: padW, height: padH);
          }

          return Focus(
            autofocus: true,
            focusNode: _focus,
            onKeyEvent: _onKey,
            child: GestureDetector(
              onTapDown: (_) => thrusting = true,
              onTapUp: (_) => thrusting = false,
              onTapCancel: () => thrusting = false,
              child: Stack(
                children: [
                  Container(color: Colors.black),

                  // landing pad
                  Positioned.fromRect(
                    rect: _pad,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.greenAccent,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),

                  // ship
                  Positioned(
                    left: x, top: y,
                    child: const _Ship(),
                  ),

                  // HUD
                  Positioned(
                    left: 12, top: 12,
                    child: _Hud(vx: vx, vy: vy, fuel: fuel),
                  ),

                  // Hint
                  Positioned(
                    right: 12, bottom: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(.12),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.white24),
                      ),
                      child: const Text(
                        'Controls: ↑ thrust  |  ←/→ move  |  Tap & hold (mobile)',
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Ship extends StatelessWidget {
  const _Ship();
  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _ShipPainter(),
      size: const Size(_Sizes.shipW, _Sizes.shipH),
    );
  }
}

class _ShipPainter extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    final body = Paint()..color = Colors.lightBlueAccent;
    final flame = Paint()..color = Colors.orangeAccent;
    final w = s.width, h = s.height;

    final path = Path()
      ..moveTo(w/2, 0)
      ..lineTo(w, h*0.75)
      ..lineTo(0, h*0.75)
      ..close();
    c.drawPath(path, body);

    c.drawOval(Rect.fromCenter(center: Offset(w/2, h*0.88), width: w*0.28, height: h*0.22), flame);
  }
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _Hud extends StatelessWidget {
  final double vx, vy, fuel;
  const _Hud({required this.vx, required this.vy, required this.fuel});
  @override
  Widget build(BuildContext context) {
    String sign(double v) => v >= 0 ? '+' : '-';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white24),
      ),
      child: DefaultTextStyle(
        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        child: Row(
          children: [
            const Icon(Icons.speed, color: Colors.white, size: 16),
            const SizedBox(width: 4),
            Text('Vx ${sign(vx)}${vx.abs().toStringAsFixed(2)}'),
            const SizedBox(width: 10),
            Text('Vy ${sign(vy)}${vy.abs().toStringAsFixed(2)}'),
            const SizedBox(width: 12),
            const Icon(Icons.local_gas_station, color: Colors.amber, size: 16),
            const SizedBox(width: 4),
            Text('${fuel.toStringAsFixed(0)}%'),
          ],
        ),
      ),
    );
  }
}

class _Sizes {
  static const double shipW = 28, shipH = 34;
}
