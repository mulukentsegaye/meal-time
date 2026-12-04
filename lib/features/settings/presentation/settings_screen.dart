import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meal_time/core/providers/app_providers.dart';
import 'package:meal_time/core/theme/app_colors.dart';
import 'package:meal_time/core/utils/time_utils.dart';
import 'package:meal_time/core/widgets/app_card.dart';
import 'package:meal_time/core/widgets/status_pill.dart';
import 'package:meal_time/features/onboarding/presentation/onboarding_screen.dart';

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
          const _SectionLabel(label: 'Appearance'),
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
          const _SectionLabel(label: 'Notifications & Alerts'),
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
                        icon: const Icon(
                          Icons.notifications_none_rounded,
                          size: 18,
                        ),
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
                'Schedule daily alerts for your safe hydration windows',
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
          const _SectionLabel(label: 'Your Routine'),
          const SizedBox(height: 8),
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Column(
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    Icons.water_outlined,
                    color: theme.colorScheme.primary,
                  ),
                  title: Text(
                    'Daily Hydration Goal',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    profile == null
                        ? 'Not set'
                        : '${profile.dailyWaterGoalMl} ml / day',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: profile == null
                      ? null
                      : () => _editWaterGoal(
                            context,
                            ref,
                            profile.dailyWaterGoalMl,
                          ),
                ),
                Divider(color: semantic.border),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  secondary: Icon(
                    Icons.fitness_center_rounded,
                    color: theme.colorScheme.primary,
                  ),
                  title: Text(
                    'Workout Quick-Start Card',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    'Show quick-start strength sessions on Today',
                    style: theme.textTheme.bodySmall,
                  ),
                  value: profile?.workoutEnabled ?? false,
                  onChanged: (value) {
                    HapticFeedback.selectionClick();
                    ref
                        .read(mealTimeControllerProvider)
                        .toggleWorkoutEnabled(value);
                  },
                ),
                if (profile?.workoutEnabled == true) ...[
                  Divider(color: semantic.border),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      Icons.calendar_month_outlined,
                      color: theme.colorScheme.primary,
                    ),
                    title: Text(
                      'Workout Schedule',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      TimeUtils.formatWorkoutDaysSummary(
                        profile!.workoutDays,
                      ),
                      style: theme.textTheme.bodySmall,
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => _editWorkoutDays(
                      context,
                      ref,
                      profile.workoutDays,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 10),
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Redo Personal Setup',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Update your goal, calorie target, meal cadence, or hydration goal. Weigh-in history stays preserved.',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                FilledButton.tonal(
                  onPressed: profile == null
                      ? null
                      : () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => OnboardingScreen(
                                initialProfile: profile,
                                isRedoFromSettings: true,
                              ),
                            ),
                          );
                        },
                  child: const Text('Customize'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const _SectionLabel(label: 'Storage & Sync'),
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

  Future<void> _editWaterGoal(
    BuildContext context,
    WidgetRef ref,
    int currentMl,
  ) async {
    final controller = TextEditingController(text: currentMl.toString());
    final formKey = GlobalKey<FormState>();

    final nextMl = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Daily Hydration Goal'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controller,
            autofocus: true,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(
              labelText: 'Daily Water Target (ml)',
              hintText: '2800',
            ),
            validator: (v) {
              final parsed = int.tryParse(v?.trim() ?? '');
              if (parsed == null || parsed < 1000 || parsed > 6000) {
                return 'Enter between 1000 and 6000 ml';
              }
              return null;
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(null),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState?.validate() ?? false) {
                Navigator.of(ctx).pop(int.parse(controller.text.trim()));
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();

    if (nextMl != null) {
      await ref.read(weightRepositoryProvider).updateWaterGoal(nextMl);
    }
  }

  Future<void> _editWorkoutDays(
    BuildContext context,
    WidgetRef ref,
    List<int> initialDays,
  ) async {
    final selected = initialDays.toSet();
    final saved = await showDialog<List<int>>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) {
          final theme = Theme.of(ctx);
          final semantic = ctx.semanticColors;
          return AlertDialog(
            title: const Text('Workout Days'),
            content: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: List.generate(7, (idx) {
                final day = idx + 1;
                final active = selected.contains(day);
                return FilterChip(
                  label: Text(TimeUtils.weekdayShort(day)),
                  selected: active,
                  selectedColor: semantic.completedSurface,
                  checkmarkColor: semantic.completedForeground,
                  labelStyle: TextStyle(
                    color: active
                        ? semantic.completedForeground
                        : theme.colorScheme.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: (checked) {
                    setState(() {
                      if (!checked && selected.length > 1) {
                        selected.remove(day);
                      } else if (checked) {
                        selected.add(day);
                      }
                    });
                  },
                );
              }),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(null),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () =>
                    Navigator.of(ctx).pop(selected.toList()..sort()),
                child: const Text('Save'),
              ),
            ],
          );
        },
      ),
    );

    if (saved != null) {
      await ref.read(weightRepositoryProvider).updateWorkoutDays(saved);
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
