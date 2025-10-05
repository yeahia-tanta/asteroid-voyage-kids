import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/registry.dart';
import '../_router.dart';

/// Pallas mini-game: Shield Timing
/// Survive [gameSeconds] with <= [maxHits] hits OR block [targetBlocks] waves.
class PallasGame extends StatefulWidget {
  final StageMeta stage;
  const PallasGame({super.key, required this.stage});

  @override
  State<PallasGame> createState() => _PallasGameState();
}

class _PallasGameState extends State<PallasGame> {
  // Config
  static const int gameSeconds = 16;
  static const int maxHits = 2;
  static const int targetBlocks = 10;

  static const double playerSize = 48;
  static const double shieldRadius = 36;
  static const double meteorSize = 18;

  static const int tickMs = 16;
  static const int spawnEveryMs = 600;
  static const double meteorSpeed = 4.2;

  bool _running = false;
  int _secondsLeft = gameSeconds;
  int _hits = 0;
  int _blocks = 0;

  double _w = 360, _h = 640;
  final _rng = Random();
  Timer? _tick, _spawn, _second;

  bool _shield = false; // ON/OFF
  final List<_Meteor> _meteors = [];

  // Keyboard focus for Space toggle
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
    _secondsLeft = gameSeconds;
    _hits = 0;
    _blocks = 0;
    _meteors.clear();
    _running = true;

