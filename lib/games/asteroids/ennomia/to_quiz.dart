import 'package:flutter/material.dart';
import '../../../core/registry.dart';
import '../_router.dart';

class EnnomiaToQuiz extends StatelessWidget {
  final StageMeta stage;
  const EnnomiaToQuiz({super.key, required this.stage});

  @override
  Widget build(BuildContext context) {
    return ToQuizScreen(stage: stage);
  }
}
