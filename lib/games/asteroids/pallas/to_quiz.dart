import 'package:flutter/material.dart';
import '../../../core/registry.dart';
import '../_router.dart';

class PallasToQuiz extends StatelessWidget {
  final StageMeta stage;
  const PallasToQuiz({super.key, required this.stage});

  @override
  Widget build(BuildContext context) {
    return ToQuizScreen(stage: stage);
  }
}
