// lib/intro/app_intro.dart
import 'package:flutter/material.dart';
import 'animated_intro.dart';

/// Simple wrapper that hosts the cinematic intro and forwards onFinish.
class AppIntro extends StatelessWidget {
  final VoidCallback onFinish;
  const AppIntro({super.key, required this.onFinish});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedIntro(onFinish: onFinish),
    );
  }
}
