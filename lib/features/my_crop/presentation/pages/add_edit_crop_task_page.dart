import 'package:flutter/material.dart';
import 'package:krishi_sech/app/theme/app_colors.dart';
import 'package:krishi_sech/features/my_crop/domain/entities/crop.dart';
import 'package:krishi_sech/features/my_crop/domain/entities/crop_task.dart';
import 'package:krishi_sech/features/my_crop/presentation/crop_asset.dart';
import 'package:krishi_sech/features/my_crop/presentation/crop_labels.dart';
import 'package:krishi_sech/features/my_crop/presentation/crop_scope.dart';
import 'package:krishi_sech/features/my_crop/presentation/crop_task_labels.dart';
import 'package:krishi_sech/features/my_crop/presentation/crop_task_scope.dart';
import 'package:krishi_sech/l10n/l10n.dart';
import 'package:krishi_sech/shared/presentation/widgets/responsive_content.dart';
import 'package:krishi_sech/shared/presentation/widgets/app_pressable.dart';

class AddEditCropTaskPage extends StatefulWidget {
  const AddEditCropTaskPage({this.taskId, this.initialDate, super.key});

  final String? taskId;
  final DateTime? initialDate;

  @override
  State<AddEditCropTaskPage> createState() => _AddEditCropTaskPageState();
}

class _AddEditCropTaskPageState extends State<AddEditCropTaskPage> {
  final _formKey = GlobalKey<FormState>();
  final _notesController = TextEditingController();
  String? _cropId;
  CropTaskReminderType? _type;
  DateTime? _dueDate;
  TaskReminderTime _reminderTime = TaskReminderTime.atDueTime;
  CropTask? _existing;
  bool _saving = false;

  bool get _isEditing => widget.taskId != null;

