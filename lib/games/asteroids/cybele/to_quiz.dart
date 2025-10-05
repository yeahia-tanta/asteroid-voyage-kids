import 'package:flutter/material.dart';
import '../../../core/registry.dart';
import '../_router.dart';

class CybeleToQuiz extends StatelessWidget {
  final StageMeta stage;
  const CybeleToQuiz({super.key, required this.stage});

  @override
  Widget build(BuildContext context) {
    return ToQuizScreen(stage: stage);
  }
}
