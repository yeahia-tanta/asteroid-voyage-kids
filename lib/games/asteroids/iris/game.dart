import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // for keyboard arrows
import '../../../core/registry.dart';
import '../_router.dart';

/// Iris mini-game: 3-lane runner.
/// Win if you survive [gameSeconds] with <= [maxHitsAllowed] hits
/// OR collect [targetOrbs] before time runs out.
class IrisGame extends StatefulWidget {
  final StageMeta stage;
  const IrisGame({super.key, required this.stage});

  @override
  State<IrisGame> createState() => _IrisGameState();
}

class _IrisGameState extends State<IrisGame> {
  // Config
  static const int gameSeconds = 18;
  static const int maxHitsAllowed = 2;
  static const int targetOrbs = 5;

  static const int lanes = 3; // 0,1,2  (left, center, right)
  static const double lanePadding = 24;
  static const double playerWidth = 56;
  static const double playerHeight = 24;

  static const double rockSize = 28;
  static const double orbSize = 22;

  static const double rockSpeed = 5.0;
  static const double orbSpeed = 4.0;

  static const int spawnEveryMs = 550;
  static const int tickMs = 16;

  // State
  int _lane = 1; // start center
  double _w = 360, _h = 640;
  int _hits = 0;
  int _orbs = 0;
  int _secondsLeft = gameSeconds;
  bool _running = false;

  final _rng = Random();
  Timer? _tick;
  Timer? _spawn;
  Timer? _second;

  final List<_Falling> _rocks = [];
  final List<_Falling> _orbsList = [];

