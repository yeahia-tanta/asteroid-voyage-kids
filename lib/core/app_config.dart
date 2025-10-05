// lib/core/app_config.dart
import 'package:flutter/material.dart';

/// أعلام تشغيل مفيدة أثناء التطوير والإصدار.
class FeatureFlags {
  /// عرض شاشة المقدمة (Intro) عند أول تشغيل.
  static bool showAppIntro = true;

  /// فتح جميع الكويكبات مؤقتًا أثناء التطوير (يُفضّل إطفاؤه قبل الإصدار).
  static bool debugUnlockAll = false;

  /// زر "Simulate Win" داخل الألعاب للاختبار السريع.
  static bool debugSimulateWinButton = false;

  /// تفعيل خلفية الـ Parallax للنجوم في صفحة الخريطة (سنستخدمه بالخطوة 2).
  static bool enableParallax = true;
}

/// رموز/ثوابت الثيم والألوان والخلفيات.
class ThemeTokens {
  // ألوان عامة للتطبيق
  static const Color bg = Color(0xFF0B1020);       // خلفية فضائية داكنة
  static const Color card = Color(0xFF141B2D);     // بطاقات داكنة
  static const Color accent = Color(0xFFF2C572);   // لون إبراز دافئ (ذهبي رملي)
  static const Color accentAlt = Color(0xFF6BD1FF);// إبراز بارد (أزرق سماوي)
  static const Color textPrimary = Colors.white;
  static const Color textSecondary = Color(0xFFB9C1D9);

  // مددت أنيميشن افتراضية
  static const Duration fast = Duration(milliseconds: 180);
  static const Duration normal = Duration(milliseconds: 260);
  static const Duration slow = Duration(milliseconds: 400);

  // أنماط نصوص
  static const TextStyle h1 = TextStyle(
    fontSize: 28, fontWeight: FontWeight.w700, color: textPrimary, height: 1.25,
  );
  static const TextStyle h2 = TextStyle(
    fontSize: 22, fontWeight: FontWeight.w700, color: textPrimary, height: 1.3,
  );
  static const TextStyle body = TextStyle(
    fontSize: 16, fontWeight: FontWeight.w400, color: textSecondary, height: 1.6,
  );

  // نصف قطر الأزرار والحواف
  static const double radius = 18;

  // اسماء خلفيات عامة (للاستخدام القادم في الخريطة/الكويز)
  // ملاحظـة: لسنا بحاجة لأصول الآن — سنضيفها في خطوة لاحقة.
  static const String bgStarsFar = 'assets/images/bg/stars_far.png';
  static const String bgStarsNear = 'assets/images/bg/stars_near.png';
}
