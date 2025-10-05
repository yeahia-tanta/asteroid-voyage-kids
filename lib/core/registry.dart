// lib/core/registry.dart
import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'badges.dart';

/// Feature toggles used across the app.
/// NOTE: Keep debug flags false for production.
class FeatureFlags {
  /// فتح كل الكويكبات على الخريطة مؤقتًا لسهولة الاختبار.
  static bool debugUnlockAll = false;

  /// يسمح بتخطي الميني-جيم في الـIntro بزر "Stimulate Win (DEBUG)" لو مفعّل في بعض الشاشات.
  static bool debugSimulateWinButton = false;
}

/// Basic metadata for an asteroid stage.
class StageMeta {
  final String id;         // e.g. 'juno', 'sylvia'...
  final String title;      // UI title
  final String image;      // asset path
  final int minScore;      // minimum quiz score to pass (0..100)
  final int order;         // order on map (for next-unlock logic)

  const StageMeta({
    required this.id,
    required this.title,
    required this.image,
    required this.minScore,
    required this.order,
  });

  factory StageMeta.fromJson(Map<String, dynamic> j, int order) {
    return StageMeta(
      id: j['id'] as String,
      title: (j['title'] ?? j['id']) as String,
      image: (j['image'] ?? 'assets/images/asteroids/${j['id']}.png') as String,
      minScore: (j['minScore'] ?? 30) as int,
      order: order,
    );
  }
}

/// Central app registry/service for progress & content.
/// Provides unlocked-state, per-stage game/quiz pass flags, and badge passthrough.
class Registry {
  Registry._(this._prefs);

  static Registry? _instance;
  static Registry get I {
    final inst = _instance;
    if (inst == null) {
      throw StateError('Registry not initialized. Call Registry.bootstrap(context) first.');
    }
    return inst;
  }

  final SharedPreferences _prefs;

  // Storage keys
  static const _kUnlockedKey = 'svk_unlocked_v1';
  static const _kGamePassedKey = 'svk_game_passed_v1';
  static const _kQuizPassedKey = 'svk_quiz_passed_v1';

  // In-memory state
  final List<StageMeta> _stages = [];
  final Set<String> _unlocked = {};
  final Set<String> _gamePassed = {};
  final Set<String> _quizPassed = {};

  bool _loadedStages = false;

  // ---------------- Public (read) API ----------------
  List<StageMeta> get stages => List.unmodifiable(_stages);

  /// Returns a stage by id (or null if missing)
  StageMeta? stageById(String id) {
    try {
      return _stages.firstWhere((s) => s.id == id);
    } catch (_) {
      return null;
    }
  }

  /// Is this stage currently unlocked for playing?
  bool isStageUnlocked(String id) {
    if (FeatureFlags.debugUnlockAll) return true;
    return _unlocked.contains(id);
  }

  /// Whether mini-game was passed for this stage.
  bool gamePassed(String id) => _gamePassed.contains(id);

  /// Whether quiz was passed for this stage.
  bool quizPassed(String id) => _quizPassed.contains(id);

  /// Shortcut: stage fully completed (game + quiz).
  bool stageCompleted(String id) => gamePassed(id) && quizPassed(id);

  // ---------------- Public (write) API ----------------

  /// Mark mini-game passed for [id].
  Future<void> setGamePassed(String id, {bool value = true}) async {
    if (value) {
      _gamePassed.add(id);
    } else {
      _gamePassed.remove(id);
    }
    await _prefs.setStringList(_kGamePassedKey, _gamePassed.toList()..sort());

    // إذا أصبح (Game + Quiz) مكتملين بعد هذه العملية → افتح التالي + امنح الشارة
    if (stageCompleted(id)) {
      await unlockBadge(id);
      await _unlockNextAfter(id);
    }
  }

