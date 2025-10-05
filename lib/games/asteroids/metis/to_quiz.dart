import 'package:flutter/material.dart';
import '../../../core/registry.dart';
import '../_router.dart';

class MetisToQuiz extends StatelessWidget {
  final StageMeta stage;
  const MetisToQuiz({super.key, required this.stage});

  @override
  Widget build(BuildContext context) {
    return ToQuizScreen(stage: stage);
  }
}
