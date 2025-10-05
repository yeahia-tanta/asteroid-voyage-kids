// lib/intro/animated_intro.dart
import 'dart:async';
import 'package:flutter/material.dart';

/// Cinematic intro: background slides with centered captions and a final CTA.
class AnimatedIntro extends StatefulWidget {
  final VoidCallback onFinish;

  const AnimatedIntro({super.key, required this.onFinish});

  @override
  State<AnimatedIntro> createState() => _AnimatedIntroState();
}

class _AnimatedIntroState extends State<AnimatedIntro> with TickerProviderStateMixin {
  static const _bgBase = 'assets/images/backgrounds';
  static const _durShort = Duration(milliseconds: 4000);
  static const _durNormal = Duration(milliseconds: 5500);

  final _scenes = <_Scene>[
    _Scene(
      bgPath: '$_bgBase/bg1.jpg',
      title: 'Asteroid Voyage Kids',
      duration: _durShort,
      titleEffect: _TitleEffect.zoom,
    ),
    _Scene(
      bgPath: '$_bgBase/bg2.jpg',
      title: 'Welcome to a playful journey among space rocks',
      duration: _durNormal,
      titleEffect: _TitleEffect.slideFromRight,
    ),
    _Scene(
      bgPath: '$_bgBase/bg3.jpg',
      title: 'We will explore famous asteroids in the main belt',
      duration: _durNormal,
      titleEffect: _TitleEffect.fadeUp,
    ),
    _Scene(
      bgPath: '$_bgBase/bg4.jpg',
      title: 'Play mini games and answer fun quizzes to unlock new stages',
      duration: _durNormal,
      titleEffect: _TitleEffect.pop,
    ),
    _Scene(
      bgPath: '$_bgBase/bg4.jpg',
      title: 'Ready to launch?',
      duration: Duration(milliseconds: 999999),
      titleEffect: _TitleEffect.pulse,
      showCta: true,
    ),
  ];

  int _index = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _scheduleNext();
  }

  void _scheduleNext() {
    _timer?.cancel();
    final d = _scenes[_index].duration;
    if (!_scenes[_index].showCta) {
      _timer = Timer(d, _next);
    }
  }

  void _next() {
    if (!mounted) return;
    if (_index < _scenes.length - 1) {
      setState(() => _index++);
      _scheduleNext();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _onTap() {
    if (_scenes[_index].showCta) return;
    _next();
  }

  @override
  Widget build(BuildContext context) {
    final scene = _scenes[_index];

    return GestureDetector(
      onTap: _onTap,
      child: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 800),
            child: _IntroBackground(key: ValueKey(scene.bgPath), imagePath: scene.bgPath),
          ),
          const _StarSprinkles(),
          _IntroCaption(key: ValueKey(_index), scene: scene, onFinish: widget.onFinish),
        ],
      ),
    );
  }
}