  @override
  void initState() {
    super.initState();
    final initialDate = widget.initialDate;
    _dueDate = initialDate == null
        ? null
        : DateTime(initialDate.year, initialDate.month, initialDate.day, 7);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_isEditing && _existing == null) {
      _existing = CropTaskScope.of(context).taskById(widget.taskId!);
      final task = _existing;
      if (task != null) {
        _cropId = task.cropId;
        _type = task.type;
        _dueDate = task.dueDate;
        _reminderTime = task.reminderTime;
        _notesController.text = task.notes ?? '';
      }
    }
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final result = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 3650)),
    );
    if (result != null) {
      final current = _dueDate;
      setState(
        () => _dueDate = DateTime(
          result.year,
          result.month,
          result.day,
          current?.hour ?? 7,
          current?.minute ?? 0,
        ),
      );
    }
  }

  Future<void> _pickTime() async {
    final result = await showTimePicker(
      context: context,
      initialTime: _dueDate == null
          ? const TimeOfDay(hour: 7, minute: 0)
          : TimeOfDay.fromDateTime(_dueDate!),
    );
    if (result == null || _dueDate == null) return;
    setState(
      () => _dueDate = DateTime(
        _dueDate!.year,
        _dueDate!.month,
        _dueDate!.day,
        result.hour,
        result.minute,
      ),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final controller = CropTaskScope.of(context);
    final now = DateTime.now();
    final notes = _notesController.text.trim();
    if (_existing == null) {
      await controller.addTask(
        CropTask(
          id: 'task-${now.microsecondsSinceEpoch}',
          cropId: _cropId!,
          type: _type!,
          dueDate: _dueDate!,
          notes: notes.isEmpty ? null : notes,
          reminderTime: _reminderTime,
          createdAt: now,
          updatedAt: now,
        ),
      );
    } else {
      await controller.updateTask(
        _existing!.copyWith(
          cropId: _cropId,
          type: _type,
          dueDate: _dueDate,
          notes: notes,
          isCustomized: true,
          reminderTime: _reminderTime,
        ),
      );
    }
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final crops = CropScope.of(context).savedCrops;
    final selectedCrop = _cropId == null
        ? null
        : CropScope.of(context).cropById(_cropId!);
    final canSave =
        !_saving && _cropId != null && _type != null && _dueDate != null;
    return Scaffold(
      backgroundColor: AppColors.lightBackground,
      appBar: AppBar(
        title: Text(_isEditing ? context.l10n.editTask : context.l10n.addTask),
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
      ),
      body: SafeArea(
        top: false,
        child: Form(
          key: _formKey,
          child: ListView(
            key: const Key('task_form_scroll_view'),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.only(bottom: 30),
            children: [
              ResponsiveContent(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (selectedCrop != null) ...[
                      _TaskCropContext(crop: selectedCrop),
                      const SizedBox(height: 11),
                    ],
                    _TaskFormSection(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _TaskSectionLabel(
                            icon: Icons.eco_outlined,
                            label: context.l10n.cropName,
                          ),
                          const SizedBox(height: 8),
                          DropdownButtonFormField<String>(
                            key: const Key('task_crop_field'),
                            initialValue: _cropId,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              prefixIcon: Icon(Icons.grass_rounded),
                            ),
                            items: crops
                                .map(
                                  (crop) => DropdownMenuItem(
                                    key: ValueKey(
                                      'task_crop_option_${crop.id}',
                                    ),
                                    value: crop.id,
                                    child: Text(cropKindLabel(context, crop)),
                                  ),
                                )
                                .toList(),
                            onChanged: (value) =>
                                setState(() => _cropId = value),
                            validator: (value) => value == null
                                ? context.l10n.selectCropForTask
                                : null,
                          ),
                          const SizedBox(height: 12),
                          _TaskSectionLabel(
                            icon: _taskIcon(_type),
                            label: context.l10n.taskType,
                          ),
                          const SizedBox(height: 8),
                          _TaskTypeSelector(
                            value: _type,
                            onChanged: (value) => setState(() => _type = value),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 11),
                    _TaskFormSection(
                      child: _TaskDateTimeSection(
                        dueDate: _dueDate,
                        onPickDate: _pickDate,
                        onPickTime: _dueDate == null ? null : _pickTime,
                      ),
                    ),
                    const SizedBox(height: 11),
                    _TaskFormSection(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _TaskSectionLabel(
                            icon: Icons.notifications_active_outlined,
                            label: context.l10n.reminderTime,
                          ),
                          const SizedBox(height: 5),
                          Text(
                            _reminderHelp(context),
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
                                ),
                          ),
                          const SizedBox(height: 9),
                          DropdownButtonFormField<TaskReminderTime>(
                            key: const Key('task_reminder_time_field'),
                            initialValue: _reminderTime,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              prefixIcon: Icon(
                                Icons.notifications_none_rounded,
                              ),
                            ),
                            items: TaskReminderTime.values
                                .map(
                                  (reminder) => DropdownMenuItem(
                                    value: reminder,
                                    child: Text(
                                      taskReminderTimeLabel(context, reminder),
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (value) => setState(
                              () => _reminderTime = value ?? _reminderTime,
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            key: const Key('task_notes_field'),
                            controller: _notesController,
                            minLines: 2,
                            maxLines: 4,
                            textInputAction: TextInputAction.newline,
                            decoration: InputDecoration(
                              labelText: context.l10n.taskNotes,
                              alignLabelWithHint: true,
                              prefixIcon: const Padding(
                                padding: EdgeInsets.only(bottom: 28),
                                child: Icon(Icons.notes_rounded),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    AppPressable(
                      enabled: canSave,
                      haptic: AppPressableHaptic.medium,
                      child: FilledButton.icon(
                        key: const Key('save_task_button'),
                        onPressed: canSave ? _save : null,
                        icon: _saving
                            ? const SizedBox.square(
                                dimension: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.check_rounded),
                        label: Text(context.l10n.saveTask),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primaryDark,
                          minimumSize: const Size.fromHeight(54),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TaskTypeSelector extends StatelessWidget {
  const _TaskTypeSelector({required this.value, required this.onChanged});

  final CropTaskReminderType? value;
  final ValueChanged<CropTaskReminderType> onChanged;

  @override
  Widget build(BuildContext context) => FormField<CropTaskReminderType>(
    key: const Key('task_type_field'),
    initialValue: value,
    validator: (selected) =>
        selected == null ? context.l10n.selectTaskType : null,
    builder: (field) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            const gap = 8.0;
            final itemWidth = (constraints.maxWidth - gap) / 2;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: CropTaskReminderType.values.map((type) {
                final selected = value == type;
                return SizedBox(
                  width: itemWidth,
                  child: AppPressable(
                    key: ValueKey('task_type_option_${type.name}'),
                    haptic: AppPressableHaptic.selection,
                    onTap: () {
                      field.didChange(type);
                      onChanged(type);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 140),
                      constraints: const BoxConstraints(minHeight: 56),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: selected
                            ? const Color(0xFFE6F4E9)
                            : const Color(0xFFF9FBF9),
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(
                          color: selected
                              ? AppColors.primary
                              : const Color(0xFFDDE7DF),
                          width: selected ? 1.5 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            _taskIcon(type),
                            size: 22,
                            color: selected
                                ? AppColors.primaryDark
                                : AppColors.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              cropTaskReminderLabel(context, type),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.labelLarge
                                  ?.copyWith(
                                    color: selected
                                        ? AppColors.primaryDark
                                        : Theme.of(
                                            context,
                                          ).colorScheme.onSurface,
                                    fontWeight: FontWeight.w800,
                                  ),
                            ),
                          ),
                          if (selected)
                            const Icon(
                              Icons.check_circle_rounded,
                              size: 18,
                              color: AppColors.primary,
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            );
          },
        ),
        if (field.hasError) ...[
          const SizedBox(height: 6),
          Text(
            field.errorText!,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.error,
            ),
          ),
        ],
      ],
    ),
  );
}

class _TaskDateTimeSection extends StatelessWidget {
  const _TaskDateTimeSection({
    required this.dueDate,
    required this.onPickDate,
    required this.onPickTime,
  });

  final DateTime? dueDate;
  final VoidCallback onPickDate;
  final VoidCallback? onPickTime;

  @override
  Widget build(BuildContext context) {
    final localizations = MaterialLocalizations.of(context);
    final date = dueDate == null
        ? context.l10n.selectDate
        : localizations.formatMediumDate(dueDate!);
    final time = dueDate == null
        ? _selectTimeLabel(context)
        : localizations.formatTimeOfDay(TimeOfDay.fromDateTime(dueDate!));

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 330;
        final dateControl = _TaskPickerRow(
          key: const Key('task_due_date_field'),
          icon: Icons.calendar_month_outlined,
          label: context.l10n.dueDate,
          value: date,
          onTap: onPickDate,
          compact: !compact,
        );
        final timeControl = _TaskPickerRow(
          key: const Key('task_due_time_field'),
          icon: Icons.schedule_outlined,
          label: context.l10n.dueTime,
          value: time,
          onTap: onPickTime,
          compact: !compact,
        );
        if (compact) {
          return Column(
            children: [
              dateControl,
              const Divider(height: 12, color: Color(0xFFEDF1ED)),
              timeControl,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: dateControl),
            const SizedBox(width: 10),
            Expanded(child: timeControl),
          ],
        );
      },
    );
  }
}

class _TaskCropContext extends StatelessWidget {
  const _TaskCropContext({required this.crop});

  final Crop crop;

  @override
  Widget build(BuildContext context) => Container(
    key: const Key('task_crop_context'),
    padding: const EdgeInsets.fromLTRB(10, 8, 14, 8),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [Color(0xFFF0F8F1), Color(0xFFE4F2E7)],
      ),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      children: [
        SizedBox(
          width: 64,
          height: 64,
          child: Image.asset(
            cropAssetPath(crop.kind),
            key: ValueKey('task_crop_asset_${crop.kind.name}'),
            fit: BoxFit.contain,
            filterQuality: FilterQuality.medium,
          ),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                cropKindLabel(context, crop),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppColors.primaryDark,
                  fontWeight: FontWeight.w900,
                ),
              ),
              if (crop.variety.trim().isNotEmpty) ...[
                const SizedBox(height: 1),
                Text(
                  crop.variety,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
              const SizedBox(height: 3),
              Text(
                growthStageLabel(context, crop.growthStage),
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _TaskFormSection extends StatelessWidget {
  const _TaskFormSection({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0B174E2C),
          blurRadius: 12,
          offset: Offset(0, 4),
        ),
      ],
    ),
    child: child,
  );
}

class _TaskSectionLabel extends StatelessWidget {
  const _TaskSectionLabel({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, size: 21, color: AppColors.primary),
      const SizedBox(width: 8),
      Expanded(
        child: Text(
          label,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
            color: AppColors.primaryDark,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    ],
  );
}

class _TaskPickerRow extends StatelessWidget {
  const _TaskPickerRow({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
    this.compact = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback? onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 0 : 2,
          vertical: compact ? 4 : 7,
        ),
        child: compact
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEAF5EC),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(icon, color: AppColors.primary, size: 21),
                  ),
                  const SizedBox(height: 7),
                  Text(label, style: Theme.of(context).textTheme.labelMedium),
                  const SizedBox(height: 1),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: onTap == null
                          ? Theme.of(context).disabledColor
                          : AppColors.primaryDark,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              )
            : Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEAF5EC),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(icon, color: AppColors.primary, size: 22),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          label,
                          style: Theme.of(context).textTheme.labelMedium,
                        ),
                        Text(
                          value,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodyLarge
                              ?.copyWith(
                                color: onTap == null
                                    ? Theme.of(context).disabledColor
                                    : AppColors.primaryDark,
                                fontWeight: FontWeight.w800,
                              ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: onTap == null
                        ? Theme.of(context).disabledColor
                        : AppColors.primary,
                  ),
                ],
              ),
      ),
    ),
  );
}

String _selectTimeLabel(BuildContext context) =>
    switch (Localizations.localeOf(context).languageCode) {
      'bn' => 'সময় নির্বাচন করুন',
      'hi' => 'समय चुनें',
      _ => 'Select time',
    };

IconData _taskIcon(CropTaskReminderType? type) => switch (type) {
  CropTaskReminderType.irrigation => Icons.water_drop_outlined,
  CropTaskReminderType.fertilizer => Icons.eco_outlined,
  CropTaskReminderType.pestInspection => Icons.bug_report_outlined,
  CropTaskReminderType.harvest => Icons.agriculture_outlined,
  null => Icons.checklist_rounded,
};

String _reminderHelp(BuildContext context) =>
    switch (Localizations.localeOf(context).languageCode) {
      'bn' => 'কাজের সময়ের আগে একটি স্থানীয় রিমাইন্ডার পান।',
      'hi' => 'कार्य के समय से पहले स्थानीय रिमाइंडर पाएं।',
      _ => 'Get a local reminder before this task is due.',
    };
