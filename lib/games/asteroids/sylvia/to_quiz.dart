import 'package:flutter/material.dart';
import '../../../core/registry.dart';
import '../_router.dart';

class SylviaToQuiz extends StatelessWidget {
  final StageMeta stage;
  const SylviaToQuiz({super.key, required this.stage});

  @override
  Widget build(BuildContext context) {
    return ToQuizScreen(stage: stage);
  }
}
