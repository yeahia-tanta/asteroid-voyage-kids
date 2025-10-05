// lib/games/asteroids/_router.dart
import 'dart:math';
import 'package:flutter/material.dart';

import '../../core/registry.dart';
import '../../quiz/quiz_page.dart';

// ====== IMPORT intros & games per asteroid ======
import 'juno/intro.dart' as juno_intro;
import 'juno/game.dart' as juno_game;

import 'sylvia/intro.dart' as sylvia_intro;
import 'sylvia/game.dart' as sylvia_game;

import 'metis/intro.dart' as metis_intro;
import 'metis/game.dart' as metis_game;

import 'cybele/intro.dart' as cybele_intro;
import 'cybele/game.dart' as cybele_game;

import 'hebe/intro.dart' as hebe_intro;
import 'hebe/game.dart' as hebe_game;

import 'iris/intro.dart' as iris_intro;   // لو ماعندكش intro لـ iris، احذف السطر ده
import 'iris/game.dart' as iris_game;

import 'vesta/intro.dart' as vesta_intro; // لو ماعندكش intro لـ vesta، احذف السطر ده
import 'vesta/game.dart' as vesta_game;

import 'pallas/intro.dart' as pallas_intro; // لو ماعندكش intro لـ pallas، احذف السطر ده
import 'pallas/game.dart' as pallas_game;

import 'ennomia/intro.dart' as ennomia_intro; // اسم المجلد عندك "ennomia" والـ Game اسمها EunomiaGame
import 'ennomia/game.dart' as ennomia_game;

// ====== PUBLIC API (top-level functions) ======

/// افتح شاشة الـ Intro للـ stage المعطى.
void showIntro(BuildContext context, StageMeta stage) {
  Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => _introFor(stage)),
  );
}

/// افتح شاشة الـ Game مباشرة.
void showGame(BuildContext context, StageMeta stage) {
  Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => _gameFor(stage)),
  );
}

/// (اختياري) طبقة توافق مع النداءات القديمة: StageRouter.showIntro(...)
class StageRouter {
  static void showIntro(BuildContext context, StageMeta stage) => showIntro(context, stage);
  static void showGame(BuildContext context, StageMeta stage) => showGame(context, stage);
}

// ====== Resolution helpers ======

Widget _introFor(StageMeta stage) {
  switch (stage.id.toLowerCase()) {
    case 'juno':
      return juno_intro.JunoIntro(stage: stage);
    case 'sylvia':
      return sylvia_intro.SylviaIntro(stage: stage);
    case 'metis':
      return metis_intro.MetisIntro(stage: stage);
    case 'cybele':
      return cybele_intro.CybeleIntro(stage: stage);
    case 'hebe':
      return hebe_intro.HebeIntro(stage: stage);
    case 'iris':
      return iris_intro.IrisIntro(stage: stage); // لو مش عندك، اعمل Intro بسيط أو احذف
    case 'vesta':
      return vesta_intro.VestaIntro(stage: stage); // لو مش عندك، احذف الاستيراد والسطر
    case 'pallas':
      return pallas_intro.PallasIntro(stage: stage); // لو مش عندك، احذف
    case 'ennomia':
    case 'eunomia':
      return ennomia_intro.EunomiaIntro(stage: stage); // Intro بسيط؛ لو مش متوفر اعمل واحد أو بدّل بفراغ
    default:
      return _GenericIntro(stage: stage);
  }
}

Widget _gameFor(StageMeta stage) {
  switch (stage.id.toLowerCase()) {
    case 'juno':
      return juno_game.JunoGame(stage: stage);
    case 'sylvia':
      return sylvia_game.SylviaGame(stage: stage);
    case 'metis':
      return metis_game.MetisGame(stage: stage);
    case 'cybele':
      return cybele_game.CybeleGame(stage: stage);
    case 'hebe':
      return hebe_game.HebeGame(stage: stage);
    case 'iris':
      return iris_game.IrisGame(stage: stage);
    case 'vesta':
      return vesta_game.VestaGame(stage: stage);
    case 'pallas':
      return pallas_game.PallasGame(stage: stage);
    case 'ennomia':
    case 'eunomia':
      return ennomia_game.EunomiaGame(stage: stage);
    default:
      return _GenericGame(stage: stage);
  }
}

// ====== ToQuizScreen (enhanced) ======

class ToQuizScreen extends StatefulWidget {
  final StageMeta stage;
  const ToQuizScreen({super.key, required this.stage});

  @override
  State<ToQuizScreen> createState() => _ToQuizScreenState();
}

