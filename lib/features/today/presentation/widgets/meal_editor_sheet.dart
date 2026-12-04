import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meal_time/core/domain/models/meal_models.dart';
import 'package:meal_time/core/providers/app_providers.dart';
import 'package:meal_time/core/theme/app_colors.dart';
import 'package:meal_time/core/utils/time_utils.dart';

/// Opens the clean bottom sheet for adding or editing a meal / template.
Future<void> showMealEditorSheet({
  required BuildContext context,
  DailyMealLogModel? existingLog,
  MealTemplateModel? existingTemplate,
  bool defaultApplyEveryDay = false,
  bool allowScopeSelection = true,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => MealEditorSheet(
      existingLog: existingLog,
      existingTemplate: existingTemplate,
      defaultApplyEveryDay: defaultApplyEveryDay,
      allowScopeSelection: allowScopeSelection,
    ),
  );
}

class MealEditorSheet extends ConsumerStatefulWidget {
  const MealEditorSheet({
    super.key,
    this.existingLog,
    this.existingTemplate,
    this.defaultApplyEveryDay = false,
    this.allowScopeSelection = true,
  });

  final DailyMealLogModel? existingLog;
  final MealTemplateModel? existingTemplate;
  final bool defaultApplyEveryDay;
  final bool allowScopeSelection;

  @override
  ConsumerState<MealEditorSheet> createState() => _MealEditorSheetState();
}

class _MealEditorSheetState extends ConsumerState<MealEditorSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _caloriesController;
  late final TextEditingController _descriptionController;
  late TimeOfDay _selectedTime;
  late bool _reminderEnabled;
  late bool _applyEveryDay;
  bool _isSaving = false;

  bool get _isEditing =>
      widget.existingLog != null || widget.existingTemplate != null;

  @override
  void initState() {
    super.initState();
    final log = widget.existingLog;
    final tpl = widget.existingTemplate;

    _titleController = TextEditingController(
      text: log?.title ?? tpl?.title ?? '',
    );
    _caloriesController = TextEditingController(
      text: (log?.calories ?? tpl?.calories ?? 400).toString(),
    );
    _descriptionController = TextEditingController(
      text: log?.description ?? tpl?.description ?? '',
    );
    _selectedTime = TimeOfDay(
      hour: log?.hour ?? tpl?.hour ?? 12,
      minute: log?.minute ?? tpl?.minute ?? 0,
    );
    _reminderEnabled = log?.reminderEnabled ?? tpl?.reminderEnabled ?? true;
    _applyEveryDay = widget.defaultApplyEveryDay;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _caloriesController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
    );
    if (picked != null) {
      setState(() => _selectedTime = picked);
    }
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _isSaving = true);

    final controller = ref.read(mealTimeControllerProvider);
    await controller.saveMeal(
      existingLog: widget.existingLog,
      existingTemplate: widget.existingTemplate,
      applyEveryDay: widget.allowScopeSelection ? _applyEveryDay : true,
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      calories: int.parse(_caloriesController.text.trim()),
      hour: _selectedTime.hour,
      minute: _selectedTime.minute,
      reminderEnabled: _reminderEnabled,
    );

    if (mounted) {
      HapticFeedback.lightImpact();
      Navigator.of(context).pop();
    }
  }

  Future<void> _confirmDelete() async {
    final log = widget.existingLog;
    final tpl = widget.existingTemplate;
    final controller = ref.read(mealTimeControllerProvider);

    if (tpl != null) {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Delete default meal?'),
          content: Text(
            'Remove "${tpl.title}" from your recurring daily routine and today\'s schedule?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Delete'),
            ),
          ],
        ),
      );
      if (confirm == true) {
        await controller.deleteMealTemplateEveryDay(tpl.id);
        if (mounted) Navigator.of(context).pop();
      }
      return;
    }

    if (log != null) {
      if (log.templateId == null) {
        await controller.deleteMealLogForToday(log);
        if (mounted) Navigator.of(context).pop();
        return;
      }

      final choice = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Remove meal'),
          content: Text(
            'Remove "${log.title}" only for today, or delete it from every day?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(null),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop('today'),
              child: const Text('Today Only'),
            ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop('everyday'),
              child: const Text('Every Day'),
            ),
          ],
        ),
      );
      if (choice == 'today') {
        await controller.deleteMealLogForToday(log);
        if (mounted) Navigator.of(context).pop();
      } else if (choice == 'everyday') {
        await controller.deleteMealTemplateEveryDay(log.templateId!);
        if (mounted) Navigator.of(context).pop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 14, 20, 20 + bottomInset),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: semantic.border,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Text(
                    _isEditing ? 'Edit Meal' : 'Add Meal or Snack',
                    style: theme.textTheme.titleLarge,
                  ),
                ),
                if (_isEditing)
                  IconButton(
                    tooltip: 'Delete meal',
                    onPressed: _isSaving ? null : _confirmDelete,
                    icon: Icon(
                      Icons.delete_outline_rounded,
                      color: theme.colorScheme.error,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            if (widget.allowScopeSelection) ...[
              Text(
                'Apply Changes To',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: semantic.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment<bool>(
                    value: false,
                    label: Text('Save for Today Only'),
                  ),
                  ButtonSegment<bool>(
                    value: true,
                    label: Text('Update Default for Every Day'),
                  ),
                ],
                selected: {_applyEveryDay},
                onSelectionChanged: (selection) {
                  setState(() => _applyEveryDay = selection.first);
                },
              ),
              const SizedBox(height: 16),
            ],
            TextFormField(
              controller: _titleController,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Meal Title',
                hintText: 'e.g. Afternoon Snack',
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Enter a meal title' : null,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: _pickTime,
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Time',
                        suffixIcon: Icon(Icons.access_time_rounded, size: 18),
                      ),
                      child: Text(
                        TimeUtils.formatTimeOfDay(
                          _selectedTime.hour,
                          _selectedTime.minute,
                        ),
                        style: theme.textTheme.bodyLarge?.copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _caloriesController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(
                      labelText: 'Calories (kcal)',
                      hintText: '500',
                    ),
                    validator: (v) {
                      final parsed = int.tryParse(v?.trim() ?? '');
                      if (parsed == null || parsed <= 0 || parsed > 5000) {
                        return 'Valid kcal';
                      }
                      return null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _descriptionController,
              minLines: 2,
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Food Description',
                hintText: 'e.g. 2 slices bread + 2 tbsp peanut butter + 1 banana',
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Enter food details'
                  : null,
            ),
            const SizedBox(height: 12),
            Container(
              decoration: BoxDecoration(
                color: semantic.subtleFill,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: semantic.border),
              ),
              child: Material(
                type: MaterialType.transparency,
                borderRadius: BorderRadius.circular(12),
                clipBehavior: Clip.antiAlias,
                child: SwitchListTile.adaptive(
                  value: _reminderEnabled,
                  onChanged: (value) =>
                      setState(() => _reminderEnabled = value),
                  title: Text(
                    'Reminder Notification',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    _reminderEnabled
                        ? 'Scheduled for ${TimeUtils.formatTimeOfDay(_selectedTime.hour, _selectedTime.minute)}'
                        : 'Notification off for this meal',
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            FilledButton(
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: _isSaving ? null : _save,
              child: Text(
                _isSaving
                    ? 'Saving...'
                    : (_isEditing ? 'Save Changes' : 'Add Meal'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
