import 'package:flutter/material.dart';
import '../../../core/registry.dart';
import '../_router.dart';
import 'game.dart';

class MetisIntro extends StatelessWidget {
  final StageMeta stage;
  const MetisIntro({super.key, required this.stage});

  static const _story =
      "Metis (9) is a main-belt asteroid. Navigate a debris corridor full of moving rock pillars. "
      "Slide your ship up and down to pass through safe gaps and collect glowing samples!";

  static const List<String> _hints = [
    "Stay near the center and make small adjustments.",
    "Look ahead: line up with the next gap early.",
    "Collect stars to finish faster!"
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
                style: t.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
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
                      Navigator.push(context, MaterialPageRoute(builder: (_) => MetisGame(stage: stage)));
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