  // Keyboard focus
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  @override
  void dispose() {
    _cancelAll();
    _focusNode.dispose();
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
    // Ensure we have keyboard focus on web
    _focusNode.requestFocus();

    _hits = 0;
    _orbs = 0;
    _secondsLeft = gameSeconds;
    _rocks.clear();
    _orbsList.clear();
    _running = true;

    _tick = Timer.periodic(const Duration(milliseconds: tickMs), (_) {
      if (!_running || !mounted) return;
      setState(() {
        _step();
      });
    });

    _spawn = Timer.periodic(const Duration(milliseconds: spawnEveryMs), (_) {
      if (!_running || !mounted) return;
      _spawnObjects();
    });

    _second = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!_running || !mounted) return;
      setState(() {
        _secondsLeft--;
        if (_secondsLeft <= 0) {
          _finish(success: _orbs >= targetOrbs || _hits <= maxHitsAllowed);
        }
      });
    });
  }

  void _finish({required bool success}) {
    if (!_running) return;
    _cancelAll();
    if (!mounted) return;

    final title = success ? 'Nice driving!' : 'Crash!';
    final msg = success
        ? 'Survived $gameSeconds s. Orbs: $_orbs/$targetOrbs. Hits: $_hits/$maxHitsAllowed.'
        : 'Orbs: $_orbs. Hits: $_hits (max $maxHitsAllowed). Try again!';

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

  void _step() {
    // Move rocks
    for (final r in _rocks) {
      r.y += rockSpeed;
    }
    // Move orbs
    for (final o in _orbsList) {
      o.y += orbSpeed;
    }

    // Remove off-screen
    _rocks.removeWhere((e) => e.y > _h + 40);
    _orbsList.removeWhere((e) => e.y > _h + 40);

    // Check collisions
    final playerRect = _playerRect();
    for (final r in _rocks) {
      if (_rectFor(r, rockSize).overlaps(playerRect)) {
        r.y = _h + 100; // consume
        _hits++;
        if (_hits > maxHitsAllowed) {
          _finish(success: false);
          return;
        }
      }
    }

    for (final o in _orbsList) {
      if (_rectFor(o, orbSize).overlaps(playerRect)) {
        o.y = _h + 100;
        _orbs++;
        if (_orbs >= targetOrbs) {
          _finish(success: true);
          return;
        }
      }
    }
  }

  void _spawnObjects() {
    // Always at least one rock
    _rocks.add(_Falling.lane(_rng.nextInt(lanes)));
    // 50% chance to spawn an orb (not in same lane sometimes)
    if (_rng.nextBool()) {
      int l = _rng.nextInt(lanes);
      if (_rocks.isNotEmpty && l == _rocks.last.lane) {
        l = (l + 1) % lanes;
      }
      _orbsList.add(_Falling.lane(l));
    }
  }

  // Lanes positions
  double _laneX(int laneIndex) {
    final available = _w - lanePadding * 2;
    final gap = available / lanes;
    // center in its cell
    final center = lanePadding + gap * laneIndex + gap / 2;
    return center - playerWidth / 2;
  }

  Rect _playerRect() {
    final x = _laneX(_lane);
    final y = _h - playerHeight - 28;
    return Rect.fromLTWH(x, y, playerWidth, playerHeight);
  }

  Rect _rectFor(_Falling f, double size) {
    final x = _laneX(f.lane) + (playerWidth - size) / 2;
    final y = f.y;
    return Rect.fromLTWH(x, y, size, size);
  }

  void _moveLeft() {
    setState(() => _lane = max(0, _lane - 1));
  }

  void _moveRight() {
    setState(() => _lane = min(lanes - 1, _lane + 1));
  }

  // --- Mouse & touch controls ---

  // Drag live update: move lane when drag delta passes threshold
  void _onHorizontalDragUpdate(DragUpdateDetails d) {
    const threshold = 6; // pixels per update to count as a lane change
    if (d.delta.dx <= -threshold) {
      _moveLeft();
    } else if (d.delta.dx >= threshold) {
      _moveRight();
    }
  }

  // Click-to-jump: go to the nearest lane under the click/tap
  void _onTapDown(TapDownDetails d) {
    final dx = d.localPosition.dx;
    final available = _w - lanePadding * 2;
    final gap = available / lanes;
    // Which lane center is nearest?
    int bestLane = 0;
    double bestDist = double.infinity;
    for (int i = 0; i < lanes; i++) {
      final center = lanePadding + gap * i + gap / 2;
      final dist = (dx - center).abs();
      if (dist < bestDist) {
        bestDist = dist;
        bestLane = i;
      }
    }
    setState(() => _lane = bestLane);
  }

  // Keyboard arrows (web): left/right arrows move lanes
  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
      _moveLeft();
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
      _moveRight();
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
            focusNode: _focusNode,
            onKeyEvent: _onKey,
            child: GestureDetector(
              onHorizontalDragUpdate: _onHorizontalDragUpdate, // live drag
              onTapDown: _onTapDown, // click to jump to lane
              behavior: HitTestBehavior.opaque,
              child: Stack(
                children: [
                  Container(color: Colors.black),

                  // Lanes (subtle guides)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: Row(
                        children: List.generate(
                          lanes,
                          (i) => Expanded(
                            child: Container(
                              decoration: BoxDecoration(
                                border: Border(
                                  left: BorderSide(
                                    color: Colors.white.withOpacity(.06),
                                    width: i == 0 ? 0 : 1,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Rocks
                  ..._rocks.map((r) {
                    final rect = _rectFor(r, rockSize);
                    return Positioned(
                      left: rect.left,
                      top: rect.top,
                      child: const _Rock(size: rockSize),
                    );
                  }),

                  // Orbs
                  ..._orbsList.map((o) {
                    final rect = _rectFor(o, orbSize);
                    return Positioned(
                      left: rect.left,
                      top: rect.top,
                      child: const _Orb(size: orbSize),
                    );
                  }),

                  // Player
                  Positioned.fromRect(
                    rect: _playerRect(),
                    child: const _Ship(),
                  ),

                  // HUD
                  Positioned(
                    left: 12,
                    top: 12,
                    child: _Hud(
                      seconds: _secondsLeft,
                      hits: _hits,
                      maxHits: maxHitsAllowed,
                      orbs: _orbs,
                      targetOrbs: targetOrbs,
                    ),
                  ),

                  // On-screen buttons (optional)
                  Positioned(
                    left: 12,
                    bottom: 12,
                    child: Row(
                      children: [
                        _Btn(icon: Icons.arrow_left, onTap: _moveLeft),
                        const SizedBox(width: 8),
                        _Btn(icon: Icons.arrow_right, onTap: _moveRight),
                      ],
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

class _Falling {
  final int lane;
  double y;
  _Falling.lane(this.lane) : y = -40;
}

class _Rock extends StatelessWidget {
  final double size;
  const _Rock({required this.size});
  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration:
          const BoxDecoration(color: Color(0xFFBDBDBD), shape: BoxShape.circle),
    );
  }
}

class _Orb extends StatelessWidget {
  final double size;
  const _Orb({required this.size});
  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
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
      width: _IrisGameSizes.playerW,
      height: _IrisGameSizes.playerH,
      decoration: BoxDecoration(
        color: Colors.lightBlueAccent,
        borderRadius: BorderRadius.circular(6),
        boxShadow: const [BoxShadow(color: Colors.blueGrey, blurRadius: 4)],
      ),
    );
  }
}

// simple holder for sizes used by _Ship (avoid duplication)
class _IrisGameSizes {
  static const double playerW = 56;
  static const double playerH = 24;
}

class _Hud extends StatelessWidget {
  final int seconds, hits, maxHits, orbs, targetOrbs;
  const _Hud({
    required this.seconds,
    required this.hits,
    required this.maxHits,
    required this.orbs,
    required this.targetOrbs,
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
        style:
            const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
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
            const Icon(Icons.bubble_chart, color: Colors.cyanAccent, size: 16),
            const SizedBox(width: 4),
            Text('$orbs / $targetOrbs'),
          ],
        ),
      ),
    );
  }
}

class _Btn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _Btn({required this.icon, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(.15),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.white24),
        ),
        child: Icon(icon, color: Colors.white),
      ),
    );
  }
}
