import 'package:material_ui/material_ui.dart';

ThemeData dayByTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final background = dark ? const Color(0xFF101114) : const Color(0xFFF6F5FB);
  final cards = dark ? const Color(0xFF1B1D23) : Colors.white;
  final accent = dark ? const Color(0xFF8B7CFF) : const Color(0xFF5947D1);
  final foreground = dark ? Colors.white : const Color(0xFF191929);
  final muted = dark ? const Color(0xFFA0A3AE) : const Color(0xFF605E70);
  final outline = dark ? const Color(0xFF333541) : const Color(0xFFDDD9EB);

  final scheme = ColorScheme.fromSeed(
    seedColor: accent,
    brightness: brightness,
    primary: accent,
    onPrimary: dark ? const Color(0xFF151126) : Colors.white,
    primaryContainer: dark ? const Color(0xFF2C2547) : const Color(0xFFEAE5FF),
    onPrimaryContainer: dark
        ? const Color(0xFFDED6FF)
        : const Color(0xFF332188),
    surface: background,
    onSurface: foreground,
    onSurfaceVariant: muted,
    surfaceContainer: cards,
    surfaceContainerHighest: dark
        ? const Color(0xFF262831)
        : const Color(0xFFEEEBF6),
    outline: outline,
    outlineVariant: outline,
  );
  final base = ThemeData(brightness: brightness, colorScheme: scheme);
  return base.copyWith(
    scaffoldBackgroundColor: background,
    textTheme: base.textTheme.copyWith(
      headlineLarge: base.textTheme.headlineLarge?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -1.2,
      ),
      titleLarge: base.textTheme.titleLarge?.copyWith(
        fontWeight: FontWeight.w700,
      ),
      titleMedium: base.textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w700,
      ),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: background,
      scrolledUnderElevation: 0,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: cards,
      indicatorColor: scheme.primaryContainer,
      labelTextStyle: const WidgetStatePropertyAll(TextStyle(fontSize: 11)),
    ),
    cardTheme: CardThemeData(
      color: cards,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: outline),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: cards,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: scheme.surfaceContainerHighest,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(13)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 46),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
      ),
    ),
  );
}
