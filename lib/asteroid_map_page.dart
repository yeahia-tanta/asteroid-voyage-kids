// lib/asteroid_map_page.dart
import 'package:flutter/material.dart';
import 'core/registry.dart';
import 'games/asteroids/_router.dart' as stage_router;

// prefixed to avoid conflicts
import 'core/app_config.dart' as appcfg;

// RouteObserver to auto-refresh on return from game/quiz
import 'core/navigation_observer.dart';

// NEW: circular orbital layout
import 'widgets/orbital_map.dart';

class AsteroidMapPage extends StatefulWidget {
  const AsteroidMapPage({super.key});

  @override
  State<AsteroidMapPage> createState() => _AsteroidMapPageState();
}

class _AsteroidMapPageState extends State<AsteroidMapPage> with RouteAware {
  late Future<_MapData> _loadFuture;

  @override
  void initState() {
    super.initState();
    _loadFuture = _loadAll();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is PageRoute) {
      routeObserver.subscribe(this, route);
    }
  }

  @override
  void dispose() {
    routeObserver.unsubscribe(this);
    super.dispose();
  }

  @override
  void didPopNext() {
    _refresh(); // refresh when returning from intro/game/quiz
  }

  Future<_MapData> _loadAll() async {
    await Registry.bootstrap(context);
    final reg = Registry.I;

    final stages = reg.stages;
    final badges = await reg.allBadges();

    final progress = <String, (bool game, bool quiz)>{};
    for (final s in stages) {
      progress[s.id] = (reg.gamePassed(s.id), reg.quizPassed(s.id));
    }
    return _MapData(stages: stages, badges: badges, progress: progress);
  }

  Future<void> _refresh() async {
    final fut = _loadAll();
    setState(() {
      _loadFuture = fut;
    });
    await fut;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: appcfg.ThemeTokens.bg,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // خلفية الصفحة (bg5.jpg)
          Positioned.fill(
            child: Image.asset(
              'assets/images/backgrounds/bg5.jpg',
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(color: Colors.black),
            ),
          ),
          // تدرّج لقراءة أوضح فوق الخلفية
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withOpacity(.35),
                    Colors.black.withOpacity(.10),
                    Colors.black.withOpacity(.55),
                  ],
                  stops: const [0, .45, 1],
                ),
              ),
            ),
          ),

          SafeArea(
            child: FutureBuilder<_MapData>(
              future: _loadFuture,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                final data = snap.data;
                if (data == null || data.stages.isEmpty) {
                  return _EmptyState(onRetry: _refresh);
                }

                final completedCount = data.stages.where((s) => Registry.I.stageCompleted(s.id)).length;
                final total = data.stages.length;
                final progressRatio = total == 0 ? 0.0 : completedCount / total;

                final lastUnlockedIndex = data.stages.lastIndexWhere(
                  (s) => Registry.I.isStageUnlocked(s.id),
                );
                int? nextTargetIndex;
                if (lastUnlockedIndex >= 0 && lastUnlockedIndex + 1 < data.stages.length) {
                  final next = data.stages[lastUnlockedIndex + 1];
                  if (!Registry.I.isStageUnlocked(next.id)) {
                    nextTargetIndex = lastUnlockedIndex + 1;
                  }
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Header
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
                      child: _MapHeader(
                        completed: completedCount,
                        total: total,
                        badges: data.badges.length,
                        progress: progressRatio,
                        onRefresh: _refresh,
                      ),
                    ),

                    // Orbital circular map
                    Expanded(
                      child: OrbitalMap(
                        nodes: [
                          for (var i = 0; i < data.stages.length; i++)
                            _buildOrbitalNode(
                              s: data.stages[i],
                              hasBadge: data.badges.contains(data.stages[i].id),
                              prog: data.progress[data.stages[i].id] ?? (false, false),
                              index: i,
                            ),
                        ],
                        ringFactor: 0.78,     // قطر الحلقة كنسبة من أصغر بعد
                        nodeSize: 128,        // المربع المتاح لكل عقدة
                        lastUnlockedIndex: lastUnlockedIndex >= 0 ? lastUnlockedIndex : null,
                        nextTargetIndex: nextTargetIndex,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ---------- Orbital Node (circular, colorful, kid-friendly) ----------
  OrbitalNode _buildOrbitalNode({
    required StageMeta s,
    required bool hasBadge,
    required (bool game, bool quiz) prog,
    required int index,
  }) {
    final unlocked = Registry.I.isStageUnlocked(s.id);
    final completed = prog.$1 && prog.$2;

    // ألوان مبهجة ثابتة (تتكرر لو زاد العدد)
    const palette = <Color>[
      Color(0xFFFFC857), // honey
      Color(0xFF62D2A2), // mint
      Color(0xFF7F84FF), // periwinkle
      Color(0xFFFF6B6B), // coral
      Color(0xFFFFA3E0), // pink
      Color(0xFF66E0FF), // sky
      Color(0xFFB0FF72), // lime
      Color(0xFFFFCF66), // amber
    ];
    final accent = palette[index % palette.length];

    // نبني محتوى العقدة بحيث لا يتجاوز المساحة المتاحة لها (nodeSize x nodeSize)
    final child = LayoutBuilder(
      builder: (context, cons) {
        final maxH = cons.maxHeight; // ~ nodeSize
        final maxW = cons.maxWidth;

        // توزيع أكثر أمانًا: ~64% للدائرة والباقي للتسمية/الشيبس
        final bubbleSize = (maxH * 0.64).clamp(68.0, 112.0);
        final captionHeight = (maxH - bubbleSize).clamp(24.0, maxH);

        final bubble = GestureDetector(
          onTap: () => _onStageTap(s, unlocked),
          child: _AsteroidBubble(
            imagePath: s.image,
            accent: accent,
            locked: !unlocked && !FeatureFlags.debugUnlockAll,
            badge: hasBadge,
            size: bubbleSize.toDouble(),
          ),
        );

        // ⭐ نغلف العمود كله بـ FittedBox علشان يتقلص تلقائيًا لو المساحة ضاقت
        final caption = SizedBox(
          height: captionHeight,
          width: maxW,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.center,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // العنوان
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(.35),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.white24),
                  ),
                  child: Text(
                    s.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(height: 3),
                // الشيبس تلتف لو احتاجت
                Wrap(
                  spacing: 6,
                  runSpacing: 2,
                  alignment: WrapAlignment.center,
                  children: [
                    _MiniChip(text: 'G', done: prog.$1),
                    _MiniChip(text: 'Q', done: prog.$2),
                  ],
                ),
              ],
            ),
          ),
        );

        return Column(
          mainAxisSize: MainAxisSize.max,
          children: [
            SizedBox.square(dimension: bubbleSize, child: Center(child: bubble)),
            caption,
          ],
        );
      },
    );

    return OrbitalNode(
      child: child,
      unlocked: unlocked,
      completed: completed,
    );
  }

  void _onStageTap(StageMeta s, bool unlocked) {
    if (!unlocked && !FeatureFlags.debugUnlockAll) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Finish previous asteroid to unlock "${s.title}".'),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(milliseconds: 900),
        ),
      );
      return;
    }
    stage_router.showIntro(context, s);
  }
}

