import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import '../../../core/registry.dart';
import '../_router.dart';

/// Juno mini-game: simple dodge the falling asteroids.
/// Player must survive 15 seconds without collisions.
class JunoGame extends StatefulWidget {
  final StageMeta stage;
  const JunoGame({super.key, required this.stage});

  @override
  State<JunoGame> createState() => _JunoGameState();
}

class _JunoGameState extends State<JunoGame> {
  static const int gameSeconds = 15;
  static const double playerSize = 50;
  static const double asteroidSize = 32;
  static const double asteroidSpeed = 4.0;

  double _playerX = 0.0; // center
  double _screenW = 300, _screenH = 600;

  int _secondsLeft = gameSeconds;
  bool _running = false;
  int _hits = 0;

  final _rng = Random();
  Timer? _tick;
  Timer? _spawn;
  Timer? _second;

  final List<_Asteroid> _asteroids = [];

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
    _playerX = 0;
    _secondsLeft = gameSeconds;
    _hits = 0;
    _asteroids.clear();
    _running = true;

    _tick = Timer.periodic(const Duration(milliseconds: 16), (_) {
      if (!_running || !mounted) return;
      setState(() => _step());
    });

    _spawn = Timer.periodic(const Duration(milliseconds: 700), (_) {
      if (!_running || !mounted) return;
      _spawnAsteroid();
    });

    _second = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!_running || !mounted) return;
      setState(() {
        _secondsLeft--;
        if (_secondsLeft <= 0) {
          _finish(success: _hits == 0);
        }
      });
    });
  }

  void _step() {
    for (final a in _asteroids) {
      a.y += asteroidSpeed;
    }
    _asteroids.removeWhere((a) => a.y > _screenH + 50);

    // collision
    final playerRect = Rect.fromLTWH(
      _screenW / 2 + _playerX - playerSize / 2,
      _screenH - playerSize - 20,
      playerSize,
      playerSize,
    );
    for (final a in _asteroids) {
      final r = Rect.fromLTWH(a.x, a.y, asteroidSize, asteroidSize);
      if (r.overlaps(playerRect)) {
        _hits++;
        a.y = _screenH + 100; // consume
        if (_hits > 0) {
          _finish(success: false);
          return;
        }
      }
    }
  }

  void _spawnAsteroid() {
    final x = _rng.nextDouble() * (_screenW - asteroidSize);
    _asteroids.add(_Asteroid(x, -asteroidSize));
  }

  void _finish({required bool success}) {
    if (!_running) return;
    _cancelAll();
    if (!mounted) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dctx) => AlertDialog(
        title: Text(success ? 'Success!' : 'Game Over'),
        content: Text(success
            ? 'You survived without hits.'
            : 'You got hit! Try again.'),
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
                    MaterialPageRoute(
                        builder: (_) => ToQuizScreen(stage: widget.stage)),
                  );
                });
              },
              child: const Text('Continue'),
            ),
        ],
      ),
    );
  }

  void _moveLeft() {
    setState(() {
      _playerX -= 30;
      _playerX = _playerX.clamp(-_screenW / 2 + playerSize / 2,
          _screenW / 2 - playerSize / 2);
    });
  }

  void _moveRight() {
    setState(() {
      _playerX += 30;
      _playerX = _playerX.clamp(-_screenW / 2 + playerSize / 2,
          _screenW / 2 - playerSize / 2);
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
          _screenW = cons.maxWidth;
          _screenH = cons.maxHeight;

          return Stack(
            children: [
              Container(color: Colors.black),

              // asteroids
              ..._asteroids.map((a) => Positioned(
                    left: a.x,
                    top: a.y,
                    child: const _AsteroidWidget(),
                  )),

              // player
              Positioned(
                left: _screenW / 2 + _playerX - playerSize / 2,
                top: _screenH - playerSize - 20,
                child: const _Player(),
              ),

              // HUD
              Positioned(
                left: 12,
                top: 12,
                child: DefaultTextStyle(
                  style: const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold),
                  child: Row(
                    children: [
                      const Icon(Icons.timer, color: Colors.white, size: 16),
                      const SizedBox(width: 4),
                      Text('$_secondsLeft s'),
                    ],
                  ),
                ),
              ),

              // Controls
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
          );
        },
      ),
    );
  }
}

class _Asteroid {
  double x, y;
  _Asteroid(this.x, this.y);
}

class _AsteroidWidget extends StatelessWidget {
  const _AsteroidWidget();
  @override
  Widget build(BuildContext context) {
    return Container(
      width: _JunoSizes.asteroid,
      height: _JunoSizes.asteroid,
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
      width: _JunoSizes.player,
      height: _JunoSizes.player,
      decoration: BoxDecoration(
        color: Colors.lightGreenAccent,
        borderRadius: BorderRadius.circular(8),
        boxShadow: const [BoxShadow(color: Colors.black45, blurRadius: 4)],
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

class _JunoSizes {
  static const double player = 50;
  static const double asteroid = 32;
}
