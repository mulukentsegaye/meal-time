import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:meal_time/core/domain/models/progress_models.dart';
import 'package:meal_time/core/theme/app_colors.dart';
import 'package:meal_time/core/widgets/app_card.dart';

/// 30-day calorie phase selector (Week 1–4 + Custom).
class CaloriePhaseCard extends StatelessWidget {
  const CaloriePhaseCard({
    super.key,
    required this.activePhase,
    required this.customCalories,
    required this.onSelectPhase,
  });

  final CaloriePhase activePhase;
  final int customCalories;
  final void Function(CaloriePhase phase, int? customCalories) onSelectPhase;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '30-Day Calorie Target',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            'Gradually ramp intake over 4 weeks or set a custom target.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: semantic.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: CaloriePhase.values.map((phase) {
              final selected = phase == activePhase;
              final kcal = phase == CaloriePhase.custom
                  ? customCalories
                  : phase.calories;

              return InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () async {
                  HapticFeedback.selectionClick();
                  if (phase == CaloriePhase.custom) {
                    final custom = await _promptCustomCalories(
                      context,
                      customCalories,
                    );
                    if (custom != null) {
                      onSelectPhase(CaloriePhase.custom, custom);
                    }
                  } else {
                    onSelectPhase(phase, null);
                  }
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? semantic.completedSurface
                        : semantic.subtleFill,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color:
                          selected ? semantic.completedBorder : semantic.border,
                      width: selected ? 1.5 : 1,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        phase.label,
                        style: theme.textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: selected
                              ? semantic.completedForeground
                              : theme.colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$kcal kcal',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: selected
                              ? semantic.completedForeground
                              : semantic.textSecondary,
                          fontWeight: FontWeight.w600,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Future<int?> _promptCustomCalories(
    BuildContext context,
    int initialValue,
  ) async {
    final controller = TextEditingController(text: initialValue.toString());
    final formKey = GlobalKey<FormState>();

    final result = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Custom Daily Target'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controller,
            autofocus: true,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(
              labelText: 'Daily Calories (kcal)',
              hintText: '2900',
            ),
            validator: (v) {
              final parsed = int.tryParse(v?.trim() ?? '');
              if (parsed == null || parsed < 1200 || parsed > 6000) {
                return 'Enter between 1200 and 6000 kcal';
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
            child: const Text('Set Target'),
          ),
        ],
      ),
    );
    controller.dispose();
    return result;
  }
}
