import 'package:flutter/material.dart';
import '../../../core/registry.dart';
import '../_router.dart';

class VestaToQuiz extends StatelessWidget {
  final StageMeta stage;
  const VestaToQuiz({super.key, required this.stage});

  @override
  Widget build(BuildContext context) {
    return ToQuizScreen(stage: stage);
  }
}