class _ToQuizScreenState extends State<ToQuizScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final List<_StarSeed> _stars;
  final _rng = Random();

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))
      ..forward();

    _stars = List.generate(26, (i) {
      final dx = _rng.nextDouble();
      final baseDy = 0.55 + _rng.nextDouble() * 0.25;
      final drift = (_rng.nextDouble() - 0.5) * 0.2;
      final size = 10.0 + _rng.nextDouble() * 18.0;
      final delay = _rng.nextDouble() * 0.25;
      return _StarSeed(
        x: dx, y: baseDy, drift: drift, size: size, delay: delay,
        spin: (_rng.nextBool() ? 1 : -1) * (0.6 + _rng.nextDouble() * 0.8),
      );
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _goToQuiz() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => QuizPage(stage: widget.stage)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Positioned.fill(child: CustomPaint(painter: _SkyPainter())),
          Center(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(.06),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white24),
                    boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 10)],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('Great job, explorer!',
                          style: t.textTheme.headlineSmall?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          )),
                      const SizedBox(height: 8),
                      Text(
                        'You completed the mini-game for ${widget.stage.title}. Ready for a quick quiz?',
                        textAlign: TextAlign.center,
                        style: t.textTheme.bodyLarge?.copyWith(color: Colors.white70),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => Navigator.of(context).maybePop(),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.white70,
                                side: const BorderSide(color: Colors.white30),
                              ),
                              child: const Text('Back'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: _goToQuiz,
                              icon: const Icon(Icons.rocket_launch),
                              label: const Text('Start Quiz'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.lightBlueAccent,
                                foregroundColor: Colors.black,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _ctrl,
                builder: (_, __) {
                  return CustomPaint(
                    painter: _StarburstPainter(progress: _ctrl.value, stars: _stars),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StarSeed {
  final double x, y, drift, size, delay, spin;
  const _StarSeed({
    required this.x, required this.y, required this.drift,
    required this.size, required this.delay, required this.spin,
  });
}

class _StarburstPainter extends CustomPainter {
  final double progress; // 0..1
  final List<_StarSeed> stars;
  _StarburstPainter({required this.progress, required this.stars});

  @override
  void paint(Canvas c, Size s) {
    final paint = Paint()..color = const Color(0xFFFFF59D);
    for (final st in stars) {
      final p = ((progress - st.delay) / (1 - st.delay)).clamp(0.0, 1.0);
      if (p <= 0) continue;
      final x = st.x * s.width + st.drift * s.width * p;
      final y = st.y * s.height - 120 * p;
      final alpha = (255 * (1.0 - p)).clamp(0, 255).toInt();
      paint.color = const Color(0xFFFFF59D).withAlpha(alpha);
      final sz = st.size * (1 + 0.4 * p);
      _drawStar(c, Offset(x, y), sz, paint, rotation: st.spin * p);
    }
  }

  void _drawStar(Canvas c, Offset center, double size, Paint p, {double rotation = 0}) {
    final path = Path();
    const n = 5;
    final rOuter = size / 2, rInner = rOuter * .45;
    for (int i = 0; i < n * 2; i++) {
      final ang = rotation + (pi * i / n);
      final r = i.isEven ? rOuter : rInner;
      final pt = Offset(center.dx + r * cos(ang), center.dy + r * sin(ang));
      if (i == 0) path.moveTo(pt.dx, pt.dy); else path.lineTo(pt.dx, pt.dy);
    }
    path.close();
    c.drawPath(path, p);
  }

  @override
  bool shouldRepaint(covariant _StarburstPainter old) =>
      old.progress != progress || old.stars != stars;
}

class _SkyPainter extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    c.drawRect(Offset.zero & s, Paint()..color = Colors.black);
    final dot = Paint()..color = Colors.white12;
    final rnd = Random(42);
    for (int i = 0; i < 120; i++) {
      c.drawCircle(
        Offset(rnd.nextDouble() * s.width, rnd.nextDouble() * s.height),
        rnd.nextDouble() * 1.2 + .4,
        dot,
      );
    }
  }
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ====== Generic fallback screens ======

class _GenericIntro extends StatelessWidget {
  final StageMeta stage;
  const _GenericIntro({required this.stage});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Intro - ${stage.title}')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('No custom intro for "${stage.id}".',
                  style: const TextStyle(fontSize: 18)),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () => showGame(context, stage),
                child: const Text('Start Game'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GenericGame extends StatelessWidget {
  final StageMeta stage;
  const _GenericGame({required this.stage});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Game - ${stage.title}')),
      body: Center(
        child: Text('No game implemented yet for "${stage.id}".'),
      ),
    );
  }
}
