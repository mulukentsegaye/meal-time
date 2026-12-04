import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meal_time/core/providers/app_providers.dart';
import 'package:meal_time/core/theme/app_colors.dart';
import 'package:meal_time/core/widgets/app_card.dart';

/// First-run onboarding banner prompting Android 13+ notification and exact alarm permissions.
class PermissionOnboardingBanner extends ConsumerWidget {
  const PermissionOnboardingBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(userProfileProvider);
    final permAsync = ref.watch(permissionStatusProvider);

    final profile = profileAsync.asData?.value;
    final perm = permAsync.asData?.value;
    if (profile == null || perm == null) return const SizedBox.shrink();
    if (profile.permissionBannerDismissed || !perm.needsAction) {
      return const SizedBox.shrink();
    }

    final theme = Theme.of(context);
    final semantic = context.semanticColors;

    final missingBoth = !perm.notificationsGranted && !perm.exactAlarmsGranted;
    final headline = !perm.notificationsGranted
        ? 'Allow meal & water reminders'
        : 'Enable exact alarm timing';
    final detail = missingBoth
        ? 'Grant notification and exact-alarm permissions so reminders arrive right before meals.'
        : !perm.notificationsGranted
            ? 'Turn on notifications so your 6 daily meals and water windows stay on track.'
            : 'Allow exact alarms on Android so reminders fire reliably on schedule.';

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppCard(
        backgroundColor: semantic.warningSurface,
        borderColor: semantic.warningBorder,
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.notifications_active_outlined,
                  size: 20,
                  color: semantic.warningForeground,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        headline,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        detail,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: semantic.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                  tooltip: 'Dismiss',
                  onPressed: () {
                    ref
                        .read(weightRepositoryProvider)
                        .setPermissionBannerDismissed(true);
                  },
                  icon: Icon(
                    Icons.close_rounded,
                    size: 18,
                    color: semantic.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.tonal(
                style: FilledButton.styleFrom(
                  backgroundColor: theme.colorScheme.surface,
                  foregroundColor: semantic.warningForeground,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                onPressed: () async {
                  await ref
                      .read(permissionStatusProvider.notifier)
                      .requestPermissions();
                },
                child: const Text('Enable Reminders'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
