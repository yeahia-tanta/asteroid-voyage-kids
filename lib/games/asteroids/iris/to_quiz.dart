import 'package:flutter/material.dart';
import '../../../core/registry.dart';
import '../_router.dart';

class IrisToQuiz extends StatelessWidget {
  final StageMeta stage;
  const IrisToQuiz({super.key, required this.stage});

  @override
  Widget build(BuildContext context) {
    // Use the shared ToQuiz screen from _router
    return ToQuizScreen(stage: stage);
  }
}
