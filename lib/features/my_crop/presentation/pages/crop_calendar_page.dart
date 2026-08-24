import 'package:flutter/material.dart';
import 'package:krishi_sech/app/theme/app_motion.dart';
import 'package:krishi_sech/app/router/app_routes.dart';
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

class CropCalendarPage extends StatefulWidget {
  const CropCalendarPage({super.key});

  @override
  State<CropCalendarPage> createState() => _CropCalendarPageState();
}

class _CropCalendarPageState extends State<CropCalendarPage> {
  late DateTime _selectedDate;
  bool _loadStarted = false;
  bool _initialRefreshFinished = false;

  @override
  void initState() {
    super.initState();
    _selectedDate = _dateOnly(DateTime.now());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loadStarted) {
      _loadStarted = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
    }
  }

  Future<void> _refresh() async {
    final cropController = CropScope.of(context);
    final taskController = CropTaskScope.of(context);
    try {
      await cropController.refresh();
      if (!mounted || cropController.savedCrops.isEmpty) return;
      await taskController.refresh();
    } finally {
      if (mounted) setState(() => _initialRefreshFinished = true);
    }
  }

  Future<void> _openAddCrop() async {
    await Navigator.of(context).pushNamed(AppRoutes.addCrop);
    if (mounted) await _refresh();
  }

  void _openAddTask() => Navigator.of(
    context,
  ).pushNamed(AppRoutes.addCropTask, arguments: _selectedDate);

  Future<void> _delete(CropTask task) async {
    final confirmed = await AppMotion.showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.deleteTask),
        content: Text(context.l10n.deleteTaskConfirmation),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await CropTaskScope.of(context).deleteTask(task.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cropController = CropScope.of(context);
    final taskController = CropTaskScope.of(context);

    return Scaffold(
      backgroundColor: AppColors.lightBackground,
      appBar: AppBar(
        title: Text(context.l10n.cropCalendar),
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
      ),
      floatingActionButton: AnimatedBuilder(
        animation: Listenable.merge([cropController, taskController]),
        builder: (context, _) {
          final loading = cropController.isLoading || taskController.isLoading;
          final error = cropController.error ?? taskController.error;
          final selectedTasks = taskController.tasksForDate(_selectedDate);
          if (cropController.savedCrops.isEmpty ||
              selectedTasks.isEmpty ||
              loading ||
              error != null) {
            return const SizedBox.shrink();
          }
          return AppPressable(
            haptic: AppPressableHaptic.medium,
            child: FloatingActionButton.extended(
              key: const Key('add_crop_task_button'),
              onPressed: _openAddTask,
              icon: const Icon(Icons.add),
              label: Text(context.l10n.addTask),
            ),
          );
        },
      ),
      body: SafeArea(
        top: false,
        child: AnimatedBuilder(
          animation: Listenable.merge([cropController, taskController]),
          builder: (context, _) {
            final savedCrops = cropController.savedCrops;
            if (savedCrops.isEmpty &&
                (!_initialRefreshFinished || cropController.isLoading)) {
              return _CalendarMessage(
                key: const Key('crop_calendar_empty_state'),
                icon: Icons.eco_outlined,
                message: context.l10n.noCropsYet,
                buttonLabel: context.l10n.addCrop,
                onPressed: _openAddCrop,
              );
            }
            if (cropController.isLoading) {
              return const Center(child: CircularProgressIndicator());
            }
            if (cropController.error != null) {
              return _CalendarMessage(
                icon: Icons.error_outline,
                message: context.l10n.cropCalendarLoadError,
                buttonLabel: context.l10n.retry,
                onPressed: _refresh,
              );
            }
            if (savedCrops.isEmpty) {
              return _CalendarMessage(
                key: const Key('crop_calendar_empty_state'),
                icon: Icons.eco_outlined,
                message: context.l10n.noCropsYet,
                buttonLabel: context.l10n.addCrop,
                onPressed: _openAddCrop,
              );
            }
            if (taskController.isLoading) {
              return const Center(child: CircularProgressIndicator());
            }
            if (taskController.error != null) {
              return _CalendarMessage(
                icon: Icons.error_outline,
                message: context.l10n.cropCalendarLoadError,
                buttonLabel: context.l10n.retry,
                onPressed: _refresh,
              );
            }

            final selectedTasks = taskController.tasksForDate(_selectedDate);
            return RefreshIndicator(
              onRefresh: _refresh,
              child: ResponsiveContent(
                child: ListView(
                  key: const Key('crop_calendar_scroll_view'),
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(0, 8, 0, 100),
                  children: [
                    _CalendarCropContext(crop: savedCrops.first),
                    const SizedBox(height: 12),
                    _TaskSummary(
                      upcoming: taskController.upcomingTasks.length,
                      completed: taskController.completedTasks.length,
                    ),
                    const SizedBox(height: 12),
                    if (taskController.tasks.isEmpty) ...[
                      Container(
                        key: const Key('crop_calendar_no_tasks_state'),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 11,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF8E8),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.event_available_outlined,
                              color: Color(0xFF9A6710),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                context.l10n.noCropTasksScheduled,
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    _TaskCalendar(
                      selectedDate: _selectedDate,
                      tasks: taskController.tasks,
                      onDateSelected: (date) =>
                          setState(() => _selectedDate = date),
                    ),
                    if (taskController.upcomingTasks.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      _NextTaskCard(task: taskController.upcomingTasks.first),
                    ],
                    const SizedBox(height: 18),
                    _TaskSection(
                      key: const Key('selected_date_tasks'),
                      itemKeyPrefix: 'selected',
                      title: _tasksForDateTitle(context, _selectedDate),
                      tasks: selectedTasks,
                      emptyMessage: context.l10n.noTasksForDate,
                      onToggle: taskController.toggleCompleted,
                      onEdit: (task) => Navigator.of(
                        context,
                      ).pushNamed(AppRoutes.editCropTask, arguments: task.id),
                      onDelete: _delete,
                      onAdd: _openAddTask,
                    ),
                    const SizedBox(height: 18),
                    _TaskSection(
                      title: context.l10n.todaysTasks,
                      tasks: taskController.todaysTasks,
                      emptyMessage: context.l10n.noTasksToday,
                      onToggle: taskController.toggleCompleted,
                      onEdit: (task) => Navigator.of(
                        context,
                      ).pushNamed(AppRoutes.editCropTask, arguments: task.id),
                      onDelete: _delete,
                    ),
                    const SizedBox(height: 18),
                    _TaskSection(
                      title: context.l10n.upcomingCropTasks,
                      tasks: taskController.upcomingTasks,
                      emptyMessage: context.l10n.noUpcomingCropTasks,
                      onToggle: taskController.toggleCompleted,
                      onEdit: (task) => Navigator.of(
                        context,
                      ).pushNamed(AppRoutes.editCropTask, arguments: task.id),
                      onDelete: _delete,
                    ),
                    const SizedBox(height: 18),
                    _TaskSection(
                      title: context.l10n.completedTasks,
                      tasks: taskController.completedTasks,
                      emptyMessage: context.l10n.noCompletedTasks,
                      onToggle: taskController.toggleCompleted,
                      onEdit: (task) => Navigator.of(
                        context,
                      ).pushNamed(AppRoutes.editCropTask, arguments: task.id),
                      onDelete: _delete,
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  static DateTime _dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);
}

class _CalendarCropContext extends StatelessWidget {
  const _CalendarCropContext({required this.crop});

  final Crop crop;

  @override
  Widget build(BuildContext context) => Container(
    key: const Key('crop_calendar_context'),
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
          width: 66,
          height: 66,
          child: Image.asset(
            cropAssetPath(crop.kind),
            key: ValueKey('crop_calendar_asset_${crop.kind.name}'),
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
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              const SizedBox(height: 3),
              Row(
                children: [
                  const Icon(
                    Icons.spa_outlined,
                    size: 15,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      growthStageLabel(context, crop.growthStage),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: AppColors.primaryDark,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _TaskSummary extends StatelessWidget {
  const _TaskSummary({required this.upcoming, required this.completed});

  final int upcoming;
  final int completed;

  @override
  Widget build(BuildContext context) => Row(
    key: const Key('crop_calendar_task_summary'),
    children: [
      Expanded(
        child: _SummaryMetric(
          icon: Icons.schedule_rounded,
          value: upcoming,
          label: context.l10n.upcomingCropTasks,
          color: const Color(0xFF9A6710),
          background: const Color(0xFFFFF6DF),
        ),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: _SummaryMetric(
          icon: Icons.task_alt_rounded,
          value: completed,
          label: context.l10n.completedTasks,
          color: AppColors.primary,
          background: const Color(0xFFEAF5EC),
        ),
      ),
    ],
  );
}

class _SummaryMetric extends StatelessWidget {
  const _SummaryMetric({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
    required this.background,
  });

  final IconData icon;
  final int value;
  final String label;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(17),
    ),
    child: Row(
      children: [
        Icon(icon, color: color, size: 22),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$value',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(
                  context,
                ).textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _NextTaskCard extends StatelessWidget {
  const _NextTaskCard({required this.task});

  final CropTask task;

  @override
  Widget build(BuildContext context) {
    final crop = CropScope.of(context).cropById(task.cropId);
    return Container(
      key: const Key('crop_calendar_next_task'),
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF5EC),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(
              cropTaskReminderIcon(task.type),
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _nextTaskLabel(context),
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  cropTaskReminderLabel(context, task.type),
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: AppColors.primaryDark,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  [
                    if (crop != null) cropKindLabel(context, crop),
                    MaterialLocalizations.of(
                      context,
                    ).formatMediumDate(task.dueDate),
                  ].join(' • '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TaskCalendar extends StatefulWidget {
  const _TaskCalendar({
    required this.selectedDate,
    required this.tasks,
    required this.onDateSelected,
  });

  final DateTime selectedDate;
  final List<CropTask> tasks;
  final ValueChanged<DateTime> onDateSelected;

  @override
  State<_TaskCalendar> createState() => _TaskCalendarState();
}

class _TaskCalendarState extends State<_TaskCalendar> {
  late DateTime _visibleMonth;

  @override
  void initState() {
    super.initState();
    _visibleMonth = DateTime(
      widget.selectedDate.year,
      widget.selectedDate.month,
    );
  }

  void _changeMonth(int delta) {
    setState(() {
      _visibleMonth = DateUtils.addMonthsToMonthDate(_visibleMonth, delta);
    });
  }

  void _goToToday() {
    final today = DateTime.now();
    final date = DateTime(today.year, today.month, today.day);
    setState(() => _visibleMonth = DateTime(date.year, date.month));
    widget.onDateSelected(date);
  }

  bool _hasTasks(DateTime date) =>
      widget.tasks.any((task) => DateUtils.isSameDay(task.dueDate, date));

  @override
  Widget build(BuildContext context) {
    final localizations = MaterialLocalizations.of(context);
    final firstDayIndex = localizations.firstDayOfWeekIndex;
    final weekdays = List.generate(
      7,
      (index) => localizations.narrowWeekdays[(firstDayIndex + index) % 7],
    );
    final firstOfMonth = DateTime(_visibleMonth.year, _visibleMonth.month);
    final leadingDays = (firstOfMonth.weekday % 7 - firstDayIndex + 7) % 7;
    final firstCell = firstOfMonth.subtract(Duration(days: leadingDays));

    return Container(
      key: const Key('crop_task_calendar'),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D174E2C),
            blurRadius: 14,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 5, 10, 8),
        child: Column(
          children: [
            Row(
              children: [
                IconButton(
                  key: const Key('calendar_previous_month'),
                  onPressed: () => _changeMonth(-1),
                  icon: const Icon(Icons.chevron_left),
                ),
                Expanded(
                  child: Text(
                    localizations.formatMonthYear(_visibleMonth),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.primaryDark,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                TextButton(
                  key: const Key('calendar_today_button'),
                  onPressed: _goToToday,
                  child: Text(context.l10n.today),
                ),
                IconButton(
                  key: const Key('calendar_next_month'),
                  onPressed: () => _changeMonth(1),
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 7,
              childAspectRatio: 0.93,
              children: [
                ...weekdays.map(
                  (day) => Center(
                    child: Text(
                      day,
                      style: Theme.of(context).textTheme.labelMedium,
                    ),
                  ),
                ),
                ...List.generate(42, (index) {
                  final date = firstCell.add(Duration(days: index));
                  final inMonth = date.month == _visibleMonth.month;
                  final selected = DateUtils.isSameDay(
                    date,
                    widget.selectedDate,
                  );
                  final today = DateUtils.isSameDay(date, DateTime.now());
                  final hasTasks = _hasTasks(date);
                  return AppPressable(
                    key: ValueKey(
                      'calendar_day_${date.year}_${date.month}_${date.day}',
                    ),
                    haptic: AppPressableHaptic.selection,
                    onTap: () => widget.onDateSelected(date),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 30,
                          height: 30,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: selected ? AppColors.primary : null,
                            border: !selected && today
                                ? Border.all(
                                    color: AppColors.primary,
                                    width: 1.5,
                                  )
                                : null,
                          ),
                          child: Text(
                            '${date.day}',
                            style: TextStyle(
                              color: selected
                                  ? Colors.white
                                  : inMonth
                                  ? null
                                  : Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant
                                        .withValues(alpha: 0.45),
                              fontWeight: selected ? FontWeight.w700 : null,
                            ),
                          ),
                        ),
                        SizedBox(
                          height: 5,
                          child: hasTasks
                              ? Container(
                                  key: ValueKey(
                                    'task_indicator_${date.year}_${date.month}_${date.day}',
                                  ),
                                  width: 5,
                                  height: 5,
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? AppColors.primaryDark
                                        : AppColors.primary,
                                    shape: BoxShape.circle,
                                  ),
                                )
                              : null,
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TaskSection extends StatelessWidget {
  const _TaskSection({
    required this.title,
    required this.tasks,
    required this.emptyMessage,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
    this.onAdd,
    this.itemKeyPrefix = 'task',
    super.key,
  });

  final String title;
  final List<CropTask> tasks;
  final String emptyMessage;
  final ValueChanged<String> onToggle;
  final ValueChanged<CropTask> onEdit;
  final ValueChanged<CropTask> onDelete;
  final VoidCallback? onAdd;
  final String itemKeyPrefix;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          color: AppColors.primaryDark,
          fontWeight: FontWeight.w900,
        ),
      ),
      const SizedBox(height: 8),
      if (tasks.isEmpty)
        _EmptyTasks(message: emptyMessage, onAdd: onAdd)
      else
        ...tasks.map(
          (task) => _CropTaskTile(
            widgetKey: ValueKey('${itemKeyPrefix}_${task.id}'),
            task: task,
            onToggle: () => onToggle(task.id),
            onEdit: () => onEdit(task),
            onDelete: () => onDelete(task),
          ),
        ),
    ],
  );
}

class _CropTaskTile extends StatelessWidget {
  const _CropTaskTile({
    required this.task,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
    this.widgetKey,
  });

  final CropTask task;
  final VoidCallback onToggle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final Key? widgetKey;

  @override
  Widget build(BuildContext context) {
    final crop = CropScope.of(context).cropById(task.cropId);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: task.isCompleted ? const Color(0xFFF7F9F7) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x09174E2C),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(6, 7, 4, 7),
        child: Row(
          children: [
            Checkbox(value: task.isCompleted, onChanged: (_) => onToggle()),
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: task.isCompleted
                    ? const Color(0xFFE9EEEA)
                    : AppColors.lightGreen,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                cropTaskReminderIcon(task.type),
                color: task.isCompleted
                    ? Theme.of(context).colorScheme.onSurfaceVariant
                    : AppColors.primary,
                size: 22,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: AppPressable(
                key: widgetKey ?? ValueKey('crop_task_${task.id}'),
                onTap: onEdit,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        cropTaskReminderLabel(context, task.type),
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          decoration: task.isCompleted
                              ? TextDecoration.lineThrough
                              : null,
                          color: task.isCompleted
                              ? Theme.of(context).colorScheme.onSurfaceVariant
                              : AppColors.primaryDark,
                        ),
                      ),
                      Text(
                        [
                          if (crop != null) cropKindLabel(context, crop),
                          MaterialLocalizations.of(
                            context,
                          ).formatMediumDate(task.dueDate),
                          if (task.isCompleted) context.l10n.taskCompleted,
                        ].join(' • '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      if ((task.notes ?? '').isNotEmpty)
                        Text(
                          task.notes!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                    ],
                  ),
                ),
              ),
            ),
            IconButton(
              key: ValueKey('edit_task_${task.id}'),
              tooltip: context.l10n.editTask,
              onPressed: onEdit,
              icon: const Icon(Icons.edit_outlined, size: 20),
            ),
            IconButton(
              key: ValueKey('delete_task_${task.id}'),
              tooltip: context.l10n.deleteTask,
              onPressed: onDelete,
              icon: const Icon(Icons.delete_outline, size: 20),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyTasks extends StatelessWidget {
  const _EmptyTasks({required this.message, this.onAdd});
  final String message;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Container(
        key: onAdd == null ? null : const Key('selected_day_empty_message'),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
        decoration: BoxDecoration(
          color: AppColors.lightGreen.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.event_available_outlined,
              color: AppColors.primary,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
          ],
        ),
      ),
      if (onAdd != null) ...[
        const SizedBox(height: 10),
        AppPressable(
          haptic: AppPressableHaptic.medium,
          child: FilledButton.icon(
            key: const Key('add_crop_task_button'),
            onPressed: onAdd,
            icon: const Icon(Icons.add_rounded),
            label: Text(context.l10n.addTask),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(50),
              backgroundColor: AppColors.primaryDark,
            ),
          ),
        ),
      ],
    ],
  );
}

class _CalendarMessage extends StatelessWidget {
  const _CalendarMessage({
    required this.icon,
    required this.message,
    required this.buttonLabel,
    required this.onPressed,
    super.key,
  });

  final IconData icon;
  final String message;
  final String buttonLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 52, color: AppColors.primary),
          const SizedBox(height: 14),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 18),
          AppPressable(
            child: FilledButton.icon(
              onPressed: onPressed,
              icon: const Icon(Icons.add),
              label: Text(buttonLabel),
            ),
          ),
        ],
      ),
    ),
  );
}

String _tasksForDateTitle(BuildContext context, DateTime date) {
  final formatted = MaterialLocalizations.of(context).formatMediumDate(date);
  return switch (Localizations.localeOf(context).languageCode) {
    'bn' => '$formatted-এর কাজ',
    'hi' => '$formatted के कार्य',
    _ => 'Tasks for $formatted',
  };
}

String _nextTaskLabel(BuildContext context) =>
    switch (Localizations.localeOf(context).languageCode) {
      'bn' => 'পরবর্তী কাজ',
      'hi' => 'अगला कार्य',
      _ => 'Next Task',
    };
