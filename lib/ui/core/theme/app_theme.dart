import 'package:material_ui/material_ui.dart';

/// Uygulama genelinde kullanılan özel renk token'ları.
@immutable
class AppSemanticColors extends ThemeExtension<AppSemanticColors> {
  const AppSemanticColors({
    required this.heroStart,
    required this.heroEnd,
    required this.successBg,
    required this.successFg,
    required this.warnBg,
    required this.warnFg,
    required this.dangerBg,
    required this.dangerFg,
    required this.chipBg,
    required this.chipFg,
    required this.cardBorder,
  });

  final Color heroStart;
  final Color heroEnd;
  final Color successBg;
  final Color successFg;
  final Color warnBg;
  final Color warnFg;
  final Color dangerBg;
  final Color dangerFg;
  final Color chipBg;
  final Color chipFg;
  final Color cardBorder;

  @override
  AppSemanticColors copyWith({
    Color? heroStart,
    Color? heroEnd,
    Color? successBg,
    Color? successFg,
    Color? warnBg,
    Color? warnFg,
    Color? dangerBg,
    Color? dangerFg,
    Color? chipBg,
    Color? chipFg,
    Color? cardBorder,
  }) {
    return AppSemanticColors(
      heroStart: heroStart ?? this.heroStart,
      heroEnd: heroEnd ?? this.heroEnd,
      successBg: successBg ?? this.successBg,
      successFg: successFg ?? this.successFg,
      warnBg: warnBg ?? this.warnBg,
      warnFg: warnFg ?? this.warnFg,
      dangerBg: dangerBg ?? this.dangerBg,
      dangerFg: dangerFg ?? this.dangerFg,
      chipBg: chipBg ?? this.chipBg,
      chipFg: chipFg ?? this.chipFg,
      cardBorder: cardBorder ?? this.cardBorder,
    );
  }

  @override
  AppSemanticColors lerp(ThemeExtension<AppSemanticColors>? other, double t) {
    if (other is! AppSemanticColors) return this;
    return AppSemanticColors(
      heroStart: Color.lerp(heroStart, other.heroStart, t)!,
      heroEnd: Color.lerp(heroEnd, other.heroEnd, t)!,
      successBg: Color.lerp(successBg, other.successBg, t)!,
      successFg: Color.lerp(successFg, other.successFg, t)!,
      warnBg: Color.lerp(warnBg, other.warnBg, t)!,
      warnFg: Color.lerp(warnFg, other.warnFg, t)!,
      dangerBg: Color.lerp(dangerBg, other.dangerBg, t)!,
      dangerFg: Color.lerp(dangerFg, other.dangerFg, t)!,
      chipBg: Color.lerp(chipBg, other.chipBg, t)!,
      chipFg: Color.lerp(chipFg, other.chipFg, t)!,
      cardBorder: Color.lerp(cardBorder, other.cardBorder, t)!,
    );
  }
}

/// Seçenek 2 (Kurumsal Lacivert & Zümrüt) + Seçenek 3 (Neo-Dark OLED) tema tanımları.
class AppTheme {
  const AppTheme._();

  static const _navyPrimary = Color(0xFF0F294A);
  static const _emeraldAccent = Color(0xFF059669);
  static const _lightScaffold = Color(0xFFF4F7FA);

  static const _oledBg = Color(0xFF0B0F17);
  static const _oledCard = Color(0xFF141B29);
  static const _cyanAccent = Color(0xFF22D3EE);

  static ThemeData light() {
    const sem = AppSemanticColors(
      heroStart: Color(0xFF0F294A),
      heroEnd: Color(0xFF1E3A5F),
      successBg: Color(0xFFD1FAE5),
      successFg: Color(0xFF065F46),
      warnBg: Color(0xFFFFEDD5),
      warnFg: Color(0xFFC2410C),
      dangerBg: Color(0xFFFEE2E2),
      dangerFg: Color(0xFFB91C1C),
      chipBg: Color(0xFFE2E8F0),
      chipFg: Color(0xFF0F172A),
      cardBorder: Color(0xFFE2E8F0),
    );

    final scheme = ColorScheme.fromSeed(
      seedColor: _navyPrimary,
      primary: _navyPrimary,
      onPrimary: Colors.white,
      secondary: _emeraldAccent,
      surface: Colors.white,
      brightness: Brightness.light,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: _lightScaffold,
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
      ),
      navigationBarTheme: const NavigationBarThemeData(
        backgroundColor: Colors.white,
        indicatorColor: Color(0xFFD1FAE5),
        elevation: 0,
      ),
      extensions: const [sem],
    );
  }

  static ThemeData dark() {
    const sem = AppSemanticColors(
      heroStart: Color(0xFF164E63),
      heroEnd: Color(0xFF0F172A),
      successBg: Color(0xFF064E3B),
      successFg: Color(0xFF6EE7B7),
      warnBg: Color(0xFF78350F),
      warnFg: Color(0xFFFCD34D),
      dangerBg: Color(0xFF7F1D1D),
      dangerFg: Color(0xFFFCA5A5),
      chipBg: Color(0xFF1E293B),
      chipFg: Color(0xFFE2E8F0),
      cardBorder: Color(0xFF232E44),
    );

    final scheme = ColorScheme.fromSeed(
      seedColor: _cyanAccent,
      primary: _cyanAccent,
      onPrimary: const Color(0xFF042F2E),
      secondary: const Color(0xFF10B981),
      surface: _oledCard,
      brightness: Brightness.dark,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: _oledBg,
      cardTheme: CardThemeData(
        color: _oledCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFF232E44)),
        ),
      ),
      navigationBarTheme: const NavigationBarThemeData(
        backgroundColor: Color(0xFF111827),
        indicatorColor: Color(0xFF164E63),
        elevation: 0,
      ),
      extensions: const [sem],
    );
  }
}

extension ThemeExt on BuildContext {
  AppSemanticColors get sem => Theme.of(this).extension<AppSemanticColors>()!;
}