class _IntroBackground extends StatelessWidget {
  final String imagePath;
  const _IntroBackground({super.key, required this.imagePath});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(color: Colors.black),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(imagePath, fit: BoxFit.cover),
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withOpacity(.25),
                  Colors.transparent,
                  Colors.transparent,
                  Colors.black.withOpacity(.35),
                ],
                stops: const [0.0, 0.35, 0.65, 1.0],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _IntroCaption extends StatelessWidget {
  final _Scene scene;
  final VoidCallback onFinish;
  const _IntroCaption({super.key, required this.scene, required this.onFinish});

  @override
  Widget build(BuildContext context) {
    final titleStyle = TextStyle(
      color: Colors.white,
      fontWeight: FontWeight.w900,
      fontSize: 42, // 👈 حجم أكبر
      height: 1.15,
      letterSpacing: 0.5,
      shadows: const [Shadow(color: Colors.black87, blurRadius: 12)],
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: _AnimatedTitle(
            effect: scene.titleEffect,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(scene.title, textAlign: TextAlign.center, style: titleStyle),
                if (scene.showCta) ...[
                  const SizedBox(height: 28),
                  _LaunchButton(onFinish: onFinish),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LaunchButton extends StatefulWidget {
  final VoidCallback onFinish;
  const _LaunchButton({required this.onFinish});

  @override
  State<_LaunchButton> createState() => _LaunchButtonState();
}

class _LaunchButtonState extends State<_LaunchButton> with SingleTickerProviderStateMixin {
  late final AnimationController _ctl =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..repeat(reverse: true);
  late final Animation<double> _scale =
      Tween(begin: 0.97, end: 1.07).animate(CurvedAnimation(parent: _ctl, curve: Curves.easeInOut));

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _scale,
      child: ElevatedButton.icon(
        onPressed: widget.onFinish,
        icon: const Text('🚀', style: TextStyle(fontSize: 22)), // 👈 صاروخ أكبر
        label: const Text('Start the Journey',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)), // 👈 زر أكبر وواضح
        style: ElevatedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 16),
          backgroundColor: Colors.amberAccent.shade200,
          foregroundColor: Colors.black87,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }
}

// --- Animations --- //
enum _TitleEffect { zoom, slideFromRight, fadeUp, pop, pulse }

class _AnimatedTitle extends StatelessWidget {
  final Widget child;
  final _TitleEffect effect;
  const _AnimatedTitle({required this.child, required this.effect});

  @override
  Widget build(BuildContext context) {
    const dur = Duration(milliseconds: 800);
    switch (effect) {
      case _TitleEffect.zoom:
        return TweenAnimationBuilder<double>(
          tween: Tween(begin: .85, end: 1),
          duration: dur,
          curve: Curves.easeOutBack,
          builder: (_, v, c) => Transform.scale(scale: v, child: c),
          child: child,
        );
      case _TitleEffect.slideFromRight:
        return TweenAnimationBuilder<Offset>(
          tween: Tween(begin: const Offset(0.18, 0), end: Offset.zero),
          duration: dur,
          curve: Curves.easeOut,
          builder: (_, v, c) => FractionalTranslation(translation: v, child: c),
          child: child,
        );
      case _TitleEffect.fadeUp:
        return TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: dur,
          curve: Curves.easeOut,
          builder: (_, v, c) => Opacity(
            opacity: v,
            child: Transform.translate(offset: Offset(0, (1 - v) * 16), child: c),
          ),
          child: child,
        );
      case _TitleEffect.pop:
        return TweenAnimationBuilder<double>(
          tween: Tween(begin: .7, end: 1),
          duration: const Duration(milliseconds: 900),
          curve: Curves.elasticOut,
          builder: (_, v, c) => Transform.scale(scale: v, child: c),
          child: child,
        );
      case _TitleEffect.pulse:
        return TweenAnimationBuilder<double>(
          tween: Tween(begin: .94, end: 1),
          duration: const Duration(milliseconds: 900),
          curve: Curves.easeInOut,
          builder: (_, v, c) => Transform.scale(scale: v, child: c),
          child: child,
        );
    }
  }
}

// --- Stars overlay --- //
class _StarSprinkles extends StatefulWidget {
  const _StarSprinkles();

  @override
  State<_StarSprinkles> createState() => _StarSprinklesState();
}

class _StarSprinklesState extends State<_StarSprinkles> with SingleTickerProviderStateMixin {
  late final AnimationController _ctl =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 4000))..repeat();
  late final Animation<double> _anim =
      CurvedAnimation(parent: _ctl, curve: Curves.easeInOutSine);

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (_, __) {
        return CustomPaint(painter: _StarsPainter(_anim.value), willChange: true);
      },
    );
  }
}

class _StarsPainter extends CustomPainter {
  final double t;
  _StarsPainter(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.white.withOpacity(.9);
    final stars = <Offset>[
      Offset(size.width * .15, size.height * .20),
      Offset(size.width * .75, size.height * .25),
      Offset(size.width * .60, size.height * .55),
      Offset(size.width * .30, size.height * .70),
      Offset(size.width * .85, size.height * .82),
      Offset(size.width * .50, size.height * .12),
    ];
    for (var i = 0; i < stars.length; i++) {
      final base = stars[i];
      final dx = (i.isEven ? 1 : -1) * 0.8 * (t - 0.5);
      final dy = (i.isOdd ? 1 : -1) * 0.6 * (t - 0.5);
      final pos = base.translate(dx, dy);
      canvas.drawCircle(
        pos,
        i.isEven ? 1.6 : 1.2,
        paint..color = Colors.white.withOpacity(.6 + .4 * (0.5 + 0.5 * t)),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _StarsPainter oldDelegate) => oldDelegate.t != t;
}

class _Scene {
  final String bgPath;
  final String title;
  final Duration duration;
  final _TitleEffect titleEffect;
  final bool showCta;

  const _Scene({
    required this.bgPath,
    required this.title,
    required this.duration,
    required this.titleEffect,
    this.showCta = false,
  });
}
