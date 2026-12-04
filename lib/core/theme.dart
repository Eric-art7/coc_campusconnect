import 'package:material_ui/material_ui.dart';

/// App palette (light + dark), taken from the React app and Figma screens.
/// Purple/pink gradient theme matching the CampusConnect design.
class Pal extends ThemeExtension<Pal> {
  const Pal({
    required this.bg,
    required this.card,
    required this.tint,
    required this.line,
    required this.ink,
    required this.muted,
    required this.primary,
    required this.deep,
    required this.danger,
    required this.success,
    required this.gradientStart,
    required this.gradientEnd,
    required this.accentPurple,
    required this.accentPink,
  });
  final Color bg, card, tint, line, ink, muted, primary, deep, danger, success;
  final Color gradientStart, gradientEnd, accentPurple, accentPink;

  @override
  Pal copyWith() => this;

  @override
  Pal lerp(ThemeExtension<Pal>? other, double t) =>
      other is Pal ? (t < 0.5 ? this : other) : this;
}

/// Linear gradient used across headers, buttons, and cards.
LinearGradient get campusGradient => const LinearGradient(
  colors: [Color(0xFF6C5CE7), Color(0xFFFD79A8)],
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
);

extension PalX on BuildContext {
  Pal get pal => Theme.of(this).extension<Pal>()!;
}

class Txt {
  static TextStyle h1(BuildContext c) => TextStyle(
      fontSize: 26, fontWeight: FontWeight.w800, color: c.pal.ink, height: 1.15, letterSpacing: -0.5);
  static TextStyle brandLarge(BuildContext c) =>
      TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: c.pal.primary);
  static TextStyle h2(BuildContext c) =>
      TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: c.pal.ink);
  static TextStyle body(BuildContext c) => TextStyle(fontSize: 15, color: c.pal.ink, height: 1.5);
  static TextStyle caption(BuildContext c) => TextStyle(fontSize: 13, color: c.pal.muted, height: 1.4);
  static TextStyle label(BuildContext c) => TextStyle(
      fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1, color: c.pal.primary);
  static TextStyle button(BuildContext c) =>
      TextStyle(fontSize: 15, fontWeight: FontWeight.w700, letterSpacing: 0.5);
}

ThemeData buildTheme(Brightness b, bool highContrast) {
  final dark = b == Brightness.dark;
  final pal = dark
      ? Pal(
          bg: const Color(0xFF0F0B23),
          card: const Color(0xFF1E1A38),
          tint: const Color(0xFF2A2650),
          line: const Color(0xFF3A3363),
          ink: const Color(0xFFEDEBFF),
          muted: highContrast ? const Color(0xFFC9C9DC) : const Color(0xFFA3A3BA),
          primary: const Color(0xFF8E80FF),
          deep: const Color(0xFF2B1F6E),
          danger: const Color(0xFFFF6B6B),
          success: const Color(0xFF4ADE80),
          gradientStart: const Color(0xFF6C5CE7),
          gradientEnd: const Color(0xFFFD79A8),
          accentPurple: const Color(0xFF8E80FF),
          accentPink: const Color(0xFFFD79A8),
        )
      : Pal(
          bg: const Color(0xFFF8F4FE),
          card: Colors.white,
          tint: const Color(0xFFF0EDFF),
          line: const Color(0xFFE8E0F5),
          ink: const Color(0xFF3B2C6B),
          muted: highContrast ? const Color(0xFF5F6075) : const Color(0xFF8A8B9B),
          primary: const Color(0xFF6C5CE7),
          deep: const Color(0xFF2B1F6E),
          danger: const Color(0xFFE17055),
          success: const Color(0xFF00B894),
          gradientStart: const Color(0xFF6C5CE7),
          gradientEnd: const Color(0xFFFD79A8),
          accentPurple: const Color(0xFF6C5CE7),
          accentPink: const Color(0xFFFD79A8),
        );

  final scheme = ColorScheme.fromSeed(seedColor: pal.primary, brightness: b).copyWith(
    primary: pal.primary,
    onPrimary: Colors.white,
    surface: pal.card,
    onSurface: pal.ink,
    error: pal.danger,
  );

  OutlineInputBorder border(Color c) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: c));

  return ThemeData(
    brightness: b,
    colorScheme: scheme,
    scaffoldBackgroundColor: pal.bg,
    extensions: [pal],
    dividerColor: pal.line,
    appBarTheme: AppBarTheme(
      backgroundColor: pal.bg,
      foregroundColor: pal.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle:
          TextStyle(color: pal.ink, fontSize: 18, fontWeight: FontWeight.w800),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: pal.card,
      hintStyle: TextStyle(color: pal.muted, fontSize: 14),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: border(pal.line),
      enabledBorder: border(pal.line),
      focusedBorder: border(pal.primary),
      errorBorder: border(pal.danger),
      focusedErrorBorder: border(pal.danger),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: pal.primary,
        foregroundColor: Colors.white,
        minimumSize: const Size(0, 50),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: pal.ink,
        minimumSize: const Size(0, 48),
        side: BorderSide(color: pal.line),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: pal.primary,
        textStyle: const TextStyle(fontWeight: FontWeight.w800),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}
