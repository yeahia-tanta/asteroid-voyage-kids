import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/gestures.dart';
import '../../../core/registry.dart';
import '../_router.dart';

/// Cybele mini-game: Gravity Wells
/// Controls: ship smoothly follows mouse pointer (no click). Arrow keys & touch drag supported.
/// Win if you survive [gameSeconds] with <= [maxHits] hits OR collect [targetCrystals] crystals.
class CybeleGame extends StatefulWidget {
  final StageMeta stage;
  const CybeleGame({super.key, required this.stage});

  @override
  State<CybeleGame> createState() => _CybeleGameState();
}

class _CybeleGameState extends State<CybeleGame> {
  // Config
  static const int gameSeconds = 18;
  static const int maxHits = 2;
  static const int targetCrystals = 6;

  static const double shipSize = 28;
  static const double wellRadius = 46;     // visual radius
  static const double dangerRadius = 26;   // collision radius (core)
  static const double crystalSize = 18;

  static const double shipLerp = 0.18;     // smoothing towards target
  static const double keyStep = 14;

  static const int tickMs = 16;
  static const int spawnWellEveryMs = 1100;
  static const int spawnCrystalEveryMs = 900;
  static const double fallSpeed = 2.3;     // wells & crystals fall

  // State
  double _w = 360, _h = 640;
  Offset _ship = const Offset(180, 420);
  Offset _target = const Offset(180, 420);

  int _secondsLeft = gameSeconds;
  int _hits = 0;
  int _crystals = 0;
  bool _running = false;

  final _rng = Random();
  Timer? _tick, _spawnWell, _spawnCrystal, _second;

  final List<_Well> _wells = [];
  final List<_Crystal> _crystalsList = [];

