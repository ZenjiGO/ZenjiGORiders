import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

/// Single place for the ZenjiGO look.
///
/// Change a color, a radius, or a text style here. [AppTheme], map chrome,
/// shared buttons, and the page background all read this file. Screens should
/// use [ZenjiTheme.of] instead of hard-coded colors.
class ZenjiColors {
  /// Coastal green-blue palette (ocean teal, aqua, lagoon). Structure from the
  /// case study; brand color stays ZenjiGO.
  static const Color paper = Color(0xFFFFFFFF); // straight white pages
  static const Color card = Color(0xFFFFFFFF);
  static const Color ink = Color(0xFF1A1A1A);
  static const Color mist = Color(0xFF8A8A8E);
  static const Color line = Color(0xFFE5E7EB);
  static const Color action = Color(0xFF008F91); // oceanTeal
  static const Color aqua = Color(0xFF31D0C6);
  static const Color lagoon = Color(0xFF39C6C0);
  static const Color sky = Color(0xFF45B9E8);
  static const Color pickup = Color(0xFF008F91);
  static const Color sand = Color(0xFFF4D9A6);
  static const Color error = Color(0xFFD94A4A);
  static const Color success = Color(0xFF149B72);

  /// Night palette. Profile theme switch still uses this.
  static const Color nightPaper = Color(0xFF06283A);
  static const Color nightCard = Color(0xFF123846);
  static const Color nightInk = Color(0xFFF7FBFA);
  static const Color nightMist = Color(0xFFB7D2D4);
  static const Color nightLine = Color(0x33FFFFFF);
  static const Color nightAction = Color(0xFF31D0C6);
  static const Color nightSubtle = Color(0xFF1B4B5B);
  static const Color nightCasing = Color(0xFF06202C);
}

/// Spacing and corner radii shared by every screen.
class ZenjiMetrics {
  static const double radiusCard = 24;
  static const double radiusSheet = 28;
  static const double radiusButton = 16;
  static const double radiusRow = 16;
  static const double radiusInput = 18;

  /// Floating pill bottom nav (Bolt-style dock).
  static const double navPillHeight = 64;
  static const double navPillRadius = 32;
  static const double navPillHPad = 48;
  static const double navPillMaxWidth = 300;
  static const double navPillBottomGap = 10;

  /// Space to keep content above the floating dock (safe area + pill + gap).
  static double floatingNavClearance(BuildContext context) {
    return MediaQuery.paddingOf(context).bottom + navPillHeight + navPillBottomGap;
  }
}

/// Poppins scale from the UI plan. Call these instead of picking a font in a screen.
class ZenjiType {
  static TextStyle text({
    required double size,
    FontWeight weight = FontWeight.w400,
    Color? color,
    double? height,
  }) {
    return GoogleFonts.poppins(fontSize: size, fontWeight: weight, color: color, height: height);
  }

  static TextStyle whereTo(Color color) => text(size: 16, weight: FontWeight.w700, color: color);
  static TextStyle rideName(Color color) => text(size: 15, weight: FontWeight.w700, color: color);
  static TextStyle price(Color color) => text(size: 15, weight: FontWeight.w800, color: color);
  static TextStyle meta(Color color) => text(size: 12, weight: FontWeight.w400, color: color);
  static TextStyle book(Color color) => text(size: 16, weight: FontWeight.w800, color: color);
  static TextStyle screenTitle(Color color) => text(size: 20, weight: FontWeight.w700, color: color);
  static TextStyle body(Color color) => text(size: 14, weight: FontWeight.w400, color: color);
}

/// Colors for one brightness. [action] is ocean teal in light and aqua at night.
@immutable
class ZenjiPalette {
  final Color paper;
  final Color card;
  final Color ink;
  final Color mist;
  final Color line;
  final Color action;
  final Color onAction;
  final Color lagoon;
  final Color pickup;
  final Color sand;
  final Color error;
  final Color success;
  final Color subtle;
  final Color routeCasing;

  const ZenjiPalette({
    required this.paper,
    required this.card,
    required this.ink,
    required this.mist,
    required this.line,
    required this.action,
    required this.onAction,
    required this.lagoon,
    required this.pickup,
    required this.sand,
    required this.error,
    required this.success,
    required this.subtle,
    required this.routeCasing,
  });

  Color get actionWash => action.withValues(alpha: 0.12);

  static const light = ZenjiPalette(
    paper: ZenjiColors.paper,
    card: ZenjiColors.card,
    ink: ZenjiColors.ink,
    mist: ZenjiColors.mist,
    line: ZenjiColors.line,
    action: ZenjiColors.action,
    onAction: ZenjiColors.card,
    lagoon: ZenjiColors.lagoon,
    pickup: ZenjiColors.pickup,
    sand: ZenjiColors.sand,
    error: ZenjiColors.error,
    success: ZenjiColors.success,
    subtle: Color(0xFFF2F2F4),
    routeCasing: ZenjiColors.card,
  );

