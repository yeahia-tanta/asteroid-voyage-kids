import 'package:flutter/material.dart';
import '../../../core/registry.dart';
import '../_router.dart';

class junoToQuiz extends StatelessWidget {
  final StageMeta stage;
  const junoToQuiz({super.key, required this.stage});

  @override
  Widget build(BuildContext context) {
    // äÓÊÎÏã ÔÇÔÉ ÇáÇäÊŞÇá ÇáÚÇãÉ ToQuizScreen ãä _router
    return ToQuizScreen(stage: stage);
  }
}
