import 'package:material_ui/material_ui.dart';

/// Signature colour palette and semantic tokens for Personal Phone App.
///
/// Primary brand colours match the approved design specification exactly.
class AppPalette {
  AppPalette._();

  // Brand colours (exact hex values)
  static const Color lime = Color(0xFFB8F34A);
  static const Color pink = Color(0xFFF28BC5);
  static const Color coral = Color(0xFFFF786B);
  static const Color lavender = Color(0xFFA879D9);
  static const Color yellow = Color(0xFFFFD43B);
  static const Color skyBlue = Color(0xFF65B8ED);
  static const Color cream = Color(0xFFFFF9F1);
  static const Color charcoal = Color(0xFF24232B);

  // Light mode surfaces & inks
  static const Color lightBackground = cream;
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightCardSoft = Color(0xFFF5EFE5);
  static const Color lightBorder = Color(0xFFE5DDD0);
  static const Color lightInkMuted = Color(0xFF64616F);
  static const Color lightNavBar = charcoal;

  // Dark mode surfaces & inks (hand-tuned, not inverted)
  static const Color darkBackground = Color(0xFF1A1920);
  static const Color darkCard = Color(0xFF26242E);
  static const Color darkCardSoft = Color(0xFF302E3A);
  static const Color darkBorder = Color(0xFF3D3A48);
  static const Color darkInk = Color(0xFFF9F5EE);
  static const Color darkInkMuted = Color(0xFFB5B0C0);
  static const Color darkNavBar = Color(0xFF2E2C38);

  // Soft tinted card backgrounds for Light / Dark modes
  static Color softTint(Color accent, Brightness brightness) {
    if (brightness == Brightness.light) {
      return Color.lerp(Colors.white, accent, 0.22)!;
    }
    return Color.lerp(darkCard, accent, 0.16)!;
  }

  /// Returns the signature accent colour associated with an entry tag.
  static Color colorForTag(String tag) {
    switch (tag) {
      case 'Health':
        return lime;
      case 'Career':
        return coral;
      case 'Study':
        return skyBlue;
      case 'Personal':
        return pink;
      case 'Business':
        return yellow;
      case 'Thoughts':
        return lavender;
      default:
        return lavender;
    }
  }

  /// Returns a consistent accent colour for each workout activity type.
  static Color colorForWorkoutType(String activityType) {
    switch (activityType) {
      case 'Strength':
        return coral;
      case 'Cardio':
        return skyBlue;
      case 'Flexibility':
        return pink;
      case 'Mobility':
        return lavender;
      case 'Sports':
        return yellow;
      case 'Walk':
        return lime;
      default:
        return lavender;
    }
  }

  /// Ink colour that maintains high contrast on top of solid pastel accents.
  static const Color onAccent = charcoal;
}

/// Theme extension carrying custom semantic surfaces so every screen stays
/// crisp and harmonious across both Light and Dark modes.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.canvas,
    required this.card,
    required this.cardSoft,
    required this.border,
    required this.ink,
    required this.inkMuted,
    required this.navBar,
    required this.navBarInactive,
    required this.shadow,
  });

  final Color canvas;
  final Color card;
  final Color cardSoft;
  final Color border;
  final Color ink;
  final Color inkMuted;
  final Color navBar;
  final Color navBarInactive;
  final Color shadow;

  static const AppColors light = AppColors(
    canvas: AppPalette.lightBackground,
    card: AppPalette.lightCard,
    cardSoft: AppPalette.lightCardSoft,
    border: AppPalette.lightBorder,
    ink: AppPalette.charcoal,
    inkMuted: AppPalette.lightInkMuted,
    navBar: AppPalette.lightNavBar,
    navBarInactive: Color(0xFFBEB9C9),
    shadow: Color(0x1424232B),
  );

  static const AppColors dark = AppColors(
    canvas: AppPalette.darkBackground,
    card: AppPalette.darkCard,
    cardSoft: AppPalette.darkCardSoft,
    border: AppPalette.darkBorder,
    ink: AppPalette.darkInk,
    inkMuted: AppPalette.darkInkMuted,
    navBar: AppPalette.darkNavBar,
    navBarInactive: Color(0xFF9F99AE),
    shadow: Color(0x3D000000),
  );

  static AppColors of(BuildContext context) {
    return Theme.of(context).extension<AppColors>() ??
        (Theme.of(context).brightness == Brightness.dark ? dark : light);
  }

  @override
  AppColors copyWith({
    Color? canvas,
    Color? card,
    Color? cardSoft,
    Color? border,
    Color? ink,
    Color? inkMuted,
    Color? navBar,
    Color? navBarInactive,
    Color? shadow,
  }) {
    return AppColors(
      canvas: canvas ?? this.canvas,
      card: card ?? this.card,
      cardSoft: cardSoft ?? this.cardSoft,
      border: border ?? this.border,
      ink: ink ?? this.ink,
      inkMuted: inkMuted ?? this.inkMuted,
      navBar: navBar ?? this.navBar,
      navBarInactive: navBarInactive ?? this.navBarInactive,
      shadow: shadow ?? this.shadow,
    );
  }

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    return AppColors(
      canvas: Color.lerp(canvas, other.canvas, t)!,
      card: Color.lerp(card, other.card, t)!,
      cardSoft: Color.lerp(cardSoft, other.cardSoft, t)!,
      border: Color.lerp(border, other.border, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      inkMuted: Color.lerp(inkMuted, other.inkMuted, t)!,
      navBar: Color.lerp(navBar, other.navBar, t)!,
      navBarInactive: Color.lerp(navBarInactive, other.navBarInactive, t)!,
      shadow: Color.lerp(shadow, other.shadow, t)!,
    );
  }
}
