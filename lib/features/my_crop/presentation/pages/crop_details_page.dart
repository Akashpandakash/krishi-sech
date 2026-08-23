import 'package:flutter/material.dart';
import 'package:krishi_sech/app/theme/app_motion.dart';
import 'package:flutter/services.dart';
import 'package:krishi_sech/app/router/app_routes.dart';
import 'package:krishi_sech/app/theme/app_colors.dart';
import 'package:krishi_sech/features/disease_scan/data/repositories/image_picker_repository.dart';
import 'package:krishi_sech/features/disease_scan/presentation/pages/disease_scan_page.dart';
import 'package:krishi_sech/features/my_crop/data/datasources/local_crop_health_photo_store.dart';
import 'package:krishi_sech/features/my_crop/domain/entities/crop.dart';
import 'package:krishi_sech/features/my_crop/domain/entities/crop_task.dart';
import 'package:krishi_sech/features/my_crop/presentation/crop_labels.dart';
import 'package:krishi_sech/features/my_crop/presentation/crop_asset.dart';
import 'package:krishi_sech/features/my_crop/presentation/controllers/crop_controller.dart';
import 'package:krishi_sech/features/my_crop/presentation/crop_scope.dart';
import 'package:krishi_sech/features/my_crop/presentation/crop_task_labels.dart';
import 'package:krishi_sech/features/my_crop/presentation/crop_task_scope.dart';
import 'package:krishi_sech/features/my_crop/presentation/pages/add_edit_crop_health_record_page.dart';
import 'package:krishi_sech/l10n/l10n.dart';
import 'package:krishi_sech/shared/presentation/widgets/app_pressable.dart';
import 'package:krishi_sech/shared/presentation/widgets/responsive_content.dart';

class CropDetailsPage extends StatelessWidget {
  const CropDetailsPage({required this.cropId, super.key});

  final String cropId;

  Future<void> _edit(BuildContext context, CropController controller) async {
    final updated = await Navigator.of(
      context,
    ).pushNamed<bool>(AppRoutes.editCrop, arguments: cropId);
    if (updated != true || !context.mounted) return;
    // The shared controller is updated before the route returns. Reading it
    // here also guards against a removed crop without issuing a duplicate GET.
    controller.cropById(cropId);
  }