  /// Mark quiz passed for [id]. Ensures game is considered passed too if missing.
  Future<void> setQuizPassed(BuildContext context, String id, {bool value = true}) async {
    if (value) {
      _quizPassed.add(id);

      // ✅ مهم: الوصول للـ Quiz يعني فعليًا أن اللاعب أنهى الميني-جيم.
      // لو لأي سبب لم تُسجَّل لعبة المرحلة، نسجّلها هنا لضمان اتساق التدفق.
      if (!_gamePassed.contains(id)) {
        _gamePassed.add(id);
        await _prefs.setStringList(_kGamePassedKey, _gamePassed.toList()..sort());
      }
    } else {
      _quizPassed.remove(id);
    }
    await _prefs.setStringList(_kQuizPassedKey, _quizPassed.toList()..sort());

    // إذا المرحلة اكتملت، افتح التالية وأعط الشارة
    if (stageCompleted(id)) {
      await unlockBadge(id);
      await _unlockNextAfter(id);
    }
  }

  /// Force unlock a specific stage (used sparingly; usually we unlock sequentially).
  Future<void> unlockStage(String id) async {
    _unlocked.add(id);
    await _prefs.setStringList(_kUnlockedKey, _unlocked.toList()..sort());
  }

  /// Passthroughs for badges
  Future<void> loadBadges() => BadgeManager.instance.load();
  Future<void> unlockBadge(String id) => BadgeManager.instance.unlock(id);
  Future<bool> hasBadge(String id) => BadgeManager.instance.has(id);
  Future<Set<String>> allBadges() => BadgeManager.instance.all();

  // ---------------- Internals ----------------

  /// Unlock next stage in order after [id].
  Future<void> _unlockNextAfter(String id) async {
    final current = stageById(id);
    if (current == null) return;
    // Find next by order
    final next = _stages.where((s) => s.order > current.order).toList()
      ..sort((a, b) => a.order.compareTo(b.order));
    if (next.isEmpty) return;
    final nextId = next.first.id;
    // Already unlocked? do nothing
    if (_unlocked.contains(nextId)) return;
    _unlocked.add(nextId);
    await _prefs.setStringList(_kUnlockedKey, _unlocked.toList()..sort());
  }

  /// Load stages list from assets/data/asteroids.json
  Future<void> _loadStagesIfNeeded() async {
    if (_loadedStages) return;
    final raw = await rootBundle.loadString('assets/data/asteroids.json');
    final List<dynamic> arr = json.decode(raw);
    _stages.clear();
    for (var i = 0; i < arr.length; i++) {
      final m = StageMeta.fromJson(arr[i] as Map<String, dynamic>, i);
      _stages.add(m);
    }
    _loadedStages = true;

    // If nothing unlocked yet, unlock the first one by default
    if (_unlocked.isEmpty && _stages.isNotEmpty) {
      _unlocked.add(_stages.first.id);
      await _prefs.setStringList(_kUnlockedKey, _unlocked.toList());
    }
  }

  /// Load persisted progress.
  Future<void> _loadProgress() async {
    _unlocked
      ..clear()
      ..addAll(_prefs.getStringList(_kUnlockedKey) ?? const <String>[]);
    _gamePassed
      ..clear()
      ..addAll(_prefs.getStringList(_kGamePassedKey) ?? const <String>[]);
    _quizPassed
      ..clear()
      ..addAll(_prefs.getStringList(_kQuizPassedKey) ?? const <String>[]);
  }

  // ---------------- Bootstrap & Provider ----------------

  /// Call once at app start (e.g., in main.dart), then use Registry.of(context).
  static Future<void> bootstrap([BuildContext? context]) async {
    if (_instance != null) return;
    final prefs = await SharedPreferences.getInstance();
    final reg = Registry._(prefs);
    _instance = reg;

    await reg._loadProgress();
    await reg._loadStagesIfNeeded();

    // Preload badges (non-blocking is okay; they lazy-load too).
    // ignore: discarded_futures
    reg.loadBadges();
  }

  /// Inherited access
  static Registry of(BuildContext context) {
    final inherited = context.dependOnInheritedWidgetOfExactType<RegistryProvider>();
    if (inherited == null) {
      // Fallback to global instance if provider not in tree
      return Registry.I;
    }
    return inherited.registry;
  }
}

/// Simple InheritedWidget to expose the Registry in the widget tree.
/// Wrap your MaterialApp (or home) with RegistryProvider if you prefer context access.
class RegistryProvider extends InheritedWidget {
  final Registry registry;
  const RegistryProvider({
    super.key,
    required this.registry,
    required Widget child,
  }) : super(child: child);

  @override
  bool updateShouldNotify(covariant RegistryProvider oldWidget) =>
      oldWidget.registry != registry;
}
