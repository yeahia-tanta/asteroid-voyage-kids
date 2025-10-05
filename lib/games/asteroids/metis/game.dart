import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/gestures.dart';
import '../../../core/registry.dart';
import '../_router.dart';

/// Metis mini-game: Side scroller with vertical control.
/// Pass through pillar gaps and collect stars.
/// Win if you survive [gameSeconds] with <= [maxHits] hits OR collect [targetStars] stars.
class MetisGame extends StatefulWidget {
  final StageMeta stage;
  const MetisGame({super.key, required this.stage});

  @override
  State<MetisGame> createState() => _MetisGameState();
}

class _MetisGameState extends State<MetisGame> {
  // Config
  static const int gameSeconds = 20;
  static const int maxHits = 2;
  static const int targetStars = 6;

  static const double playerW = 48, playerH = 26;
  static const double pillarW = 40;
  static const double gapHMin = 110, gapHMax = 160;
  static const double scrollSpeed = 3.0;
  static const double starSize = 18;

  static const int tickMs = 16;
  static const int spawnEveryMs = 900;

  // State
  double _w = 360, _h = 640;
  double _playerY = 240;
  int _secondsLeft = gameSeconds;
  int _hits = 0;
  int _stars = 0;
  bool _running = false;

  final _rng = Random();
  Timer? _tick, _spawn, _second;

  final List<_Pillar> _pillars = [];
  final List<_Star> _starsList = [];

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
    _spawn?.cancel();
    _second?.cancel();
    _tick = _spawn = _second = null;
  }

  void _start() {
    if (!mounted) return;
    _focus.requestFocus();
    _playerY = _h / 2 - playerH / 2;
    _secondsLeft = gameSeconds;
    _hits = 0;
    _stars = 0;
    _pillars.clear();
    _starsList.clear();
    _running = true;

    _tick = Timer.periodic(const Duration(milliseconds: tickMs), (_) {
      if (!_running || !mounted) return;
      setState(() => _step());
    });

    _spawn = Timer.periodic(const Duration(milliseconds: spawnEveryMs), (_) {
      if (!_running || !mounted) return;
      _spawnPillar();
    });

    _second = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!_running || !mounted) return;
      setState(() {
        _secondsLeft--;
        if (_secondsLeft <= 0) {
          _finish(success: _stars >= targetStars || _hits <= maxHits);
        }
      });
    });
  }

  void _spawnPillar() {
    final gapH = gapHMin + _rng.nextDouble() * (gapHMax - gapHMin);
    final gapY = 40 + _rng.nextDouble() * (_h - 80 - gapH);
    final x = _w + pillarW;
    _pillars.add(_Pillar(x: x, gapY: gapY, gapH: gapH));

    // Star in the middle of the gap (optional)
    if (_rng.nextBool()) {
      _starsList.add(_Star(x: x + pillarW / 2 - starSize / 2, y: gapY + gapH / 2 - starSize / 2));
    }
  }

  void _step() {
    // Move pillars and stars
    for (final p in _pillars) {
      p.x -= scrollSpeed;
    }
    for (final s in _starsList) {
      s.x -= scrollSpeed;
    }

    _pillars.removeWhere((p) => p.x + pillarW < -40);
    _starsList.removeWhere((s) => s.x + starSize < -40);

    final playerRect = Rect.fromLTWH(24, _playerY, playerW, playerH);

    // Collisions with pillars (top/bottom rectangles)
    for (final p in _pillars) {
      final topRect = Rect.fromLTWH(p.x, 0, pillarW, p.gapY);
      final bottomRect = Rect.fromLTWH(p.x, p.gapY + p.gapH, pillarW, _h - (p.gapY + p.gapH));

      if (topRect.overlaps(playerRect) || bottomRect.overlaps(playerRect)) {
        _hits++;
        p.x = -100; // move away to avoid multi-hit
        if (_hits > maxHits) {
          _finish(success: false);
          return;
        }
      }
    }

    // Collect stars
    for (final s in _starsList) {
      final r = Rect.fromLTWH(s.x, s.y, starSize, starSize);
      if (r.overlaps(playerRect)) {
        s.x = -100;
        _stars++;
        if (_stars >= targetStars) {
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

    final title = success ? 'Smooth Navigator!' : 'Crashed!';
    final msg = success
        ? 'Stars: $_stars/$targetStars | Hits: $_hits/$maxHits'
        : 'You hit the rocks. Stars: $_stars. Try again!';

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
      _playerY = (e.localPosition.dy - playerH / 2).clamp(0, _h - playerH);
    });
  }

  void _onPanUpdate(DragUpdateDetails d) {
    setState(() {
      _playerY = (_playerY + d.delta.dy).clamp(0, _h - playerH);
    });
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    const step = 24.0;
    if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
      setState(() => _playerY = max(0, _playerY - step));
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
      setState(() => _playerY = min(_h - playerH, _playerY + step));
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

                    // pillars
                    ..._pillars.map((p) => _PillarWidget(p: p, h: _h)),

                    // stars
                    ..._starsList.map((s) => Positioned(
                          left: s.x, top: s.y,
                          child: const _StarWidget(),
                        )),

                    // player
                    Positioned(
                      left: 24, top: _playerY,
                      child: const _Ship(),
                    ),

                    // HUD
                    Positioned(
                      left: 12, top: 12,
                      child: _Hud(
                        seconds: _secondsLeft,
                        hits: _hits,
                        maxHits: maxHits,
                        stars: _stars,
                        targetStars: targetStars,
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
                          'Move: mouse / drag / ↑ ↓  |  Pass gaps, collect stars',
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

class _Pillar {
  double x;
  final double gapY, gapH;
  _Pillar({required this.x, required this.gapY, required this.gapH});
}

class _Star {
  double x, y;
  _Star({required this.x, required this.y});
}

class _PillarWidget extends StatelessWidget {
  final _Pillar p;
  final double h;
  const _PillarWidget({required this.p, required this.h});
  @override
  Widget build(BuildContext context) {
    return Stack(children: [
      // top
      Positioned(
        left: p.x, top: 0,
        child: Container(
          width: _MetisSizes.pillarW,
          height: p.gapY,
          color: const Color(0xFF616161),
        ),
      ),
      // bottom
      Positioned(
        left: p.x, top: p.gapY + p.gapH,
        child: Container(
          width: _MetisSizes.pillarW,
          height: h - (p.gapY + p.gapH),
          color: const Color(0xFF616161),
        ),
      ),
    ]);
  }
}

class _StarWidget extends StatelessWidget {
  const _StarWidget();
  @override
  Widget build(BuildContext context) {
    return Container(
      width: _MetisSizes.star, height: _MetisSizes.star,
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
      width: _MetisSizes.playerW,
      height: _MetisSizes.playerH,
      decoration: BoxDecoration(
        color: Colors.lightBlueAccent,
        borderRadius: BorderRadius.circular(6),
        boxShadow: const [BoxShadow(color: Colors.blueGrey, blurRadius: 4)],
      ),
    );
  }
}

class _Hud extends StatelessWidget {
  final int seconds, hits, maxHits, stars, targetStars;
  const _Hud({
    required this.seconds,
    required this.hits,
    required this.maxHits,
    required this.stars,
    required this.targetStars,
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
            const Icon(Icons.star, color: Colors.amberAccent, size: 16),
            const SizedBox(width: 4),
            Text('$stars / $targetStars'),
          ],
        ),
      ),
    );
  }
}

class _MetisSizes {
  static const double playerW = 48, playerH = 26;
  static const double pillarW = 40;
  static const double star = 18;
}