  Future<void> _scanDisease(BuildContext context, Crop crop) async {
    final source = await AppMotion.showBottomSheet<_DiseaseImageSource>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                context.l10n.scanCrop,
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt_outlined),
                title: Text(context.l10n.takePhoto),
                onTap: () =>
                    Navigator.pop(sheetContext, _DiseaseImageSource.camera),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: Text(context.l10n.chooseFromGallery),
                onTap: () =>
                    Navigator.pop(sheetContext, _DiseaseImageSource.gallery),
              ),
              TextButton(
                onPressed: () => Navigator.pop(sheetContext),
                child: Text(context.l10n.cancel),
              ),
            ],
          ),
        ),
      ),
    );
    if (source == null || !context.mounted) return;
    try {
      final picker = ImagePickerRepository();
      final selected = source == _DiseaseImageSource.camera
          ? await picker.takePhoto()
          : await picker.chooseFromGallery();
      if (selected == null) return;
      final savedPath = await const LocalCropHealthPhotoStore().savePhoto(
        selected,
      );
      if (!context.mounted) return;
      await Navigator.of(context).pushNamed(
        AppRoutes.diseasePreview,
        arguments: DiseaseScanImageArguments(
          imagePath: savedPath,
          cropId: crop.id,
          cropName: cropKindLabel(context, crop),
        ),
      );
    } on PlatformException catch (error) {
      if (!context.mounted) return;
      final denied =
          error.code.toLowerCase().contains('denied') ||
          error.code.toLowerCase().contains('permission');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            denied
                ? context.l10n.imagePermissionDenied
                : context.l10n.imageCouldNotBeOpened,
          ),
        ),
      );
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.imageCouldNotBeOpened)),
      );
    }
  }

  Future<void> _delete(BuildContext context, Crop crop) async {
    final cropController = CropScope.of(context);
    final taskController = CropTaskScope.of(context);
    final deleted = await AppMotion.showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => _DeleteCropDialog(
        onDelete: () async {
          final removed = await cropController.deleteCrop(crop.id);
          if (!removed) return false;
          await taskController.removeTasksForDeletedCrop(crop.id);
          return true;
        },
      ),
    );
    if (deleted == true && context.mounted) Navigator.of(context).pop(true);
  }

  Future<void> _updateHealth(BuildContext context, Crop crop) async {
    final value = await AppMotion.showDialog<CropHealth>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(context.l10n.healthStatus),
        children: CropHealth.values
            .map(
              (health) => SimpleDialogOption(
                onPressed: () => Navigator.pop(context, health),
                child: Text(cropHealthLabel(context, health)),
              ),
            )
            .toList(),
      ),
    );
    if (value != null && context.mounted) {
      await CropScope.of(context).setHealth(crop.id, value);
    }
  }

  Future<void> _updateStage(BuildContext context, Crop crop) async {
    final value = await AppMotion.showDialog<GrowthStage>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(context.l10n.updateGrowthStage),
        children: GrowthStage.values
            .map(
              (stage) => SimpleDialogOption(
                onPressed: () => Navigator.pop(context, stage),
                child: Text(growthStageLabel(context, stage)),
              ),
            )
            .toList(),
      ),
    );
    if (value != null && context.mounted) {
      await CropScope.of(context).setGrowthStage(crop.id, value);
    }
  }

  Future<void> _deleteTask(BuildContext context, CropTask task) async {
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
    if (confirmed == true && context.mounted) {
      await CropTaskScope.of(context).deleteTask(task.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = CropScope.of(context);
    final taskController = CropTaskScope.of(context);
    return AnimatedBuilder(
      animation: Listenable.merge([controller, taskController]),
      builder: (context, _) {
        final crop = controller.cropById(cropId);
        if (crop == null) {
          return Scaffold(body: Center(child: Text(context.l10n.cropNotFound)));
        }
        final date = MaterialLocalizations.of(context);
        final timeline = taskController.tasksForCrop(crop.id);
        return Scaffold(
          backgroundColor: AppColors.lightBackground,
          appBar: AppBar(
            title: Text(context.l10n.cropDetails),
            titleSpacing: 4,
            backgroundColor: Colors.transparent,
            surfaceTintColor: Colors.transparent,
            actions: [
              IconButton(
                key: const Key('edit_crop_action'),
                onPressed: () => _edit(context, controller),
                icon: const Icon(Icons.edit_outlined),
              ),
              IconButton(
                key: const Key('delete_crop_action'),
                onPressed: () => _delete(context, crop),
                icon: Icon(
                  Icons.delete_outline,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 4),
            ],
          ),
          body: ListView(
            key: const Key('crop_details_scroll_view'),
            padding: const EdgeInsets.only(bottom: 32),
            children: [
              ResponsiveContent(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _CropHeroCard(crop: crop, date: date),
                    const SizedBox(height: 14),
                    _QuickActions(
                      onEdit: () => _edit(context, controller),
                      onHealthRecords: () => Navigator.of(context).pushNamed(
                        AppRoutes.cropHealthRecords,
                        arguments: crop.id,
                      ),
                      onCalendar: () => Navigator.of(
                        context,
                      ).pushNamed(AppRoutes.cropCalendar),
                      onAddTask: () => Navigator.of(
                        context,
                      ).pushNamed(AppRoutes.addCropTask),
                    ),
                    const SizedBox(height: 14),
                    _HealthGrowthCard(
                      crop: crop,
                      onHealthTap: () => _updateHealth(context, crop),
                      onStageTap: () => _updateStage(context, crop),
                    ),
                    const SizedBox(height: 14),
                    _SectionTitle(label: context.l10n.nextAction),
                    const SizedBox(height: 8),
                    _NextActionCard(crop: crop),
                    const SizedBox(height: 16),
                    _SectionTitle(
                      label: context.l10n.upcomingTasks,
                      actionLabel: context.l10n.viewCalendar,
                      onAction: () => Navigator.of(
                        context,
                      ).pushNamed(AppRoutes.cropCalendar),
                    ),
                    const SizedBox(height: 6),
                    if (timeline.isEmpty)
                      _EmptyTasksCard(message: _noUpcomingTasksLabel(context))
                    else
                      ...timeline.map(
                        (task) => _TimelineTask(
                          task: task,
                          onCompleted: () =>
                              taskController.toggleCompleted(task.id),
                          onEdit: () => Navigator.of(context).pushNamed(
                            AppRoutes.editCropTask,
                            arguments: task.id,
                          ),
                          onDelete: () => _deleteTask(context, task),
                        ),
                      ),
                    const SizedBox(height: 16),
                    _SectionTitle(label: _cropInformationLabel(context)),
                    const SizedBox(height: 8),
                    _CropInformationCard(crop: crop, date: date),
                    const SizedBox(height: 16),
                    _SectionTitle(label: context.l10n.cropHealthRecord),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            key: const Key('crop_health_records'),
                            onPressed: () => Navigator.of(context).pushNamed(
                              AppRoutes.cropHealthRecords,
                              arguments: crop.id,
                            ),
                            icon: const Icon(Icons.history_rounded),
                            label: Text(_viewRecordsLabel(context)),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size.fromHeight(54),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton.icon(
                            key: const Key('add_crop_health_record'),
                            onPressed: () => Navigator.of(context).pushNamed(
                              AppRoutes.addCropHealthRecord,
                              arguments: CropHealthRecordFormArguments(
                                cropId: crop.id,
                              ),
                            ),
                            icon: const Icon(Icons.add_rounded),
                            label: Text(context.l10n.addRecord),
                            style: FilledButton.styleFrom(
                              minimumSize: const Size.fromHeight(54),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    FilledButton.icon(
                      key: const Key('scan_crop_disease'),
                      onPressed: () => _scanDisease(context, crop),
                      icon: const Icon(Icons.document_scanner_outlined),
                      label: Text(context.l10n.scanCrop),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(56),
                        backgroundColor: AppColors.primaryDark,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

enum _DiseaseImageSource { camera, gallery }

class _CropHeroCard extends StatelessWidget {
  const _CropHeroCard({required this.crop, required this.date});

  final Crop crop;
  final MaterialLocalizations date;

  @override
  Widget build(BuildContext context) {
    final colors = _healthColors(crop.health);
    return Container(
      key: const Key('crop_details_hero'),
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 13),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF15592F), Color(0xFF328F4E)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryDark.withValues(alpha: 0.16),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 94,
                height: 94,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(22),
                ),
                padding: const EdgeInsets.all(5),
                child: Image.asset(
                  cropAssetPath(crop.kind),
                  key: ValueKey('crop_details_asset_${crop.kind.name}'),
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.medium,
                  semanticLabel: cropKindLabel(context, crop),
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      cropKindLabel(context, crop),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            height: 1.05,
                          ),
                    ),
                    if (crop.variety.trim().isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        crop.variety,
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: Colors.white.withValues(alpha: 0.82),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    const SizedBox(height: 9),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: colors.background,
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: Text(
                          cropHealthLabel(context, crop.health),
                          style: TextStyle(
                            color: colors.foreground,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _HeroFact(
                icon: Icons.calendar_today_outlined,
                text: date.formatMediumDate(crop.sowingDate),
              ),
              _HeroFact(
                icon: Icons.trending_up_rounded,
                text: growthStageLabel(context, crop.growthStage),
              ),
              _HeroFact(
                icon: Icons.landscape_outlined,
                text:
                    '${crop.landArea} ${areaUnitLabel(context, crop.landAreaUnit)}',
              ),
              if (crop.farmName?.trim().isNotEmpty ?? false)
                _HeroFact(
                  icon: Icons.location_on_outlined,
                  text: crop.farmName!,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeroFact extends StatelessWidget {
  const _HeroFact({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: Colors.white, size: 15),
        const SizedBox(width: 5),
        Text(
          text,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    ),
  );
}

class _QuickActions extends StatelessWidget {
  const _QuickActions({
    required this.onEdit,
    required this.onHealthRecords,
    required this.onCalendar,
    required this.onAddTask,
  });

  final VoidCallback onEdit;
  final VoidCallback onHealthRecords;
  final VoidCallback onCalendar;
  final VoidCallback onAddTask;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      _QuickAction(
        key: const Key('crop_quick_edit'),
        icon: Icons.edit_outlined,
        label: _editLabel(context),
        onTap: onEdit,
      ),
      _QuickAction(
        key: const Key('crop_quick_health'),
        icon: Icons.health_and_safety_outlined,
        label: _healthLabel(context),
        onTap: onHealthRecords,
      ),
      _QuickAction(
        key: const Key('crop_quick_calendar'),
        icon: Icons.calendar_month_outlined,
        label: _calendarLabel(context),
        onTap: onCalendar,
      ),
      _QuickAction(
        key: const Key('crop_quick_add_task'),
        icon: Icons.add_task_rounded,
        label: _taskLabel(context),
        onTap: onAddTask,
      ),
    ],
  );
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: AppPressable(
        onTap: onTap,
        haptic: AppPressableHaptic.selection,
        semanticLabel: label,
        child: Container(
          constraints: const BoxConstraints(minHeight: 64),
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 5),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: const BoxDecoration(
                  color: Color(0xFFE8F4EA),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: AppColors.primary, size: 21),
              ),
              const SizedBox(height: 5),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.label, this.actionLabel, this.onAction});

  final String label;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          label,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            color: AppColors.primaryDark,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
      if (actionLabel != null)
        TextButton(onPressed: onAction, child: Text(actionLabel!)),
    ],
  );
}

class _HealthGrowthCard extends StatelessWidget {
  const _HealthGrowthCard({
    required this.crop,
    required this.onHealthTap,
    required this.onStageTap,
  });

  final Crop crop;
  final VoidCallback onHealthTap;
  final VoidCallback onStageTap;

  @override
  Widget build(BuildContext context) {
    final colors = _healthColors(crop.health);
    return Container(
      key: const Key('crop_health_growth_card'),
      padding: const EdgeInsets.fromLTRB(15, 13, 15, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryDark.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _healthOverviewLabel(context),
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: AppColors.primaryDark,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 11),
          Row(
            children: [
              Expanded(
                child: _HealthGrowthMetric(
                  key: const Key('update_crop_health'),
                  icon: Icons.health_and_safety_rounded,
                  label: context.l10n.healthStatus,
                  value: cropHealthLabel(context, crop.health),
                  foreground: colors.foreground,
                  background: colors.background,
                  onTap: onHealthTap,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: _HealthGrowthMetric(
                  key: const Key('update_crop_stage'),
                  icon: Icons.trending_up_rounded,
                  label: _growthStageTitle(context),
                  value: growthStageLabel(context, crop.growthStage),
                  foreground: AppColors.primaryDark,
                  background: const Color(0xFFEAF5EC),
                  onTap: onStageTap,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              minHeight: 7,
              value: crop.progressPercent / 100,
              backgroundColor: const Color(0xFFE8EFE9),
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${crop.progressPercent}%',
                style: const TextStyle(
                  color: AppColors.primaryDark,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                context.l10n.daysOld(crop.plantAgeInDays),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HealthGrowthMetric extends StatelessWidget {
  const _HealthGrowthMetric({
    required this.icon,
    required this.label,
    required this.value,
    required this.foreground,
    required this.background,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color foreground;
  final Color background;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => AppPressable(
    onTap: onTap,
    haptic: AppPressableHaptic.selection,
    child: Container(
      constraints: const BoxConstraints(minHeight: 66),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(icon, color: foreground, size: 22),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: foreground.withValues(alpha: 0.78),
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: foreground,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _NextActionCard extends StatelessWidget {
  const _NextActionCard({required this.crop});

  final Crop crop;

  @override
  Widget build(BuildContext context) => Container(
    key: const Key('crop_next_action'),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: const Color(0xFFFFF8E8),
      borderRadius: BorderRadius.circular(22),
      boxShadow: const [
        BoxShadow(
          color: Color(0x129A6700),
          blurRadius: 14,
          offset: Offset(0, 5),
        ),
      ],
    ),
    child: Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(15),
          ),
          child: const Icon(
            Icons.event_available_rounded,
            color: Color(0xFF9A6700),
          ),
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                cropTaskLabel(context, crop.nextTask),
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: const Color(0xFF5E450F),
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                _nextActionTiming(context, crop.daysUntilNextTask),
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: const Color(0xFF80621F),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _EmptyTasksCard extends StatelessWidget {
  const _EmptyTasksCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Container(
    key: const Key('crop_tasks_empty_state'),
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0D174E2C),
          blurRadius: 12,
          offset: Offset(0, 4),
        ),
      ],
    ),
    child: Row(
      children: [
        const Icon(Icons.event_note_outlined, color: AppColors.primary),
        const SizedBox(width: 10),
        Expanded(child: Text(message)),
      ],
    ),
  );
}

class _CropInformationCard extends StatelessWidget {
  const _CropInformationCard({required this.crop, required this.date});

  final Crop crop;
  final MaterialLocalizations date;

  @override
  Widget build(BuildContext context) {
    final items = <_InformationItem>[
      _InformationItem(
        context.l10n.sowingDate,
        date.formatMediumDate(crop.sowingDate),
      ),
      _InformationItem(
        context.l10n.landArea,
        '${crop.landArea} ${areaUnitLabel(context, crop.landAreaUnit)}',
      ),
      if (crop.farmName?.trim().isNotEmpty ?? false)
        _InformationItem(_farmLocationLabel(context), crop.farmName!),
      _InformationItem(
        context.l10n.irrigationMethod,
        irrigationLabel(context, crop.irrigationType),
      ),
      _InformationItem(
        context.l10n.soilType,
        soilTypeLabel(context, crop.soilType),
      ),
      _InformationItem(
        context.l10n.plantingMethod,
        plantingMethodLabel(context, crop.plantingMethod),
      ),
      if (crop.seedBrand?.trim().isNotEmpty ?? false)
        _InformationItem(context.l10n.seedBrand, crop.seedBrand!),
      if (crop.lastFertilizerUsed?.trim().isNotEmpty ?? false)
        _InformationItem(
          context.l10n.lastFertilizerUsed,
          crop.lastFertilizerUsed!,
        ),
      if (crop.lastPesticideUsed?.trim().isNotEmpty ?? false)
        _InformationItem(
          context.l10n.lastPesticideUsed,
          crop.lastPesticideUsed!,
        ),
      if (crop.expectedHarvestDate != null)
        _InformationItem(
          context.l10n.expectedHarvestDate,
          date.formatMediumDate(crop.expectedHarvestDate!),
        ),
      if (crop.notes?.trim().isNotEmpty ?? false)
        _InformationItem(context.l10n.notes, crop.notes!),
    ];
    return Container(
      key: const Key('crop_information_card'),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xFFFBFDFC),
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D174E2C),
            blurRadius: 14,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          for (var index = 0; index < items.length; index++) ...[
            _InformationRow(item: items[index]),
            if (index != items.length - 1)
              const Divider(height: 1, color: Color(0xFFEDF1ED)),
          ],
        ],
      ),
    );
  }
}

class _InformationItem {
  const _InformationItem(this.label, this.value);
  final String label;
  final String value;
}

class _InformationRow extends StatelessWidget {
  const _InformationRow({required this.item});

  final _InformationItem item;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            item.label,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        const SizedBox(width: 14),
        Flexible(
          child: Text(
            item.value,
            textAlign: TextAlign.end,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    ),
  );
}

class _DeleteCropDialog extends StatefulWidget {
  const _DeleteCropDialog({required this.onDelete});

  final Future<bool> Function() onDelete;

  @override
  State<_DeleteCropDialog> createState() => _DeleteCropDialogState();
}

class _DeleteCropDialogState extends State<_DeleteCropDialog> {
  bool _deleting = false;
  bool _failed = false;

  Future<void> _delete() async {
    if (_deleting) return;
    setState(() {
      _deleting = true;
      _failed = false;
    });
    var deleted = false;
    try {
      deleted = await widget.onDelete();
    } catch (_) {
      deleted = false;
    }
    if (!mounted) return;
    if (deleted) {
      Navigator.pop(context, true);
      return;
    }
    setState(() {
      _deleting = false;
      _failed = true;
    });
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(context.l10n.deleteCrop),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(context.l10n.deleteCropConfirmation),
        if (_deleting) ...[
          const SizedBox(height: 16),
          const LinearProgressIndicator(key: Key('delete_crop_progress')),
        ],
        if (_failed) ...[
          const SizedBox(height: 12),
          Text(
            context.l10n.cropServerError,
            key: const Key('delete_crop_error'),
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ],
      ],
    ),
    actions: [
      TextButton(
        onPressed: _deleting ? null : () => Navigator.pop(context, false),
        child: Text(context.l10n.cancel),
      ),
      FilledButton(
        key: const Key('confirm_delete_crop'),
        onPressed: _deleting ? null : _delete,
        child: Text(context.l10n.delete),
      ),
    ],
  );
}

class _TimelineTask extends StatelessWidget {
  const _TimelineTask({
    required this.task,
    required this.onCompleted,
    required this.onEdit,
    required this.onDelete,
  });

  final CropTask task;
  final VoidCallback onCompleted;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 5),
    padding: const EdgeInsetsDirectional.fromSTEB(4, 2, 2, 2),
    decoration: BoxDecoration(
      color: task.isCompleted ? const Color(0xFFF5F8F5) : Colors.white,
      borderRadius: BorderRadius.circular(17),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0C174E2C),
          blurRadius: 10,
          offset: Offset(0, 3),
        ),
      ],
    ),
    child: Row(
      children: [
        Checkbox(
          value: task.isCompleted,
          onChanged: (_) => onCompleted(),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
        ),
        Container(
          width: 34,
          height: 34,
          decoration: const BoxDecoration(
            color: Color(0xFFEAF5EC),
            shape: BoxShape.circle,
          ),
          child: Icon(_taskIcon(task.type), color: AppColors.primary, size: 19),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                cropTaskReminderLabel(context, task.type),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  decoration: task.isCompleted
                      ? TextDecoration.lineThrough
                      : null,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                MaterialLocalizations.of(
                  context,
                ).formatMediumDate(task.dueDate),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: context.l10n.editTask,
          onPressed: onEdit,
          icon: const Icon(Icons.edit_outlined, size: 20),
        ),
        IconButton(
          tooltip: context.l10n.deleteTask,
          onPressed: onDelete,
          icon: const Icon(Icons.delete_outline, size: 20),
        ),
      ],
    ),
  );
}

({Color foreground, Color background}) _healthColors(CropHealth health) =>
    switch (health) {
      CropHealth.healthy => (
        foreground: const Color(0xFF176B35),
        background: const Color(0xFFE7F5EA),
      ),
      CropHealth.moderate => (
        foreground: const Color(0xFF916000),
        background: const Color(0xFFFFF3D8),
      ),
      CropHealth.needsAttention => (
        foreground: const Color(0xFFB33A2B),
        background: const Color(0xFFFDEBE8),
      ),
    };

IconData _taskIcon(CropTaskReminderType type) => switch (type) {
  CropTaskReminderType.irrigation => Icons.water_drop_outlined,
  CropTaskReminderType.fertilizer => Icons.compost_outlined,
  CropTaskReminderType.pestInspection => Icons.bug_report_outlined,
  CropTaskReminderType.harvest => Icons.agriculture_outlined,
};

String _healthOverviewLabel(BuildContext context) =>
    switch (Localizations.localeOf(context).languageCode) {
      'bn' => 'ফসলের স্বাস্থ্য ও বৃদ্ধি',
      'hi' => 'फसल स्वास्थ्य और वृद्धि',
      _ => 'Crop Health & Growth',
    };

String _growthStageTitle(BuildContext context) =>
    switch (Localizations.localeOf(context).languageCode) {
      'bn' => 'বৃদ্ধির ধাপ',
      'hi' => 'विकास चरण',
      _ => 'Growth Stage',
    };

String _cropInformationLabel(BuildContext context) =>
    switch (Localizations.localeOf(context).languageCode) {
      'bn' => 'ফসলের তথ্য',
      'hi' => 'फसल की जानकारी',
      _ => 'Crop Information',
    };

String _farmLocationLabel(BuildContext context) =>
    switch (Localizations.localeOf(context).languageCode) {
      'bn' => 'খামারের অবস্থান',
      'hi' => 'खेत का स्थान',
      _ => 'Farm Location',
    };

String _noUpcomingTasksLabel(BuildContext context) =>
    switch (Localizations.localeOf(context).languageCode) {
      'bn' => 'কোনো আসন্ন কাজ নেই।',
      'hi' => 'कोई आगामी कार्य नहीं है।',
      _ => 'No upcoming tasks.',
    };

String _viewRecordsLabel(BuildContext context) =>
    switch (Localizations.localeOf(context).languageCode) {
      'bn' => 'রেকর্ড দেখুন',
      'hi' => 'रिकॉर्ड देखें',
      _ => 'View Records',
    };

String _editLabel(BuildContext context) =>
    switch (Localizations.localeOf(context).languageCode) {
      'bn' => 'সম্পাদনা',
      'hi' => 'संपादित करें',
      _ => 'Edit',
    };

String _healthLabel(BuildContext context) =>
    switch (Localizations.localeOf(context).languageCode) {
      'bn' => 'স্বাস্থ্য',
      'hi' => 'स्वास्थ्य',
      _ => 'Health',
    };

String _calendarLabel(BuildContext context) =>
    switch (Localizations.localeOf(context).languageCode) {
      'bn' => 'ক্যালেন্ডার',
      'hi' => 'कैलेंडर',
      _ => 'Calendar',
    };

String _taskLabel(BuildContext context) =>
    switch (Localizations.localeOf(context).languageCode) {
      'bn' => 'কাজ যোগ',
      'hi' => 'कार्य जोड़ें',
      _ => 'Add Task',
    };

String _nextActionTiming(BuildContext context, int days) {
  final language = Localizations.localeOf(context).languageCode;
  if (days == 0) {
    return switch (language) {
      'bn' => 'আজই দেখুন',
      'hi' => 'आज ही देखें',
      _ => 'Check today',
    };
  }
  return switch (language) {
    'bn' => '$days দিনের মধ্যে',
    'hi' => '$days दिन में',
    _ => 'Due in $days ${days == 1 ? 'day' : 'days'}',
  };
}