    _tick = Timer.periodic(const Duration(milliseconds: tickMs), (_) {
      if (!_running || !mounted) return;
      setState(() => _step());
    });
    _spawn = Timer.periodic(const Duration(milliseconds: spawnEveryMs), (_) {
      if (!_running || !mounted) return;
      _spawnMeteor();
    });
    _second = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!_running || !mounted) return;
      setState(() {
        _secondsLeft--;
        if (_secondsLeft <= 0) {
          _finish(success: _blocks >= targetBlocks || _hits <= maxHits);
        }
      });
    });
  }

  void _spawnMeteor() {
    // Spawn from random side heading to player center
    final side = _rng.nextInt(4); // 0 top,1 right,2 bottom,3 left
    double x, y, vx, vy;
    switch (side) {
      case 0: // top
        x = _rng.nextDouble() * _w;
        y = -meteorSize;
        vx = (_w / 2 - x) / 90;
        vy = meteorSpeed;
        break;
      case 1: // right
        x = _w + meteorSize;
        y = _rng.nextDouble() * _h;
        vx = -meteorSpeed;
        vy = (_h - playerSize - 20 - y) / 90;
        break;
      case 2: // bottom
        x = _rng.nextDouble() * _w;
        y = _h + meteorSize;
        vx = (_w / 2 - x) / 90;
        vy = -meteorSpeed;
        break;
      default: // left
        x = -meteorSize;
        y = _rng.nextDouble() * _h;
        vx = meteorSpeed;
        vy = (_h - playerSize - 20 - y) / 90;
    }
    _meteors.add(_Meteor(x: x, y: y, vx: vx, vy: vy));
  }

  void _step() {
    // Move meteors
    for (final m in _meteors) {
      m.x += m.vx;
      m.y += m.vy;
    }
    _meteors.removeWhere((m) => m.x < -60 || m.x > _w + 60 || m.y < -60 || m.y > _h + 60);

    // Check collisions vs player (centered at bottom)
    final playerRect = Rect.fromLTWH(_w / 2 - playerSize / 2, _h - playerSize - 20, playerSize, playerSize);
    for (final m in _meteors) {
      final r = Rect.fromLTWH(m.x, m.y, meteorSize, meteorSize);

      // If shield ON and meteor touches shield circle => block
      if (_shield) {
        final shieldCenter = Offset(_w / 2, _h - playerSize - 20 + playerSize / 2);
        final meteorCenter = Offset(m.x + meteorSize / 2, m.y + meteorSize / 2);
        final dist = (shieldCenter - meteorCenter).distance;
        if (dist <= shieldRadius + meteorSize / 2) {
          m.y = _h + 200; // consume
          _blocks++;
          if (_blocks >= targetBlocks) {
            _finish(success: true);
            return;
          }
          continue; // already handled
        }
      }

      // If shield OFF and meteor hits player => hit
      if (r.overlaps(playerRect) && !_shield) {
        m.y = _h + 200;
        _hits++;
        if (_hits > maxHits) {
          _finish(success: false);
          return;
        }
      }
    }
  }

  void _finish({required bool success}) {
    if (!_running) return;
    _cancelAll();
    if (!mounted) return;

    final title = success ? 'Shield Master!' : 'Shield Failed';
    final msg = success
        ? 'Blocks: $_blocks/$targetBlocks, Hits: $_hits/$maxHits'
        : 'Blocks: $_blocks, Hits: $_hits (max $maxHits). Try again!';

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

  // Toggle shield: Space or mouse click
  void _toggleShield() {
    setState(() => _shield = !_shield);
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    if (event.logicalKey == LogicalKeyboardKey.space) {
      _toggleShield();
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
            child: GestureDetector(
              // Click anywhere toggles shield
              onTap: _toggleShield,
              behavior: HitTestBehavior.opaque,
              child: Stack(
                children: [
                  Container(color: Colors.black),

                  // Meteors
                  ..._meteors.map((m) => Positioned(
                        left: m.x,
                        top: m.y,
                        child: const _MeteorWidget(size: meteorSize),
                      )),

                  // Player
                  Positioned(
                    left: _w / 2 - playerSize / 2,
                    top: _h - playerSize - 20,
                    child: _Player(shieldOn: _shield),
                  ),

                  // HUD
                  Positioned(
                    left: 12, top: 12,
                    child: _Hud(
                      seconds: _secondsLeft,
                      hits: _hits,
                      maxHits: maxHits,
                      blocks: _blocks,
                      target: targetBlocks,
                      shieldOn: _shield,
                    ),
                  ),

                  // Hint chip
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
                        'Click or press SPACE to toggle shield',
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

class _Meteor {
  double x, y, vx, vy;
  _Meteor({required this.x, required this.y, required this.vx, required this.vy});
}

class _MeteorWidget extends StatelessWidget {
  final double size;
  const _MeteorWidget({required this.size});
  @override
  Widget build(BuildContext context) {
    return Container(
      width: size, height: size,
      decoration: const BoxDecoration(
        color: Color(0xFFBDBDBD),
        shape: BoxShape.circle,
      ),
    );
  }
}

class _Player extends StatelessWidget {
  final bool shieldOn;
  const _Player({required this.shieldOn});
  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        // ship
        Container(
          width: _PallasSizes.player,
          height: _PallasSizes.player,
          decoration: BoxDecoration(
            color: Colors.lightBlueAccent,
            borderRadius: BorderRadius.circular(8),
            boxShadow: const [BoxShadow(color: Colors.blueGrey, blurRadius: 4)],
          ),
        ),
        // shield ring
        AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          width: shieldOn ? _PallasSizes.shield * 2 : 0,
          height: shieldOn ? _PallasSizes.shield * 2 : 0,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: shieldOn ? Colors.cyanAccent : Colors.transparent,
              width: 2,
            ),
            boxShadow: shieldOn
                ? const [BoxShadow(color: Colors.cyan, blurRadius: 8)]
                : const [],
          ),
        ),
      ],
    );
  }
}

class _Hud extends StatelessWidget {
  final int seconds, hits, maxHits, blocks, target;
  final bool shieldOn;
  const _Hud({
    required this.seconds,
    required this.hits,
    required this.maxHits,
    required this.blocks,
    required this.target,
    required this.shieldOn,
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
            const Icon(Icons.shield, color: Colors.cyanAccent, size: 16),
            const SizedBox(width: 4),
            Text('$blocks / $target'),
            const SizedBox(width: 12),
            Icon(
              shieldOn ? Icons.toggle_on : Icons.toggle_off,
              color: Colors.white,
              size: 20,
            )
          ],
        ),
      ),
    );
  }
}

class _PallasSizes {
  static const double player = 48;
  static const double shield = 36;
}
