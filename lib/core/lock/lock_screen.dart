import 'package:material_ui/material_ui.dart';

import '../theme/app_palette.dart';
import '../widgets/mood_character.dart';
import '../widgets/playful_widgets.dart';
import 'lock_controller.dart';

/// Playful, privacy-first biometric/PIN lock gate shown on open and after 60s
/// in the background.
class LockScreen extends StatelessWidget {
  const LockScreen({
    super.key,
    required this.controller,
  });

  final LockController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppColors.of(context);
    final brightness = theme.brightness;

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final message = controller.statusMessage;

        return Scaffold(
          backgroundColor: palette.canvas,
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Small privacy sticker pill
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 7,
                        ),
                        decoration: ShapeDecoration(
                          color: AppPalette.softTint(
                            AppPalette.lavender,
                            brightness,
                          ),
                          shape: StadiumBorder(
                            side: BorderSide(
                              color: AppPalette.lavender.withValues(alpha: 0.55),
                              width: 1.2,
                            ),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.lock_rounded,
                              size: 14,
                              color: palette.ink,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Private · On-device encrypted',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: palette.ink,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),
                      // Expressive geometric character cluster
                      const CharacterCluster(scale: 1.05),
                      const SizedBox(height: 22),
                      Text(
                        'Personal\nPhone App',
                        style: theme.textTheme.displaySmall,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Your private space for thoughts, notes, and quiet reflection. Locked safely on this phone.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: palette.inkMuted,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 28),
                      if (message != null) ...[
                        PlayfulCard(
                          color: controller.isUnavailable
                              ? AppPalette.softTint(AppPalette.coral, brightness)
                              : AppPalette.softTint(AppPalette.yellow, brightness),
                          borderColor: controller.isUnavailable
                              ? AppPalette.coral
                              : AppPalette.yellow,
                          padding: const EdgeInsets.all(14),
                          radius: 20,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                controller.isUnavailable
                                    ? Icons.security_rounded
                                    : Icons.info_outline_rounded,
                                size: 20,
                                color: palette.ink,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  message,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: palette.ink,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                      ],
                      PillActionButton(
                        label: 'Unlock my space',
                        icon: Icons.fingerprint_rounded,
                        isLoading: controller.isAuthenticating,
                        onPressed:
                            controller.isAuthenticating ? null : controller.unlock,
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Fingerprint, face unlock, or device PIN supported',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: palette.inkMuted,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
