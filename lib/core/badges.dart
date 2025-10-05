import 'package:shared_preferences/shared_preferences.dart';

/// Manages per-asteroid badges (persisted locally).
class BadgeManager {
  BadgeManager._();
  static final BadgeManager instance = BadgeManager._();

  static const String _kStorageKey = 'svk_badges_v1'; // namespace
  Set<String> _unlocked = {};
  bool _loaded = false;

  /// Load from SharedPreferences once (idempotent).
  Future<void> load() async {
    if (_loaded) return;
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_kStorageKey) ?? const <String>[];
    _unlocked = list.toSet();
    _loaded = true;
  }

  /// Persist to SharedPreferences.
  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_kStorageKey, _unlocked.toList()..sort());
  }

  /// Unlock a badge by asteroid id (e.g., 'juno', 'sylvia', ...).
  Future<void> unlock(String asteroidId) async {
    await load();
    if (_unlocked.add(asteroidId)) {
      await _save();
    }
  }

  /// Check if badge is unlocked.
  Future<bool> has(String asteroidId) async {
    await load();
    return _unlocked.contains(asteroidId);
  }

  /// Get all unlocked badges (in-memory snapshot).
  Future<Set<String>> all() async {
    await load();
    return {..._unlocked};
  }

  /// Clear (for debugging/tests).
  Future<void> debugClearAll() async {
    _unlocked.clear();
    await _save();
  }
}
