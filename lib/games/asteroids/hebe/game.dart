import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/gestures.dart';
import '../../../core/registry.dart';
import '../_router.dart';

/// Hebe mini-game: Color Magnet
/// Move horizontally and collect crystals that match your current magnet color.
/// Toggle color with SPACE. Win if you collect [targetGood] within [gameSeconds] and keep hits <= [maxHits].
class HebeGame extends StatefulWidget {
  final StageMeta stage;
  const HebeGame({super.key, required this.stage});

  @override
  State<HebeGame> createState() => _HebeGameState();
}

class _HebeGameState extends State<HebeGame> {
  // Config
  static const int gameSeconds = 20;
  static const int targetGood = 8;
  static const int maxHits = 2;
  static const double playerW = 60, playerH = 22;
  static const double crystalSize = 22;
  static const double fallSpeed = 3.6;

  static const int tickMs = 16;
  static const int spawnEveryMs = 700;

  // State
  double _w = 360, _h = 640;
  double _playerX = 140;
  bool _blueMode = true; // true: blue, false: gold

  int _secondsLeft = gameSeconds;
  int _good = 0;
  int _hits = 0;
  bool _running = false;

  final _rng = Random();
  Timer? _tick, _spawn, _second;
  final List<_Crystal> _crystals = [];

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
    _playerX = _w / 2 - playerW / 2;
    _secondsLeft = gameSeconds;
    _good = 0;
    _hits = 0;
    _blueMode = true;
    _crystals.clear();
    _running = true;

    _tick = Timer.periodic(const Duration(milliseconds: tickMs), (_) {
      if (!_running || !mounted) return;
      setState(() => _step());
    });

    _spawn = Timer.periodic(const Duration(milliseconds: spawnEveryMs), (_) {
      if (!_running || !mounted) return;
      _spawnCrystal();
    });

    _second = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!_running || !mounted) return;
      setState(() {
        _secondsLeft--;
        if (_secondsLeft <= 0) {
          _finish(success: _good >= targetGood && _hits <= maxHits);
        }
      });
    });
  }

  void _spawnCrystal() {
    final isBlue = _rng.nextBool();
    final x = _rng.nextDouble() * (_w - crystalSize);
    _crystals.add(_Crystal(x: x, y: -crystalSize, blue: isBlue));
  }

  void _step() {
    for (final c in _crystals) {
      c.y += fallSpeed;
    }
    _crystals.removeWhere((c) => c.y > _h + 40);

    final playerRect = Rect.fromLTWH(_playerX, _h - playerH - 20, playerW, playerH);
    for (final c in _crystals) {
      final r = Rect.fromLTWH(c.x, c.y, crystalSize, crystalSize);
      if (r.overlaps(playerRect)) {
        c.y = _h + 200; // consume
        if (c.blue == _blueMode) {
          _good++;
          if (_good >= targetGood) {
            _finish(success: true);
            return;
          }
        } else {
          _hits++;
          if (_hits > maxHits) {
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

    final title = success ? 'Color Pro!' : 'Wrong Color!';
    final msg = success
        ? 'Good: $_good/$targetGood | Hits: $_hits/$maxHits'
        : 'Collect only matching color. Good: $_good.';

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

  // ---------- Controls ----------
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

  void _toggleColor() => setState(() => _blueMode = !_blueMode);

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    const step = 22.0;
    if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
      setState(() => _playerX = max(0, _playerX - step));
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
      setState(() => _playerX = min(_w - playerW, _playerX + step));
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.space) {
      _toggleColor();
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
                onTap: _toggleColor, // للموبايل: تيب يبدّل اللون
                child: Stack(
                  children: [
                    Container(color: Colors.black),

                    // crystals
                    ..._crystals.map((c) => Positioned(
                      left: c.x,
                      top: c.y,
                      child: _CrystalWidget(blue: c.blue),
                    )),

                    // player
                    Positioned(
                      left: _playerX,
                      top: _h - playerH - 20,
                      child: _Player(blue: _blueMode),
                    ),

                    // HUD
                    Positioned(
                      left: 12, top: 12,
                      child: _Hud(
                        seconds: _secondsLeft,
                        good: _good,
                        target: targetGood,
                        hits: _hits,
                        maxHits: maxHits,
                        blue: _blueMode,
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
                          'Mouse / ← → to move  |  SPACE to toggle color  |  Tap=toggle (mobile)',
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

class _Crystal {
  double x, y;
  final bool blue;
  _Crystal({required this.x, required this.y, required this.blue});
}

class _CrystalWidget extends StatelessWidget {
  final bool blue;
  const _CrystalWidget({required this.blue});
  @override
  Widget build(BuildContext context) {
    return Container(
      width: _HebeSizes.crystal,
      height: _HebeSizes.crystal,
      decoration: BoxDecoration(
        color: blue ? const Color(0xFF64B5F6) : const Color(0xFFFFF176),
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: blue ? const Color(0xFF42A5F5) : const Color(0xFFFFEE58),
            blurRadius: 6,
          ),
        ],
      ),
    );
  }
}

class _Player extends StatelessWidget {
  final bool blue;
  const _Player({required this.blue});
  @override
  Widget build(BuildContext context) {
    return Container(
      width: _HebeSizes.playerW,
      height: _HebeSizes.playerH,
      decoration: BoxDecoration(
        color: blue ? const Color(0xFF64B5F6) : const Color(0xFFFFF176),
        borderRadius: BorderRadius.circular(10),
        boxShadow: const [BoxShadow(color: Colors.black45, blurRadius: 4)],
      ),
      alignment: Alignment.center,
      child: Icon(
        blue ? Icons.flip_to_front : Icons.flip_to_back,
        color: Colors.black87,
        size: 18,
      ),
    );
  }
}

class _Hud extends StatelessWidget {
  final int seconds, good, target, hits, maxHits;
  final bool blue;
  const _Hud({
    required this.seconds,
    required this.good,
    required this.target,
    required this.hits,
    required this.maxHits,
    required this.blue,
  });
  @override
  Widget build(BuildContext context) {
    final color = blue ? const Color(0xFF64B5F6) : const Color(0xFFFFF176);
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
            Icon(Icons.color_lens, color: color, size: 16),
            const SizedBox(width: 4),
            Text(blue ? 'Blue' : 'Gold'),
            const SizedBox(width: 12),
            const Icon(Icons.check_circle, color: Colors.lightGreenAccent, size: 16),
            const SizedBox(width: 4),
            Text('$good / $target'),
            const SizedBox(width: 12),
            const Icon(Icons.favorite, color: Colors.redAccent, size: 16),
            const SizedBox(width: 4),
            Text('${max(0, maxHits - hits)} / $maxHits'),
          ],
        ),
      ),
    );
  }
}

class _HebeSizes {
  static const double playerW = 60, playerH = 22;
  static const double crystal = 22;
}
