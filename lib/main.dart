// lib/main.dart
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ✅ Prefixed import to avoid name clashes with FeatureFlags in registry.dart
import 'core/app_config.dart' as appcfg;

import 'asteroid_map_page.dart';
import 'intro/app_intro.dart';

// نحتاج Registry عشان bootstrap
import 'core/registry.dart';

// ✅ استيراد الـ RouteObserver العالمي
import 'core/navigation_observer.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AsteroidVoyageApp());
}

class AsteroidVoyageApp extends StatefulWidget {
  const AsteroidVoyageApp({super.key});
  @override
  State<AsteroidVoyageApp> createState() => _AsteroidVoyageAppState();
}

class _AsteroidVoyageAppState extends State<AsteroidVoyageApp> {
  Future<bool>? _seenIntroFuture;
  static const _kSeenIntroKey = 'app_seen_intro_v1';

  @override
  void initState() {
    super.initState();
    _seenIntroFuture = _loadSeenIntro();
  }

  Future<bool> _loadSeenIntro() async {
    final prefs = await SharedPreferences.getInstance();
    final hasSeen = prefs.getBool(_kSeenIntroKey) ?? false;
    // ✅ استخدم appcfg.FeatureFlags
    if (!appcfg.FeatureFlags.showAppIntro) return true;
    return hasSeen;
  }

  Future<void> _markSeen() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kSeenIntroKey, true);
    setState(() {
      _seenIntroFuture = Future.value(true);
    });
  }

  ThemeData _buildTheme() {
    final base = ThemeData.dark(useMaterial3: true);
    return base.copyWith(
      scaffoldBackgroundColor: appcfg.ThemeTokens.bg,
      colorScheme: base.colorScheme.copyWith(
        primary: appcfg.ThemeTokens.accent,
        secondary: appcfg.ThemeTokens.accentAlt,
        surface: appcfg.ThemeTokens.card,
        onPrimary: Colors.black,
        onSurface: appcfg.ThemeTokens.textPrimary,
      ),
      textTheme: base.textTheme.copyWith(
        displayLarge: appcfg.ThemeTokens.h1,
        displayMedium: appcfg.ThemeTokens.h2,
        bodyMedium: appcfg.ThemeTokens.body,
        bodyLarge: appcfg.ThemeTokens.body.copyWith(fontSize: 18),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: appcfg.ThemeTokens.accent,
          foregroundColor: Colors.black,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(appcfg.ThemeTokens.radius),
          ),
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        ),
      ),
      cardTheme: CardThemeData(
        color: appcfg.ThemeTokens.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(appcfg.ThemeTokens.radius),
        ),
        elevation: 4,
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Asteroid Voyage Kids',
      debugShowCheckedModeBanner: false,
      theme: _buildTheme(),
      // ✅ RouteObserver مضاف هنا
      navigatorObservers: [routeObserver],
      home: BootGate(
        childBuilder: (context) => FutureBuilder<bool>(
          future: _seenIntroFuture,
          builder: (context, snap) {
            if (!snap.hasData) {
              return const _BootSplash();
            }
            final seen = snap.data ?? true;
            if (seen) {
              return const AsteroidMapPage();
            }
            return AppIntro(
              onFinish: () async {
                await _markSeen();
                if (context.mounted) {
                  Navigator.of(context).pushReplacement(
                    PageRouteBuilder(
                      transitionDuration: appcfg.ThemeTokens.normal,
                      pageBuilder: (_, __, ___) => const AsteroidMapPage(),
                      transitionsBuilder: (_, anim, __, child) =>
                          FadeTransition(opacity: anim, child: child),
                    ),
                  );
                }
              },
            );
          },
        ),
      ),
    );
  }
}

/// بوابة التهيئة: تعمل bootstrap قبل عرض أي شاشة
class BootGate extends StatefulWidget {
  final Widget Function(BuildContext) childBuilder;
  const BootGate({super.key, required this.childBuilder});

  @override
  State<BootGate> createState() => _BootGateState();
}

class _BootGateState extends State<BootGate> {
  late Future<void> _bootFuture;

  @override
  void initState() {
    super.initState();
    _bootFuture = _bootstrap();
  }

  Future<void> _bootstrap() async {
    await Registry.bootstrap(context);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _bootFuture,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const _BootSplash();
        }
        if (snap.hasError) {
          return _BootError(
            error: snap.error,
            onRetry: () => setState(() => _bootFuture = _bootstrap()),
          );
        }
        return widget.childBuilder(context);
      },
    );
  }
}

class _BootSplash extends StatelessWidget {
  const _BootSplash();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: appcfg.ThemeTokens.bg,
      body: Center(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.6, end: 1.0),
          duration: appcfg.ThemeTokens.slow,
          curve: Curves.easeInOut,
          builder: (_, val, __) {
            return Opacity(
              opacity: val,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Icon(Icons.auto_awesome, size: 64, color: Colors.white70),
                  SizedBox(height: 12),
                  Text('Loading space data...', style: TextStyle(color: Colors.white)),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _BootError extends StatelessWidget {
  final Object? error;
  final VoidCallback onRetry;
  const _BootError({required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: appcfg.ThemeTokens.bg,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 56, color: Colors.redAccent),
              const SizedBox(height: 12),
              Text(
                'Failed to load asteroid data.',
                style: Theme.of(context).textTheme.displayMedium,
              ),
              const SizedBox(height: 8),
              Text(
                '$error',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