  // Keyboard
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
    _spawnWell?.cancel();
    _spawnCrystal?.cancel();
    _second?.cancel();
    _tick = _spawnWell = _spawnCrystal = _second = null;
  }

  void _start() {
    if (!mounted) return;
    _focus.requestFocus();
    _ship = Offset(_w / 2, _h * .65);
    _target = _ship;
    _secondsLeft = gameSeconds;
    _hits = 0;
    _crystals = 0;
    _wells.clear();
    _crystalsList.clear();
    _running = true;

    _tick = Timer.periodic(const Duration(milliseconds: tickMs), (_) {
      if (!_running || !mounted) return;
      setState(() => _step());
    });

    _spawnWell = Timer.periodic(const Duration(milliseconds: spawnWellEveryMs), (_) {
      if (!_running || !mounted) return;
      _spawnWellWave();
    });

    _spawnCrystal = Timer.periodic(const Duration(milliseconds: spawnCrystalEveryMs), (_) {
      if (!_running || !mounted) return;
      _spawnCrystalDrop();
    });

    _second = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!_running || !mounted) return;
      setState(() {
        _secondsLeft--;
        if (_secondsLeft <= 0) {
          _finish(success: _crystals >= targetCrystals || _hits <= maxHits);
        }
      });
    });
  }

  void _spawnWellWave() {
    final cx = 30 + _rng.nextDouble() * (_w - 60);
    final cy = -wellRadius;
    final spin = (_rng.nextBool() ? 1 : -1) * (0.02 + _rng.nextDouble() * 0.05);
    _wells.add(_Well(cx: cx, cy: cy, theta: 0, spin: spin));
  }

  void _spawnCrystalDrop() {
    final x = _rng.nextDouble() * (_w - crystalSize) + crystalSize / 2;
    _crystalsList.add(_Crystal(x: x, y: -crystalSize));
  }

  void _step() {
    // Smooth ship movement towards target
    final dx = _target.dx - _ship.dx;
    final dy = _target.dy - _ship.dy;
    _ship = Offset(_ship.dx + dx * shipLerp, _ship.dy + dy * shipLerp);
    _ship = Offset(_ship.dx.clamp(shipSize/2, _w - shipSize/2),
                   _ship.dy.clamp(shipSize/2, _h - shipSize/2));

    // Move wells & crystals downward + spin wells
    for (final w in _wells) {
      w.cy += fallSpeed;
      w.theta += w.spin;
    }
    _wells.removeWhere((w) => w.cy - wellRadius > _h + 40);

    for (final c in _crystalsList) {
      c.y += fallSpeed * 1.5;
    }
    _crystalsList.removeWhere((c) => c.y > _h + 40);

    // Collisions: ship vs well core (danger radius)
    for (final w in _wells) {
      final d = (Offset(w.cx, w.cy) - _ship).distance;
      if (d <= dangerRadius + shipSize * 0.4) {
        _hits++;
        w.cy = _h + 200; // consume/avoid multi-hit
        if (_hits > maxHits) {
          _finish(success: false);
          return;
        }
      }
    }

    // Collect crystals
    for (final c in _crystalsList) {
      final rect = Rect.fromCircle(center: Offset(c.x, c.y), radius: crystalSize/2);
      final shipRect = Rect.fromCenter(center: _ship, width: shipSize, height: shipSize);
      if (rect.overlaps(shipRect)) {
        c.y = _h + 200;
        _crystals++;
        if (_crystals >= targetCrystals) {
          _finish(success: true);
          return;
        }
      }
    }
  }

  void _finish({required bool success}) {
    if (!_running) return;
    _cancelAll();
    if (!mounted) return;

    final title = success ? 'Crystal Navigator!' : 'Pulled In!';
    final msg = success
        ? 'Crystals: $_crystals/$targetCrystals  |  Hits: $_hits/$maxHits'
        : 'Gravity wells pulled you in. Crystals: $_crystals. Try again!';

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
    _target = e.localPosition;
  }

  void _onPanUpdate(DragUpdateDetails d) {
    _target = Offset(
      (_target.dx + d.delta.dx).clamp(0, _w),
      (_target.dy + d.delta.dy).clamp(0, _h),
    );
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
      _target = Offset(max(shipSize/2, _target.dx - keyStep), _target.dy);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
      _target = Offset(min(_w - shipSize/2, _target.dx + keyStep), _target.dy);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
      _target = Offset(_target.dx, max(shipSize/2, _target.dy - keyStep));
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
      _target = Offset(_target.dx, min(_h - shipSize/2, _target.dy + keyStep));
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
          _cancelAll();
          if (mounted) Navigator.of(context).maybePop();
        }),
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
              onHover: _onMouseHover, // ship follows mouse
              child: GestureDetector(
                onPanUpdate: _onPanUpdate, // touch support
                behavior: HitTestBehavior.opaque,
                child: Stack(
                  children: [
                    Container(color: Colors.black),

                    // Wells (draw ring + core)
                    ..._wells.map((w) => _WellWidget(w: w)),

                    // Crystals
                    ..._crystalsList.map((c) => Positioned(
                      left: c.x - crystalSize/2, top: c.y - crystalSize/2,
                      child: const _CrystalWidget(),
                    )),

                    // Ship
                    Positioned(
                      left: _ship.dx - shipSize/2,
                      top:  _ship.dy - shipSize/2,
                      child: const _Ship(),
                    ),

                    // HUD
                    Positioned(
                      left: 12, top: 12,
                      child: _Hud(
                        seconds: _secondsLeft,
                        hits: _hits, maxHits: maxHits,
                        crystals: _crystals, target: targetCrystals,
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
                          'Move: mouse / drag / arrows   |   Avoid well cores, collect crystals',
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

class _Well {
  double cx, cy, theta, spin;
  _Well({required this.cx, required this.cy, required this.theta, required this.spin});
}

class _Crystal {
  double x, y;
  _Crystal({required this.x, required this.y});
}

class _WellWidget extends StatelessWidget {
  final _Well w;
  const _WellWidget({required this.w});
  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: w.cx - _CybeleSizes.wellRadius, top: w.cy - _CybeleSizes.wellRadius,
      child: Transform.rotate(
        angle: w.theta,
        child: SizedBox(
          width: _CybeleSizes.wellRadius * 2,
          height: _CybeleSizes.wellRadius * 2,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // outer ring
              Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white.withOpacity(.10), width: 2),
                ),
              ),
              // inner core (danger)
              Container(
                width: _CybeleSizes.dangerRadius * 2,
                height: _CybeleSizes.dangerRadius * 2,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.deepPurple.withOpacity(.35),
                  boxShadow: const [BoxShadow(color: Colors.deepPurpleAccent, blurRadius: 8)],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CrystalWidget extends StatelessWidget {
  const _CrystalWidget();
  @override
  Widget build(BuildContext context) {
    return Container(
      width: _CybeleSizes.crystal, height: _CybeleSizes.crystal,
      decoration: const BoxDecoration(
        color: Color(0xFF80DEEA),
        shape: BoxShape.circle,
        boxShadow: [BoxShadow(color: Color(0xFF26C6DA), blurRadius: 6)],
      ),
    );
  }
}

class _Ship extends StatelessWidget {
  const _Ship();
  @override
  Widget build(BuildContext context) {
    return Container(
      width: _CybeleSizes.ship,
      height: _CybeleSizes.ship,
      decoration: BoxDecoration(
        color: Colors.lightBlueAccent,
        shape: BoxShape.circle,
        boxShadow: const [BoxShadow(color: Colors.blueGrey, blurRadius: 4)],
      ),
    );
  }
}

class _Hud extends StatelessWidget {
  final int seconds, hits, maxHits, crystals, target;
  const _Hud({
    required this.seconds,
    required this.hits,
    required this.maxHits,
    required this.crystals,
    required this.target,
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
            const Icon(Icons.auto_awesome, color: Colors.cyanAccent, size: 16),
            const SizedBox(width: 4),
            Text('$crystals / $target'),
          ],
        ),
      ),
    );
  }
}

class _CybeleSizes {
  static const double ship = 28;
  static const double wellRadius = 46;
  static const double dangerRadius = 26;
  static const double crystal = 18;
}
