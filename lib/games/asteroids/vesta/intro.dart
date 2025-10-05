import 'package:flutter/material.dart';
import '../../../core/registry.dart';
import '../_router.dart';
import 'game.dart';

class VestaIntro extends StatelessWidget {
  final StageMeta stage;
  const VestaIntro({super.key, required this.stage});

  static const _story =
      "Vesta is the second-largest body in the asteroid belt. "
      "Your mission: collect glowing fragments while dodging dark rocks!";

  static const List<String> _hints = [
    "Vesta has a differentiated core, mantle, and crust (like a small planet).",
    "It's one of the brightest asteroids visible from Earth.",
    "Studying Vesta helps scientists understand planetary formation."
  ];

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text('Intro - ${stage.title}')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(stage.title,
                style: t.textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blueGrey.withOpacity(.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(_story, style: t.textTheme.bodyLarge),
            ),
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerLeft,
              child: Text('Quick Hints', style: t.textTheme.titleMedium),
            ),
            const SizedBox(height: 8),
            ..._hints.map((h) => _HintTile(text: h)),
            const Spacer(),
            ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => VestaGame(stage: stage)),
                );
              },
              child: const Text('Start Game'),
            )
          ],
        ),
      ),
    );
  }
}

class _HintTile extends StatelessWidget {
  final String text;
  const _HintTile({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.amber.withOpacity(.08),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          const Icon(Icons.lightbulb, color: Colors.amber, size: 18),
          const SizedBox(width: 8),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}

