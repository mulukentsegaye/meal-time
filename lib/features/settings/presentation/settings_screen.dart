import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meal_time/core/providers/app_providers.dart';
import 'package:meal_time/core/theme/app_colors.dart';
import 'package:meal_time/core/widgets/app_card.dart';
import 'package:meal_time/core/widgets/status_pill.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(userProfileProvider);
    final permAsync = ref.watch(permissionStatusProvider);
    final profile = profileAsync.asData?.value;
    final perm = permAsync.asData?.value;

    final theme = Theme.of(context);
    final semantic = context.semanticColors;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          _SectionLabel(label: 'Appearance'),
          const SizedBox(height: 8),
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              secondary: Icon(
                profile?.isDarkMode == true
                    ? Icons.dark_mode_outlined
                    : Icons.light_mode_outlined,
                color: theme.colorScheme.primary,
              ),
              title: Text(
                'Dark Theme',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Text(
                'Deep slate surface for low-light evening check-offs',
                style: theme.textTheme.bodySmall,
              ),
              value: profile?.isDarkMode ?? false,
              onChanged: (value) {
                HapticFeedback.selectionClick();
                ref.read(weightRepositoryProvider).setDarkMode(value);
              },
            ),
          ),
          const SizedBox(height: 20),
          _SectionLabel(label: 'Notifications & Alerts'),
          const SizedBox(height: 8),
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Notification Permissions',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Required on Android 13+ and iOS for scheduled alerts.',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    StatusPill(
                      label: perm == null
                          ? 'Checking...'
                          : (perm.needsAction ? 'Needs Setup' : 'Ready'),
                      tone: perm == null
                          ? StatusPillTone.neutral
                          : (perm.needsAction
                              ? StatusPillTone.amber
                              : StatusPillTone.emerald),
                    ),
                  ],
                ),
                if (perm != null) ...[
                  const SizedBox(height: 12),
                  _PermissionRow(
                    label: 'Post Notifications',
                    granted: perm.notificationsGranted,
                  ),
                  const SizedBox(height: 6),
                  _PermissionRow(
                    label: 'Exact Alarm Schedule',
                    granted: perm.exactAlarmsGranted,
                  ),
                ],
                const SizedBox(height: 12),
                Row(
                  children: [
                    if (perm?.needsAction == true) ...[
                      Expanded(
                        child: FilledButton(
                          onPressed: () async {
                            await ref
                                .read(permissionStatusProvider.notifier)
                                .requestPermissions();
                          },
                          child: const Text('Grant Permissions'),
                        ),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: semantic.border),
                        ),
                        onPressed: () async {
                          HapticFeedback.lightImpact();
                          await ref
                              .read(notificationServiceProvider)
                              .showTestNotification();
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Test notification triggered.'),
                              ),
                            );
                          }
                        },
                        icon: const Icon(Icons.notifications_none_rounded,
                            size: 18),
                        label: const Text('Send Test Notification'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              secondary: Icon(
                Icons.water_drop_outlined,
                color: theme.colorScheme.primary,
              ),
              title: Text(
                'Water-Window Reminders',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Text(
                'Schedule daily alerts for your 6 safe hydration windows',
                style: theme.textTheme.bodySmall,
              ),
              value: profile?.waterRemindersEnabled ?? false,
              onChanged: (value) {
                HapticFeedback.selectionClick();
                ref
                    .read(mealTimeControllerProvider)
                    .toggleWaterReminders(value);
              },
            ),
          ),
          const SizedBox(height: 20),
          _SectionLabel(label: 'Routine Data'),
          const SizedBox(height: 8),
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Reset to Defaults',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Restores the 6 default meals (~2,900 kcal), 6 hydration windows, and Mon/Wed/Fri workout. Weigh-in history is preserved.',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: theme.colorScheme.error,
                    side: BorderSide(
                      color: theme.colorScheme.error.withValues(alpha: 0.4),
                    ),
                  ),
                  onPressed: () => _confirmReset(context, ref),
                  child: const Text('Reset'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _SectionLabel(label: 'Storage & Sync'),
          const SizedBox(height: 8),
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Icon(
                  Icons.offline_pin_outlined,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Local-First SQLite Active',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'All meals, water logs, workouts, and weigh-ins stay offline on your device with sync-ready UUID & timestamp metadata.',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmReset(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset routine to defaults?'),
        content: const Text(
          'This restores the 6 default meals, 6 hydration windows, and 6 workout exercises, and refreshes your reminders. Your weight log history will stay intact.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Reset Defaults'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.read(mealTimeControllerProvider).resetToDefaults();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Default routine & reminders restored.')),
        );
      }
    }
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    return Text(
      label.toUpperCase(),
      style: theme.textTheme.labelSmall?.copyWith(
        color: semantic.textSecondary,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.8,
      ),
    );
  }
}

class _PermissionRow extends StatelessWidget {
  const _PermissionRow({
    required this.label,
    required this.granted,
  });

  final String label;
  final bool granted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    return Row(
      children: [
        Icon(
          granted ? Icons.check_circle_rounded : Icons.error_outline_rounded,
          size: 16,
          color: granted
              ? semantic.completedForeground
              : semantic.warningForeground,
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurface,
            fontWeight: FontWeight.w500,
          ),
        ),
        const Spacer(),
        Text(
          granted ? 'Granted' : 'Pending',
          style: theme.textTheme.labelSmall?.copyWith(
            color: granted
                ? semantic.completedForeground
                : semantic.warningForeground,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
