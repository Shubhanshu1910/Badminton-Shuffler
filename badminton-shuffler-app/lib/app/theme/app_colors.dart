import 'package:flutter/material.dart';

/// A selectable brand palette. Only the three anchor colours are stored; the
/// tint shades (50/100/200/400) are derived so every palette stays balanced.
class BrandPalette {
  final String name;
  final Color primary;
  final Color light;
  final Color dark;

  const BrandPalette(this.name, this.primary, this.light, this.dark);
}

/// The switchable palettes shown by the Home colour button. Tapping cycles to a
/// random one; the whole app recolours instantly.
const List<BrandPalette> kPalettes = [
  BrandPalette('Sunset', Color(0xFFEA580C), Color(0xFFFB923C), Color(0xFFC2410C)),
  BrandPalette('Ocean', Color(0xFF2563EB), Color(0xFF60A5FA), Color(0xFF1D4ED8)),
  BrandPalette('Forest', Color(0xFF059669), Color(0xFF34D399), Color(0xFF047857)),
  BrandPalette('Grape', Color(0xFF7C3AED), Color(0xFFA78BFA), Color(0xFF5B21B6)),
  BrandPalette('Rose', Color(0xFFE11D48), Color(0xFFFB7185), Color(0xFFBE123C)),
  BrandPalette('Teal', Color(0xFF0D9488), Color(0xFF2DD4BF), Color(0xFF0F766E)),
  BrandPalette('Indigo', Color(0xFF4F46E5), Color(0xFF818CF8), Color(0xFF3730A3)),
  BrandPalette('Amber', Color(0xFFD97706), Color(0xFFFBBF24), Color(0xFFB45309)),
  BrandPalette('Cyan', Color(0xFF0891B2), Color(0xFF22D3EE), Color(0xFF0E7490)),
  BrandPalette('Magenta', Color(0xFFC026D3), Color(0xFFE879F9), Color(0xFF86198F)),
];

class AppColors {
  AppColors._();

  // ── Runtime-swappable brand palette ────────────────────────────────────────
  static BrandPalette _brand = kPalettes[0];
  static int _brandIndex = 0;

  static int get brandIndex => _brandIndex;
  static BrandPalette get brand => _brand;

  /// Switch the active palette (recolours the whole app on the next rebuild).
  static void setPalette(int index) {
    _brandIndex = index % kPalettes.length;
    _brand = kPalettes[_brandIndex];
  }

  static Color get primary => _brand.primary;
  static Color get primaryLight => _brand.light;
  static Color get primaryDark => _brand.dark;
  // Tints derived from the anchor so any palette stays coherent.
  static Color get primary50 => Color.lerp(_brand.primary, Colors.white, 0.93)!;
  static Color get primary100 => Color.lerp(_brand.primary, Colors.white, 0.86)!;
  static Color get primary200 => Color.lerp(_brand.primary, Colors.white, 0.72)!;
  static Color get primary400 => _brand.light;

  // Sky accent — used sparingly for contrast against the primary.
  static const Color accent = Color(0xFF0EA5E9);
  static const Color accent50 = Color(0xFFE0F2FE);

  static const Color background = Color(0xFFF8FAFC);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color gray50 = Color(0xFFF8FAFC);
  static const Color gray100 = Color(0xFFF1F5F9);
  static const Color gray200 = Color(0xFFE2E8F0);
  static const Color gray300 = Color(0xFFCBD5E1);
  static const Color gray400 = Color(0xFF94A3B8);
  static const Color gray500 = Color(0xFF64748B);
  static const Color gray600 = Color(0xFF475569);
  static const Color gray800 = Color(0xFF1E293B);

  static const Color success = Color(0xFF2E7D32);
  static const Color successBg = Color(0xFFE8F5E9);
  static const Color warning = Color(0xFFF57F17);
  static const Color warningBg = Color(0xFFFFF8E1);
  static const Color error = Color(0xFFD32F2F);
  static const Color liveGreen = Color(0xFF4CAF50);

  // ── Arena (dark "jumbotron") theme — used by the Live console ──────────────
  // A dark canvas is easier to read at distance in a gym, reduces glare, and
  // makes scores/timers pop. These sit alongside the light tokens above.
  static const Color arenaBg = Color(0xFF0B0F14);
  static const Color arenaSurface = Color(0xFF151B23);
  static const Color arenaSurfaceHi = Color(0xFF1E2732);
  static const Color arenaBorder = Color(0xFF263041);
  static const Color arenaText = Color(0xFFF1F5F9);
  static const Color arenaTextDim = Color(0xFF94A3B8);

  // Status colours (chips + glows) tuned for the dark canvas.
  static const Color statusPlaying = Color(0xFF22C55E);
  static const Color statusWaiting = Color(0xFFF59E0B);
  static const Color statusResting = Color(0xFF64748B);
  static const Color statusDanger = Color(0xFFEF4444);

  // Immutable team identity: Team A is ALWAYS orange, Team B is ALWAYS sky.
  // The coordinator learns "orange won / sky won" without reading labels.
  static const Color teamA = Color(0xFFEA580C);
  static const Color teamB = Color(0xFF0EA5E9);

  /// Team colour by team number (1 = A/orange, 2 = B/sky).
  static Color teamColor(int team) => team == 2 ? teamB : teamA;

  /// Fairness "heat": cool amber for a short wait, hot red for a long one.
  /// [rounds] is how many rounds a player has been waiting/resting.
  static Color waitHeat(int rounds) {
    if (rounds >= 3) return statusDanger;
    if (rounds >= 2) return const Color(0xFFF97316);
    if (rounds >= 1) return statusWaiting;
    return statusResting;
  }

  // Distinct, saturated colours for player/pair badges. Chosen to stay legible
  // on white and to sit alongside the orange brand without clashing.
  static const List<Color> playerPalette = [
    Color(0xFF0EA5E9), // sky
    Color(0xFF7C3AED), // violet
    Color(0xFF059669), // emerald
    Color(0xFFDB2777), // pink
    Color(0xFF0D9488), // teal
    Color(0xFF9333EA), // purple
    Color(0xFF2563EB), // blue
    Color(0xFFCA8A04), // gold
    Color(0xFFDC2626), // red
    Color(0xFF4F46E5), // indigo
  ];
}