  static const dark = ZenjiPalette(
    paper: ZenjiColors.nightPaper,
    card: ZenjiColors.nightCard,
    ink: ZenjiColors.nightInk,
    mist: ZenjiColors.nightMist,
    line: ZenjiColors.nightLine,
    action: ZenjiColors.nightAction,
    onAction: ZenjiColors.nightPaper,
    lagoon: ZenjiColors.lagoon,
    pickup: ZenjiColors.nightAction,
    sand: ZenjiColors.sand,
    error: ZenjiColors.error,
    success: ZenjiColors.success,
    subtle: ZenjiColors.nightSubtle,
    routeCasing: ZenjiColors.nightCasing,
  );

  static ZenjiPalette forBrightness(bool isDark) => isDark ? dark : light;
}

/// Theme extension screens read with `ZenjiTheme.of(context)`.
@immutable
class ZenjiTheme extends ThemeExtension<ZenjiTheme> {
  final ZenjiPalette palette;

  const ZenjiTheme(this.palette);

  Color get paper => palette.paper;
  Color get card => palette.card;
  Color get ink => palette.ink;
  Color get mist => palette.mist;
  Color get line => palette.line;
  Color get action => palette.action;
  Color get onAction => palette.onAction;
  Color get actionWash => palette.actionWash;
  Color get lagoon => palette.lagoon;
  Color get pickup => palette.pickup;
  Color get sand => palette.sand;
  Color get error => palette.error;
  Color get success => palette.success;
  Color get subtle => palette.subtle;

  TextStyle get whereTo => ZenjiType.whereTo(ink);
  TextStyle get rideName => ZenjiType.rideName(ink);
  TextStyle get price => ZenjiType.price(ink);
  TextStyle get meta => ZenjiType.meta(mist);
  TextStyle get book => ZenjiType.book(onAction);
  TextStyle get screenTitle => ZenjiType.screenTitle(ink);
  TextStyle get body => ZenjiType.body(ink);

  static ZenjiTheme of(BuildContext context) {
    return Theme.of(context).extension<ZenjiTheme>() ?? const ZenjiTheme(ZenjiPalette.light);
  }

  @override
  ZenjiTheme copyWith({ZenjiPalette? palette}) => ZenjiTheme(palette ?? this.palette);

  @override
  ZenjiTheme lerp(ThemeExtension<ZenjiTheme>? other, double t) {
    if (other is! ZenjiTheme) return this;
    return ZenjiTheme(t < 0.5 ? palette : other.palette);
  }
}

/// Material themes built only from [ZenjiPalette].
class ZenjiThemes {
  static final ThemeData light = _build(ZenjiPalette.light, Brightness.light);
  static final ThemeData dark = _build(ZenjiPalette.dark, Brightness.dark);

  static ThemeData _build(ZenjiPalette palette, Brightness brightness) {
    final isLight = brightness == Brightness.light;
    final base = isLight ? ThemeData.light() : ThemeData.dark();
    final scheme = ColorScheme(
      brightness: brightness,
      primary: palette.action,
      onPrimary: palette.onAction,
      secondary: palette.pickup,
      onSecondary: isLight ? ZenjiColors.card : palette.ink,
      error: palette.error,
      onError: ZenjiColors.card,
      surface: palette.card,
      onSurface: palette.ink,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: Colors.transparent,
      shadowColor: const Color(0xFF9CA3AF),
      fontFamilyFallback: const ['Noto Sans', 'Noto Color Emoji', 'Segoe UI Emoji', 'Apple Color Emoji'],
      primaryColor: palette.action,
      colorScheme: scheme,
      extensions: [ZenjiTheme(palette)],
      textTheme: GoogleFonts.poppinsTextTheme(base.textTheme).apply(
        bodyColor: palette.ink,
        displayColor: palette.ink,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        systemOverlayStyle: isLight ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light,
        titleTextStyle: ZenjiType.screenTitle(palette.ink),
        iconTheme: IconThemeData(color: palette.ink),
      ),
      cardTheme: CardThemeData(
        color: palette.card,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(ZenjiMetrics.radiusCard)),
        margin: EdgeInsets.zero,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: palette.action,
          foregroundColor: palette.onAction,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(ZenjiMetrics.radiusButton)),
          textStyle: ZenjiType.book(palette.onAction),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: palette.action,
          side: BorderSide(color: palette.action, width: 1.4),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 15),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(ZenjiMetrics.radiusButton)),
          textStyle: ZenjiType.text(size: 15, weight: FontWeight.w700, color: palette.action),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: palette.card,
        contentPadding: const EdgeInsets.symmetric(horizontal: 17, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(ZenjiMetrics.radiusInput),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(ZenjiMetrics.radiusInput),
          borderSide: BorderSide(color: palette.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(ZenjiMetrics.radiusInput),
          borderSide: BorderSide(color: palette.action, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(ZenjiMetrics.radiusInput),
          borderSide: BorderSide(color: palette.error, width: 1.5),
        ),
        hintStyle: ZenjiType.body(palette.mist),
        labelStyle: ZenjiType.body(palette.mist),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: palette.card,
        selectedItemColor: palette.action,
        unselectedItemColor: palette.mist,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
      dividerColor: palette.line,
      snackBarTheme: SnackBarThemeData(
        backgroundColor: palette.ink,
        contentTextStyle: ZenjiType.body(isLight ? ZenjiColors.card : palette.paper),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(ZenjiMetrics.radiusButton)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: palette.card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(ZenjiMetrics.radiusSheet)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: palette.card,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: palette.line,
      ),
    );
  }
}
