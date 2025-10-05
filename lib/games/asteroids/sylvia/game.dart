import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // arrows
import 'package:flutter/gestures.dart'; // PointerHoverEvent
import '../../../core/registry.dart';
import '../_router.dart';

/// Sylvia mini-game: Orbit hazards + sample collection.
/// Win if you survive [gameSeconds] with <= [maxHits] hits OR collect [targetSamples] samples.
class SylviaGame extends StatefulWidget {
  final StageMeta stage;
  const SylviaGame({super.key, required this.stage});

  @override
  State<SylviaGame> createState() => _SylviaGameState();
}

class _SylviaGameState extends State<SylviaGame> {
  // Config
  static const int gameSeconds = 18;
  static const int maxHits = 2;
  static const int targetSamples = 6;

  static const double playerW = 56, playerH = 24;
  static const double moonSize = 22;
  static const double sampleSize = 18;

  static const int tickMs = 16;
  static const int spawnOrbitEveryMs = 1200;
  static const int spawnSampleEveryMs = 900;

  static const double orbitFall = 1.6; // orbit center falling speed
  static const double sampleFall = 3.2;

  // State
  double _w = 360, _h = 640;
  double _playerX = 150;
  int _secondsLeft = gameSeconds;
  int _hits = 0;
  int _samples = 0;
  bool _running = false;

  final _rng = Random();
  Timer? _tick, _spawnOrbit, _spawnSample, _second;

  final List<_Orbit> _orbits = [];
  final List<_FallingSample> _falling = [];

  // Keyboard focus
  final FocusNode _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  @override
  void dispose() {
    _cancelAll();
    _focus.dispose();
    super.dispose();
  }

  void _cancelAll() {
    _running = false;
    _tick?.cancel();
    _spawnOrbit?.cancel();
    _spawnSample?.cancel();
    _second?.cancel();
    _tick = _spawnOrbit = _spawnSample = _second = null;
  }

