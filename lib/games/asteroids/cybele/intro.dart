import 'package:flutter/material.dart';
import '../../../core/registry.dart';
import '../_router.dart';
import 'game.dart';

class CybeleIntro extends StatelessWidget {
  final StageMeta stage;
  const CybeleIntro({super.key, required this.stage});

  static const _story =
      "65 Cybele is a large outer-belt asteroid. Weak gravity pockets and dust rings make navigation tricky. "
      "Steer carefully, avoid gravity wells, and collect glowing crystals!";

  static const List<String> _hints = [
    "Stay away from the center of the gravity wells; the pull gets stronger near the core.",
    "Short movements and planning beat frantic zig-zagging.",
    "Crystals speed up your progress — collect them when it's safe."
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
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blueGrey.withOpacity(.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.blueGrey.withOpacity(.2)),
              ),
              child: Text(_story, style: t.textTheme.bodyLarge),
            ),
            const SizedBox(height: 16),
            Align(alignment: Alignment.centerLeft,
              child: Text('Quick Hints', style: t.textTheme.titleMedium)),
            const SizedBox(height: 8),
            ..._hints.map((h) => _HintTile(text: h)),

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
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => CybeleGame(stage: stage)),
                      );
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

class _HintTile extends StatelessWidget {
  final String text;
  const _HintTile({required this.text});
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
