import 'package:material_ui/material_ui.dart';

/// Warm Japanese Mochi Cafe color palette & shared styling matching the visual target.
class MochiColors {
  MochiColors._();

  // Wallpaper & Surfaces
  static const Color creamBg = Color(0xFFFFF4DC);
  static const Color creamStripe = Color(0xFFFFECC9);
  static const Color creamCard = Color(0xFFFFFAF0);
  static const Color warmCream = Color(0xFFFFF6E4);
  static const Color pawTint = Color(0xFFF3D4AE);

  // Outlines & Typography
  static const Color espresso = Color(0xFF5D3A29);
  static const Color cocoa = Color(0xFF83553C);
  static const Color softCocoa = Color(0xFFA77A5E);

  // Wood Box Frame
  static const Color woodLight = Color(0xFFF0CB9A);
  static const Color woodMid = Color(0xFFDDA86E);
  static const Color woodDark = Color(0xFFC0864B);
  static const Color glassFill = Color(0x55FFFBF3);

  // Accents
  static const Color sakuraPink = Color(0xFFFFB7C5);
  static const Color sakuraDeep = Color(0xFFF588A0);
  static const Color peachButton = Color(0xFFFFCBA4);
  static const Color peachDeep = Color(0xFFEFA16D);
  static const Color feverGoldLight = Color(0xFFFFE066);
  static const Color feverGoldDark = Color(0xFFFFA726);
  static const Color dangerRed = Color(0xFFE55B5B);
  static const Color mintSuccess = Color(0xFF7ED4AD);
  static const Color badgeOrange = Color(0xFFE96A3F);
  static const Color adBadgeYellow = Color(0xFFFFE57F);
}

class MochiTheme {
  MochiTheme._();

  static ThemeData build() {
    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: MochiColors.creamBg,
      colorScheme: ColorScheme.fromSeed(
        seedColor: MochiColors.sakuraDeep,
        surface: MochiColors.creamBg,
      ),
      fontFamilyFallback: const ['Hiragino Maru Gothic ProN', 'Arial Rounded MT Bold', 'sans-serif'],
      textTheme: const TextTheme(
        displaySmall: TextStyle(
          color: MochiColors.espresso,
          fontWeight: FontWeight.w900,
          letterSpacing: -0.5,
        ),
        headlineSmall: TextStyle(
          color: MochiColors.espresso,
          fontWeight: FontWeight.w800,
        ),
        titleMedium: TextStyle(
          color: MochiColors.espresso,
          fontWeight: FontWeight.w800,
        ),
        bodyMedium: TextStyle(
          color: MochiColors.cocoa,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