// ---------------- Pretty circular bubble ----------------

class _AsteroidBubble extends StatelessWidget {
  final String imagePath;
  final Color accent;
  final bool locked;
  final bool badge;
  final double size; // ⬅️ حجم ديناميكي

  const _AsteroidBubble({
    required this.imagePath,
    required this.accent,
    required this.locked,
    required this.badge,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    final ringWidth = (size * 0.032).clamp(3.0, 4.0);

    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        // Glow خلف الدائرة
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: accent.withOpacity(.55),
                blurRadius: size * 0.33,
                spreadRadius: size * 0.05,
              ),
            ],
          ),
        ),

        // الدائرة الرئيسية + الصورة + التلوين
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [
                accent.withOpacity(.35),
                Colors.black.withOpacity(.30),
              ],
            ),
            border: Border.all(
              color: accent.withOpacity(.85),
              width: ringWidth,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                imagePath,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) =>
                    Container(color: Colors.blueGrey.shade800),
              ),
              // Tint overlay لتلوين الصور الرمادية
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      accent.withOpacity(.20),
                      Colors.transparent,
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
              ),
              if (locked)
                Container(
                  color: Colors.black.withOpacity(.45),
                  child: const Center(
                    child: Icon(Icons.lock, color: Colors.white70, size: 28),
                  ),
                ),
            ],
          ),
        ),

        // Badge (top-right)
        if (badge)
          Positioned(
            right: -4,
            top: -4,
            child: Container(
              width: size * 0.24,
              height: size * 0.24,
              decoration: BoxDecoration(
                color: Colors.amber.withOpacity(.95),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.black87, width: 1),
                boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 6)],
              ),
              alignment: Alignment.center,
              child: Icon(Icons.emoji_events, color: Colors.black87, size: size * 0.15),
            ),
          ),
      ],
    );
  }
}

class _MiniChip extends StatelessWidget {
  final String text;
  final bool done;
  const _MiniChip({required this.text, required this.done});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: done ? Colors.lightGreenAccent.withOpacity(.92) : Colors.white.withOpacity(.18),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: done ? Colors.greenAccent : Colors.white24),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w900,
          color: done ? Colors.green.shade900 : Colors.white,
        ),
      ),
    );
  }
}

// ---------------- Header / Empty ----------------

class _MapHeader extends StatelessWidget {
  final int completed;
  final int total;
  final int badges;
  final double progress;
  final VoidCallback onRefresh;

  const _MapHeader({
    required this.completed,
    required this.total,
    required this.badges,
    required this.progress,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(.25),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white24),
        boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 8)],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          const Icon(Icons.auto_awesome, color: Colors.amberAccent, size: 26),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Your Asteroid Journey',
                    style: t.textTheme.titleMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    )),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    value: progress.clamp(0.0, 1.0),
                    minHeight: 10,
                    backgroundColor: Colors.white10,
                    valueColor: AlwaysStoppedAnimation(Colors.lightGreenAccent.shade200),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          _StatPill(icon: Icons.emoji_events, label: 'Badges', value: '$badges'),
          const SizedBox(width: 8),
          _StatPill(icon: Icons.stars, label: 'Done', value: '$completed/$total'),
          const SizedBox(width: 8),
          IconButton(
            tooltip: 'Refresh',
            onPressed: onRefresh,
            icon: const Icon(Icons.refresh, color: Colors.white70),
          ),
        ],
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _StatPill({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white24),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: Colors.amberAccent),
          const SizedBox(width: 6),
          Text('$label: $value', style: const TextStyle(color: Colors.white)),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final VoidCallback onRetry;
  const _EmptyState({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.public_off, size: 56, color: Colors.grey),
            const SizedBox(height: 12),
            const Text('No asteroids found. Check your assets/data/asteroids.json'),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Reload'),
            ),
          ],
        ),
      ),
    );
  }
}

class _MapData {
  final List<StageMeta> stages;
  final Set<String> badges;
  final Map<String, (bool game, bool quiz)> progress; // id -> (game, quiz)

  const _MapData({
    required this.stages,
    required this.badges,
    required this.progress,
  });
}
