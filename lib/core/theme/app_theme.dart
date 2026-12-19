import 'package:material_ui/material_ui.dart';

abstract final class AppColors {
  static const violet = Color(0xFF7C4DFF);
  static const indigo = Color(0xFF4F46E5);
  static const cyan = Color(0xFF22D3EE);
  static const pink = Color(0xFFE879F9);
  static const green = Color(0xFF34D399);
  static const amber = Color(0xFFFBBF24);
  static const red = Color(0xFFF87171);

  static const brandGradient = LinearGradient(
    colors: [violet, cyan],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const stopGradient = LinearGradient(
    colors: [Color(0xFFF43F5E), Color(0xFFFB923C)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // Page backgrounds.
  static const darkBg = [
    Color(0xFF07051A),
    Color(0xFF120B3A),
    Color(0xFF0A1A3F),
  ];
  static const lightBg = [
    Color(0xFFF5F3FF),
    Color(0xFFEDE9FE),
    Color(0xFFE0F2FE),
  ];
}

abstract final class AppTheme {
  static ThemeData get light => _build(Brightness.light);
  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.violet,
      brightness: brightness,
    );
    final onSurface = isDark ? Colors.white : const Color(0xFF1E1B4B);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme.copyWith(onSurface: onSurface),
      scaffoldBackgroundColor: Colors.transparent,
      textTheme: Typography.material2021(platform: TargetPlatform.android)
          .englishLike
          .apply(bodyColor: onSurface, displayColor: onSurface),
      splashFactory: NoSplash.splashFactory,
    );
  }
}

extension GlassColors on BuildContext {
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
  Color get onSurface => Theme.of(this).colorScheme.onSurface;
  Color get muted => onSurface.withValues(alpha: isDark ? 0.6 : 0.55);
}
