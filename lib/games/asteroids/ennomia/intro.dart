import 'package:flutter/material.dart';
import '../../../core/registry.dart';
import '../_router.dart';
import 'game.dart';

class EunomiaIntro extends StatelessWidget {
  final StageMeta stage;
  const EunomiaIntro({super.key, required this.stage});

  static const _story =
      "Eunomia (15) is a large S-type asteroid in the main belt. "
      "Your mission: perform a gentle landing on a small research pad despite low gravity.";

  static const List<String> _hints = [
    "S-type asteroids are mostly rocky and metallic.",
    "Use short thrusts; constant thrust wastes fuel fast.",
    "Safe landing needs low vertical speed and near-center alignment."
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
            Text(stage.title, style: t.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blueGrey.withOpacity(.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.blueGrey.withOpacity(.2)),
              ),
              child: Text(_story, style: t.textTheme.bodyLarge),
            ),
            const SizedBox(height: 16),
            Align(alignment: Alignment.centerLeft, child: Text('Quick Hints', style: t.textTheme.titleMedium)),
            const SizedBox(height: 8),
            ..._hints.map((h) => _Hint(text: h)),
            const Spacer(),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    child: const Text('Back'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.push(context, MaterialPageRoute(builder: (_) => EunomiaGame(stage: stage)));
                    },
                    child: const Text('Start Game'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Hint extends StatelessWidget {
  final String text;
  const _Hint({required this.text});
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.amber.withOpacity(.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.amber.withOpacity(.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.lightbulb, size: 18, color: Colors.amber),
          const SizedBox(width: 8),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}
