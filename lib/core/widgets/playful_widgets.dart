import 'package:material_ui/material_ui.dart';

import '../theme/app_palette.dart';
import 'mood_character.dart';

/// Soft, bubbly rounded container respecting Light and Dark semantic tokens.
class PlayfulCard extends StatelessWidget {
  const PlayfulCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.color,
    this.borderColor,
    this.radius = 24,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final Color? borderColor;
  final double radius;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = AppColors.of(context);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
      side: BorderSide(
        color: borderColor ?? palette.border,
        width: 1.25,
      ),
    );

    final inner = Padding(padding: padding, child: child);

    return Material(
      color: color ?? palette.card,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: onTap == null
          ? inner
          : InkWell(
              onTap: onTap,
              customBorder: shape,
              child: inner,
            ),
    );
  }
}

/// Signature tactile pill button with a circular arrow/icon badge and gentle
/// press-down scale feedback (inspired by the rounded sticker button style).
class PillActionButton extends StatefulWidget {
  const PillActionButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon = Icons.arrow_forward_rounded,
    this.isLoading = false,
    this.backgroundColor,
    this.foregroundColor,
    this.badgeColor,
    this.badgeIconColor,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData icon;
  final bool isLoading;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final Color? badgeColor;
  final Color? badgeIconColor;
  final bool expand;

  @override
  State<PillActionButton> createState() => _PillActionButtonState();
}

class _PillActionButtonState extends State<PillActionButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final isLight = Theme.of(context).brightness == Brightness.light;
    final palette = AppColors.of(context);
    final enabled = widget.onPressed != null && !widget.isLoading;

    final bg = enabled
        ? (widget.backgroundColor ??
            (isLight ? AppPalette.charcoal : AppPalette.lime))
        : palette.cardSoft;
    final fg = enabled
        ? (widget.foregroundColor ??
            (isLight ? AppPalette.cream : AppPalette.charcoal))
        : palette.inkMuted;
    final badgeBg = enabled
        ? (widget.badgeColor ??
            (isLight ? AppPalette.lime : AppPalette.charcoal))
        : palette.border;
    final badgeFg = enabled
        ? (widget.badgeIconColor ??
            (isLight ? AppPalette.charcoal : AppPalette.lime))
        : palette.inkMuted;

    final content = AnimatedScale(
      scale: _pressed && enabled ? 0.97 : 1.0,
      duration: const Duration(milliseconds: 110),
      curve: Curves.easeOut,
      child: Material(
        color: bg,
        shape: const StadiumBorder(),
        child: InkWell(
          onTap: enabled ? widget.onPressed : null,
          onHighlightChanged: (value) {
            if (_pressed != value) setState(() => _pressed = value);
          },
          customBorder: const StadiumBorder(),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 8, 8, 8),
              child: Row(
                mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      widget.isLoading ? 'Working...' : widget.label,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: fg,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: badgeBg,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: widget.isLoading
                          ? SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: badgeFg,
                              ),
                            )
                          : Icon(widget.icon, size: 20, color: badgeFg),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    return widget.expand
        ? SizedBox(width: double.infinity, child: content)
        : content;
  }
}

/// Colorful sticker tag pill with optional tiny geometric buddy dot.
class TagPill extends StatelessWidget {
  const TagPill({
    super.key,
    required this.label,
    this.selected = false,
    this.onTap,
    this.showCharacter = false,
    this.compact = false,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final bool showCharacter;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final palette = AppColors.of(context);
    final isLight = Theme.of(context).brightness == Brightness.light;
    final accent = AppPalette.colorForTag(label);

    final bg = selected
        ? accent
        : (compact
            ? AppPalette.softTint(accent, Theme.of(context).brightness)
            : palette.card);
    final fg = selected
        ? AppPalette.charcoal
        : (compact
            ? (isLight ? AppPalette.charcoal : palette.ink)
            : palette.ink);
    final border = selected ? AppPalette.charcoal : palette.border;

    final pill = AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      curve: Curves.easeOut,
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 10 : 12,
        vertical: compact ? 5 : 9,
      ),
      decoration: ShapeDecoration(
        color: bg,
        shape: StadiumBorder(
          side: BorderSide(
            color: compact && !selected ? accent.withValues(alpha: 0.45) : border,
            width: selected ? 1.8 : 1.2,
          ),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showCharacter) ...[
            MoodCharacter(
              kind: characterForTag(label),
              size: compact ? 16 : 20,
              color: selected ? Colors.white.withValues(alpha: 0.65) : accent,
            ),
            const SizedBox(width: 6),
          ] else ...[
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: selected ? AppPalette.charcoal : accent,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
          ],
          Text(
            label,
            style: TextStyle(
              color: fg,
              fontSize: compact ? 11.5 : 13.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );

    if (onTap == null) return pill;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: pill,
      ),
    );
  }
}

/// Subtle fade + slight upward slide transition for pushed screens.
class PlayfulPageRoute<T> extends PageRouteBuilder<T> {
  PlayfulPageRoute({required WidgetBuilder builder})
      : super(
          transitionDuration: const Duration(milliseconds: 240),
          reverseTransitionDuration: const Duration(milliseconds: 200),
          pageBuilder: (context, animation, secondaryAnimation) =>
              builder(context),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            final curved = CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
            );
            return FadeTransition(
              opacity: curved,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 0.03),
                  end: Offset.zero,
                ).animate(curved),
                child: child,
              ),
            );
          },
        );
}