  void _start() {
    if (!mounted) return;
    _focus.requestFocus();
    _playerX = _w / 2 - playerW / 2;
    _secondsLeft = gameSeconds;
    _hits = 0;
    _samples = 0;
    _orbits.clear();
    _falling.clear();
    _running = true;

    _tick = Timer.periodic(const Duration(milliseconds: tickMs), (_) {
      if (!_running || !mounted) return;
      setState(() => _step());
    });

    _spawnOrbit = Timer.periodic(const Duration(milliseconds: spawnOrbitEveryMs), (_) {
      if (!_running || !mounted) return;
      _spawnOrbitWave();
    });

    _spawnSample = Timer.periodic(const Duration(milliseconds: spawnSampleEveryMs), (_) {
      if (!_running || !mounted) return;
      _spawnSampleDrop();
    });

    _second = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!_running || !mounted) return;
      setState(() {
        _secondsLeft--;
        if (_secondsLeft <= 0) {
          _finish(success: _samples >= targetSamples || _hits <= maxHits);
        }
      });
    });
  }

  void _spawnOrbitWave() {
    // Create an orbit with two moons rotating around a drifting center
    final cx = 40 + _rng.nextDouble() * (_w - 80);
    final cy = -30.0;
    final radius = 28 + _rng.nextDouble() * 26; // 28..54
    final omega = (_rng.nextBool() ? 1 : -1) * (0.04 + _rng.nextDouble() * 0.06);
    _orbits.add(_Orbit(cx: cx, cy: cy, r: radius, omega: omega));
  }

  void _spawnSampleDrop() {
    final x = _rng.nextDouble() * (_w - sampleSize);
    _falling.add(_FallingSample(x: x, y: -sampleSize));
  }

  void _step() {
    // Update orbit centers and angles
    for (final o in _orbits) {
      o.cy += orbitFall;
      o.theta += o.omega;
    }
    _orbits.removeWhere((o) => o.cy > _h + 60);

    // Update samples
    for (final s in _falling) {
      s.y += sampleFall;
    }
    _falling.removeWhere((s) => s.y > _h + 40);

    final playerRect = Rect.fromLTWH(_playerX, _h - playerH - 20, playerW, playerH);

    // Collisions with moons (two per orbit, opposite angles)
    for (final o in _orbits) {
      final p1 = Offset(o.cx + o.r * cos(o.theta), o.cy + o.r * sin(o.theta));
      final p2 = Offset(o.cx + o.r * cos(o.theta + pi), o.cy + o.r * sin(o.theta + pi));

      if (_circleHitsRect(p1, moonSize, playerRect) || _circleHitsRect(p2, moonSize, playerRect)) {
        _hits++;
        // Push moons away by moving center far below to avoid multiple hits at once
        o.cy = _h + 200;
        if (_hits > maxHits) {
          _finish(success: false);
          return;
        }
      }
    }

    // Collect samples
    for (final s in _falling) {
      final r = Rect.fromLTWH(s.x, s.y, sampleSize, sampleSize);
      if (r.overlaps(playerRect)) {
        s.y = _h + 200;
        _samples++;
        if (_samples >= targetSamples) {
          _finish(success: true);
          return;
        }
      }
    }
  }

  bool _circleHitsRect(Offset c, double size, Rect rect) {
    final radius = size / 2;
    final nearestX = c.dx.clamp(rect.left, rect.right);
    final nearestY = c.dy.clamp(rect.top, rect.bottom);
    final dx = c.dx - nearestX;
    final dy = c.dy - nearestY;
    return dx * dx + dy * dy <= radius * radius;
  }

  void _finish({required bool success}) {
    if (!_running) return;
    _cancelAll();
    if (!mounted) return;

    final title = success ? 'Orbit Master!' : 'Collision!';
    final msg = success
        ? 'Samples: $_samples/$targetSamples  |  Hits: $_hits/$maxHits'
        : 'You were hit by moons. Samples: $_samples. Try again!';

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dctx) => AlertDialog(
        title: Text(title),
        content: Text(msg),
        actions: [
          if (!success)
            TextButton(
              onPressed: () {
                Navigator.of(dctx).pop();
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
                Navigator.of(dctx).pop();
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

  // -------- Controls --------
  void _onMouseHover(PointerHoverEvent e) {
    setState(() {
      _playerX = (e.localPosition.dx - playerW / 2).clamp(0, _w - playerW);
    });
  }

  void _onPanUpdate(DragUpdateDetails d) {
    setState(() {
      _playerX = (_playerX + d.delta.dx).clamp(0, _w - playerW);
    });
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    const step = 24.0;
    if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
      setState(() => _playerX = max(0, _playerX - step));
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
      setState(() => _playerX = min(_w - playerW, _playerX + step));
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Game - ${widget.stage.title}'),
        leading: BackButton(
          onPressed: () {
            _cancelAll();
            if (mounted) Navigator.of(context).maybePop();
          },
        ),
      ),
      body: LayoutBuilder(
        builder: (_, cons) {
          _w = cons.maxWidth;
          _h = cons.maxHeight;

          return Focus(
            autofocus: true,
            focusNode: _focus,
            onKeyEvent: _onKey,
            child: MouseRegion(
              onHover: _onMouseHover,
              child: GestureDetector(
                onPanUpdate: _onPanUpdate,
                behavior: HitTestBehavior.opaque,
                child: Stack(
                  children: [
                    Container(color: Colors.black),

                    // Orbits (centers)
                    ..._orbits.map((o) {
                      final p1 = Offset(o.cx + o.r * cos(o.theta), o.cy + o.r * sin(o.theta));
                      final p2 = Offset(o.cx + o.r * cos(o.theta + pi), o.cy + o.r * sin(o.theta + pi));
                      return Stack(children: [
                        // orbit guide (subtle)
                        Positioned(
                          left: o.cx - o.r,
                          top: o.cy - o.r,
                          child: Container(
                            width: o.r * 2,
                            height: o.r * 2,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white.withOpacity(.06)),
                            ),
                          ),
                        ),
                        // moons
                        Positioned(
                          left: p1.dx - moonSize / 2,
                          top: p1.dy - moonSize / 2,
                          child: const _Moon(),
                        ),
                        Positioned(
                          left: p2.dx - moonSize / 2,
                          top: p2.dy - moonSize / 2,
                          child: const _Moon(),
                        ),
                      ]);
                    }),

                    // Samples
                    ..._falling.map((s) => Positioned(
                          left: s.x,
                          top: s.y,
                          child: const _Sample(),
                        )),

                    // Player
                    Positioned(
                      left: _playerX,
                      top: _h - playerH - 20,
                      child: const _Ship(),
                    ),

                    // HUD
                    Positioned(
                      left: 12, top: 12,
                      child: _Hud(
                        seconds: _secondsLeft,
                        hits: _hits,
                        maxHits: maxHits,
                        samples: _samples,
                        targetSamples: targetSamples,
                      ),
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
                          'Move: mouse / ← →  |  Collect samples, dodge moons',
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Orbit {
  double cx, cy, r, theta, omega;
  _Orbit({required this.cx, required this.cy, required this.r, required this.omega})
      : theta = 0;
}

class _FallingSample {
  double x, y;
  _FallingSample({required this.x, required this.y});
}

class _Moon extends StatelessWidget {
  const _Moon();
  @override
  Widget build(BuildContext context) {
    return Container(
      width: _SylviaSizes.moon, height: _SylviaSizes.moon,
      decoration: const BoxDecoration(
        color: Color(0xFFBDBDBD),
        shape: BoxShape.circle,
      ),
    );
  }
}

class _Sample extends StatelessWidget {
  const _Sample();
  @override
  Widget build(BuildContext context) {
    return Container(
      width: _SylviaSizes.sample, height: _SylviaSizes.sample,
      decoration: const BoxDecoration(
        color: Color(0xFFFFF59D),
        shape: BoxShape.circle,
        boxShadow: [BoxShadow(color: Color(0xFFFFF176), blurRadius: 6)],
      ),
    );
  }
}

class _Ship extends StatelessWidget {
  const _Ship();
  @override
  Widget build(BuildContext context) {
    return Container(
      width: _SylviaSizes.playerW,
      height: _SylviaSizes.playerH,
      decoration: BoxDecoration(
        color: Colors.lightBlueAccent,
        borderRadius: BorderRadius.circular(6),
        boxShadow: const [BoxShadow(color: Colors.blueGrey, blurRadius: 4)],
      ),
    );
  }
}

class _Hud extends StatelessWidget {
  final int seconds, hits, maxHits, samples, targetSamples;
  const _Hud({
    required this.seconds,
    required this.hits,
    required this.maxHits,
    required this.samples,
    required this.targetSamples,
  });
  @override
  Widget build(BuildContext context) {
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
            const Icon(Icons.timer, color: Colors.white, size: 16),
            const SizedBox(width: 4),
            Text('$seconds s'),
            const SizedBox(width: 12),
            const Icon(Icons.favorite, color: Colors.redAccent, size: 16),
            const SizedBox(width: 4),
            Text('${max(0, maxHits - hits)} / $maxHits'),
            const SizedBox(width: 12),
            const Icon(Icons.science, color: Colors.amberAccent, size: 16),
            const SizedBox(width: 4),
            Text('$samples / $targetSamples'),
          ],
        ),
      ),
    );
  }
}

class _SylviaSizes {
  static const double playerW = 56, playerH = 24;
  static const double moon = 22;
  static const double sample = 18;
}
