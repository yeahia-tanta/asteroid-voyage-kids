import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart'; // ← مهم لـ PointerHoverEvent
import '../../../core/registry.dart';
import '../_router.dart';

/// Vesta mini-game: Catch glowing fragments, avoid dark rocks.
/// Controls: the paddle follows the mouse horizontally (no click needed).
/// Win if you collect [targetGems] before time runs out and stay within [maxHitsAllowed] hits.
class VestaGame extends StatefulWidget {
  final StageMeta stage;
  const VestaGame({super.key, required this.stage});

  @override
  State<VestaGame> createState() => _VestaGameState();
}

class _VestaGameState extends State<VestaGame> {
  // Game config
  static const int gameSeconds = 20;
  static const int targetGems = 8;
  static const int maxHitsAllowed = 2;

  static const double playerSize = 60;
  static const double objSize = 28;
  static const double fallSpeed = 4.5;
  static const int spawnEveryMs = 700;
  static const int tickMs = 16; // ~60 fps

  // State
  double _playerX = 100;
  double _w = 360, _h = 640;
  int _gems = 0;
  int _hits = 0;
  int _secondsLeft = gameSeconds;
  bool _running = false;

  final _rng = Random();
  Timer? _tick, _spawn, _second;
  final List<_Falling> _objs = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  @override
  void dispose() {
    _cancelAll();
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
    _gems = 0;
    _hits = 0;
    _secondsLeft = gameSeconds;
    _objs.clear();
    _running = true;

    _tick = Timer.periodic(const Duration(milliseconds: tickMs), (_) {
      if (!_running || !mounted) return;
      setState(() => _step());
    });

    _spawn = Timer.periodic(const Duration(milliseconds: spawnEveryMs), (_) {
      if (!_running || !mounted) return;
      _spawnObj();
    });

    _second = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!_running || !mounted) return;
      setState(() {
        _secondsLeft--;
        if (_secondsLeft <= 0) {
          _finish(success: _gems >= targetGems && _hits <= maxHitsAllowed);
        }
      });
    });
  }

  void _spawnObj() {
    final isGem = _rng.nextBool();
    final x = _rng.nextDouble() * (_w - objSize);
    _objs.add(_Falling(x, -objSize, isGem));
  }

  void _step() {
    // Move objects
    for (final o in _objs) {
      o.y += fallSpeed;
    }
    // Remove off-screen
    _objs.removeWhere((o) => o.y > _h + 40);

    // Collision
    final playerRect = Rect.fromLTWH(_playerX, _h - playerSize - 20, playerSize, playerSize);
    for (final o in _objs) {
      final r = Rect.fromLTWH(o.x, o.y, objSize, objSize);
      if (r.overlaps(playerRect)) {
        o.y = _h + 100; // consume
        if (o.isGem) {
          _gems++;
          if (_gems >= targetGems) {
            _finish(success: true);
            return;
          }
        } else {
          _hits++;
          if (_hits > maxHitsAllowed) {
            _finish(success: false);
            return;
          }
        }
      }
    }
  }

  void _finish({required bool success}) {
    if (!_running) return;
    _cancelAll();
    if (!mounted) return;

    final title = success ? 'Great job!' : 'Oops!';
    final msg = success
        ? 'You collected $_gems/$targetGems with $_hits/$maxHitsAllowed hits.'
        : 'Gems: $_gems/$targetGems, Hits: $_hits/$maxHitsAllowed. Try again!';

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(msg),
        actions: [
          if (!success)
            TextButton(
              onPressed: () {
                Navigator.of(ctx).pop();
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
                Navigator.of(ctx).pop();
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

  // Mouse follow: update paddle X with hover (no click needed)
  void _onMouseHover(PointerHoverEvent e) {
    setState(() {
      _playerX = (e.localPosition.dx - playerSize / 2).clamp(0, _w - playerSize);
    });
  }

  // Optional: also support finger drag on mobile
  void _onPanUpdate(DragUpdateDetails d) {
    setState(() {
      _playerX = (_playerX + d.delta.dx).clamp(0, _w - playerSize);
    });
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

          return MouseRegion(
            onHover: _onMouseHover, // ← يتحرك مع حركة الماوس
            child: GestureDetector(
              onPanUpdate: _onPanUpdate, // دعم للموبايل/التاتش
              behavior: HitTestBehavior.opaque,
              child: Stack(
                children: [
                  Container(color: Colors.black),

                  // falling objects
                  ..._objs.map((o) => Positioned(
                        left: o.x,
                        top: o.y,
                        child: o.isGem
                            ? const _Gem(size: objSize)
                            : const _Rock(size: objSize),
                      )),

                  // player
                  Positioned(
                    left: _playerX,
                    top: _h - playerSize - 20,
                    child: const _Player(),
                  ),

                  // HUD
                  Positioned(
                    left: 12,
                    top: 12,
                    child: DefaultTextStyle(
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                      child: Row(
                        children: [
                          const Icon(Icons.timer, size: 16, color: Colors.white),
                          const SizedBox(width: 4),
                          Text('$_secondsLeft s'),
                          const SizedBox(width: 12),
                          Text('Gems: $_gems/$targetGems'),
                          const SizedBox(width: 12),
                          Text('Hits: $_hits/$maxHitsAllowed'),
                        ],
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

class _Falling {
  double x, y;
  final bool isGem;
  _Falling(this.x, this.y, this.isGem);
}

class _Gem extends StatelessWidget {
  final double size;
  const _Gem({required this.size});
  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        color: Colors.yellow,
        shape: BoxShape.circle,
        boxShadow: [BoxShadow(color: Colors.orange, blurRadius: 6)],
      ),
    );
  }
}

class _Rock extends StatelessWidget {
  final double size;
  const _Rock({required this.size});
  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        color: Colors.grey,
        shape: BoxShape.circle,
      ),
    );
  }
}

class _Player extends StatelessWidget {
  const _Player();
  @override
  Widget build(BuildContext context) {
    return Container(
      width: _VestaSizes.player,
      height: _VestaSizes.player,
      decoration: BoxDecoration(
        color: Colors.lightGreenAccent,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [BoxShadow(color: Colors.black45, blurRadius: 4)],
      ),
    );
  }
}

class _VestaSizes {
  static const double player = 60;
}
