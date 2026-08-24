import 'dart:io';

import 'package:flutter/material.dart';
import 'package:krishi_sech/app/router/app_routes.dart';
import 'package:krishi_sech/app/theme/app_colors.dart';
import 'package:krishi_sech/app/theme/app_motion.dart';
import 'package:krishi_sech/features/location/presentation/location_scope.dart';
import 'package:krishi_sech/features/my_crop/domain/entities/crop.dart';
import 'package:krishi_sech/features/my_crop/domain/entities/crop_task.dart';
import 'package:krishi_sech/features/my_crop/domain/repositories/crop_repository.dart';
import 'package:krishi_sech/features/my_crop/presentation/controllers/crop_controller.dart';
import 'package:krishi_sech/features/my_crop/presentation/crop_labels.dart';
import 'package:krishi_sech/features/my_crop/presentation/crop_asset.dart';
import 'package:krishi_sech/features/my_crop/presentation/crop_scope.dart';
import 'package:krishi_sech/features/my_crop/presentation/crop_task_labels.dart';
import 'package:krishi_sech/features/my_crop/presentation/crop_task_scope.dart';
import 'package:krishi_sech/features/notifications/presentation/widgets/home_notification_bell.dart';
import 'package:krishi_sech/features/profile/presentation/profile_scope.dart';
import 'package:krishi_sech/l10n/l10n.dart';
import 'package:krishi_sech/shared/presentation/widgets/app_pressable.dart';
import 'package:krishi_sech/shared/presentation/widgets/responsive_content.dart';

class MyCropPage extends StatelessWidget {
  const MyCropPage({super.key});

  Future<void> _showMenu(BuildContext context) =>
      AppMotion.showBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (_) => const _CropMenuSheet(),
      );

  @override
  Widget build(BuildContext context) {
    final controller = CropScope.of(context);
    final taskController = CropTaskScope.of(context);
    return SafeArea(
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFF5FAF5), Colors.white],
            stops: [0, 0.28],
          ),
        ),
        child: AnimatedBuilder(
          animation: Listenable.merge([controller, taskController]),
          builder: (context, _) => RefreshIndicator(
            onRefresh: () async {
              await controller.refresh();
              await taskController.refresh();
            },
            child: CustomScrollView(
              key: const Key('my_crops_scroll_view'),
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: ResponsiveContent(
                    padding: const EdgeInsets.fromLTRB(18, 10, 18, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _CropHeader(onMenu: () => _showMenu(context)),
                        const SizedBox(height: 22),
                        const _TitleArea(),
                        if (controller.isLoading) ...[
                          const SizedBox(height: 12),
                          const LinearProgressIndicator(minHeight: 2),
                        ],
                        if (controller.error != null ||
                            controller.syncIssue != null ||
                            controller.hasPendingChanges) ...[
                          const SizedBox(height: 12),
                          _SyncStatus(controller: controller),
                        ],
                        const SizedBox(height: 18),
                        _CropSummary(
                          total: controller.totalCount,
                          healthy: controller.healthyCount,
                          attention: controller.attentionCount,
                          upcoming: taskController.upcomingCount,
                        ),
                        const SizedBox(height: 22),
                        Text(
                          _yourCropsLabel(context),
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(
                                color: AppColors.primaryDark,
                                fontWeight: FontWeight.w900,
                              ),
                        ),
                        const SizedBox(height: 10),
                      ],
                    ),
                  ),
                ),
                if (controller.crops.isEmpty)
                  SliverToBoxAdapter(
                    child: ResponsiveContent(
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      child: const _EmptyCrops(),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    sliver: SliverList.separated(
                      itemCount: controller.crops.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final crop = controller.crops[index];
                        return _CropCard(
                          crop: crop,
                          onTap: () => Navigator.of(context).pushNamed(
                            AppRoutes.cropDetails,
                            arguments: crop.id,
                          ),
                        );
                      },
                    ),
                  ),
                SliverToBoxAdapter(
                  child: ResponsiveContent(
                    padding: const EdgeInsets.fromLTRB(18, 22, 18, 30),
                    child: _UpcomingTasks(
                      tasks: taskController.upcomingTasks,
                      crops: controller.crops,
                      onCompleted: taskController.toggleCompleted,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CropHeader extends StatelessWidget {
  const _CropHeader({required this.onMenu});

  final VoidCallback onMenu;

  @override
  Widget build(BuildContext context) {
    final location = LocationScope.of(context).location;
    final profile = ProfileScope.maybeOf(context)?.user;
    return Row(
      children: [
        AppPressable(
          haptic: AppPressableHaptic.selection,
          child: IconButton.filledTonal(
            key: const Key('my_crops_menu_button'),
            onPressed: onMenu,
            style: IconButton.styleFrom(
              minimumSize: const Size.square(48),
              backgroundColor: Colors.white,
              foregroundColor: AppColors.primaryDark,
            ),
            icon: const Icon(Icons.menu_rounded),
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.l10n.yourLocation,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              Text(
                location?.displayName ?? context.l10n.locationNotSelected,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ],
          ),
        ),
        const HomeNotificationBell(),
        const SizedBox(width: 4),
        _ProfileAvatar(photoPath: profile?.profilePhotoPath),
      ],
    );
  }
}

class _ProfileAvatar extends StatelessWidget {
  const _ProfileAvatar({this.photoPath});

  final String? photoPath;

  @override
  Widget build(BuildContext context) {
    final file = photoPath == null ? null : File(photoPath!);
    final available = file != null && file.existsSync();
    return AppPressable(
      onTap: () => Navigator.of(context).pushNamed(AppRoutes.profile),
      child: Container(
        width: 46,
        height: 46,
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.primary.withValues(alpha: 0.18)),
        ),
        child: ClipOval(
          child: available
              ? Image.file(
                  file,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const _AvatarFallback(),
                )
              : const _AvatarFallback(),
        ),
      ),
    );
  }
}

class _AvatarFallback extends StatelessWidget {
  const _AvatarFallback();

  @override
  Widget build(BuildContext context) => const ColoredBox(
    color: AppColors.lightGreen,
    child: Icon(Icons.person_rounded, color: AppColors.primary, size: 27),
  );
}

class _CropMenuSheet extends StatelessWidget {
  const _CropMenuSheet();

  @override
  Widget build(BuildContext context) {
    final items = [
      (Icons.home_outlined, context.l10n.navHome, AppRoutes.home),
      (
        Icons.auto_awesome_outlined,
        context.l10n.navAiAssistant,
        AppRoutes.aiAssistant,
      ),
      (Icons.storefront_outlined, context.l10n.navMarket, AppRoutes.market),
      (
        Icons.person_outline_rounded,
        context.l10n.navProfile,
        AppRoutes.profile,
      ),
    ];
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.l10n.myCrops,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: AppColors.primaryDark,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 8),
            for (final item in items)
              ListTile(
                minTileHeight: 52,
                leading: Icon(item.$1, color: AppColors.primary),
                title: Text(item.$2),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () {
                  Navigator.of(context).pop();
                  Navigator.of(context).pushNamed(item.$3);
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _TitleArea extends StatelessWidget {
  const _TitleArea();

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final title = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n.myCrops,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: AppColors.primaryDark,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _subtitle(context),
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      );
      final add = AppPressable(
        haptic: AppPressableHaptic.medium,
        child: FilledButton.icon(
          key: const Key('add_crop_button'),
          onPressed: () => Navigator.of(context).pushNamed(AppRoutes.addCrop),
          style: FilledButton.styleFrom(
            minimumSize: const Size(48, 50),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          icon: const Icon(Icons.add_rounded),
          label: Text(context.l10n.addCrop),
        ),
      );
      final calendar = AppPressable(
        haptic: AppPressableHaptic.selection,
        child: IconButton.outlined(
          key: const Key('crop_calendar_button'),
          onPressed: () =>
              Navigator.of(context).pushNamed(AppRoutes.cropCalendar),
          tooltip: context.l10n.cropCalendar,
          style: IconButton.styleFrom(minimumSize: const Size.square(50)),
          icon: const Icon(Icons.calendar_month_outlined),
        ),
      );
      if (constraints.maxWidth < 340) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            title,
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: add),
                const SizedBox(width: 8),
                calendar,
              ],
            ),
          ],
        );
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(child: title),
          calendar,
          const SizedBox(width: 8),
          add,
        ],
      );
    },
  );

  String _subtitle(BuildContext context) =>
      switch (Localizations.localeOf(context).languageCode) {
        'bn' => 'আপনার ফসল পরিচালনা করুন এবং প্রতিদিন আরও ভালো ফলন পান।',
        'hi' => 'अपनी फसलों को संभालें और हर दिन बेहतर उपज पाएं।',
        _ => 'Manage your crops and grow better every day.',
      };
}

class _CropSummary extends StatelessWidget {
  const _CropSummary({
    required this.total,
    required this.healthy,
    required this.attention,
    required this.upcoming,
  });

  final int total;
  final int healthy;
  final int attention;
  final int upcoming;

  @override
  Widget build(BuildContext context) {
    final items = [
      _SummaryItem(
        context.l10n.totalCrops,
        total,
        Icons.eco_outlined,
        AppColors.primary,
      ),
      _SummaryItem(
        context.l10n.healthyCrops,
        healthy,
        Icons.verified_outlined,
        AppColors.primary,
      ),
      _SummaryItem(
        context.l10n.cropsNeedingAttention,
        attention,
        Icons.warning_amber_rounded,
        Colors.deepOrange,
      ),
      _SummaryItem(
        context.l10n.upcomingTasks,
        upcoming,
        Icons.event_available_outlined,
        AppColors.warning,
      ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 600 ? 4 : 2;
        return GridView.builder(
          key: const Key('crop_summary_grid'),
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: items.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: columns == 4 ? 1.8 : 2.05,
          ),
          itemBuilder: (_, index) => _SummaryCard(item: items[index]),
        );
      },
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.item});

  final _SummaryItem item;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      boxShadow: [
        BoxShadow(
          color: AppColors.primaryDark.withValues(alpha: 0.04),
          blurRadius: 14,
          offset: const Offset(0, 5),
        ),
      ],
    ),
    child: Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: item.color.withValues(alpha: 0.11),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(item.icon, color: item.color, size: 19),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${item.value}',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppColors.primaryDark,
                  fontWeight: FontWeight.w900,
                  height: 1,
                ),
              ),
              Text(
                item.label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  height: 1.1,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _SummaryItem {
  const _SummaryItem(this.label, this.value, this.icon, this.color);
  final String label;
  final int value;
  final IconData icon;
  final Color color;
}

class _EmptyCrops extends StatelessWidget {
  const _EmptyCrops();

  @override
  Widget build(BuildContext context) => Container(
    key: const Key('my_crops_empty_state'),
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
    ),
    child: Row(
      children: [
        Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: AppColors.lightGreen,
            borderRadius: BorderRadius.circular(17),
          ),
          child: const Icon(
            Icons.spa_outlined,
            color: AppColors.primary,
            size: 27,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.l10n.noCropsYet,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppColors.primaryDark,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                _emptySubtitle(context),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 6),
              AppPressable(
                haptic: AppPressableHaptic.selection,
                child: OutlinedButton.icon(
                  key: const Key('my_crops_empty_add_button'),
                  onPressed: () =>
                      Navigator.of(context).pushNamed(AppRoutes.addCrop),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(48, 44),
                    padding: const EdgeInsets.symmetric(horizontal: 11),
                  ),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: Text(context.l10n.addCrop),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  String _emptySubtitle(BuildContext context) =>
      switch (Localizations.localeOf(context).languageCode) {
        'bn' => 'স্মার্ট কৃষি পরামর্শ পেতে আপনার প্রথম ফসল যোগ করুন।',
        'hi' => 'स्मार्ट खेती मार्गदर्शन के लिए अपनी पहली फसल जोड़ें।',
        _ => 'Add your first crop to get smart farming guidance.',
      };
}

class _CropCard extends StatelessWidget {
  const _CropCard({required this.crop, required this.onTap});

  final Crop crop;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final statusColor = switch (crop.health) {
      CropHealth.healthy => AppColors.primary,
      CropHealth.moderate => AppColors.warning,
      CropHealth.needsAttention => Colors.deepOrange,
    };
    return AppPressable(
      key: ValueKey('crop_card_${crop.id}'),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.primaryDark.withValues(alpha: 0.05),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 72,
              height: 116,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFFE6F5E9), Color(0xFFCDE9D3)],
                ),
                borderRadius: BorderRadius.circular(18),
              ),
              padding: const EdgeInsets.all(5),
              child: Image.asset(
                cropAssetPath(crop.kind),
                key: ValueKey('my_crop_asset_${crop.kind.name}'),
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
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          cropKindLabel(context, crop),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(
                                color: AppColors.primaryDark,
                                fontWeight: FontWeight.w900,
                              ),
                        ),
                      ),
                      _HealthBadge(crop: crop, color: statusColor),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    crop.variety.isEmpty
                        ? growthStageLabel(context, crop.growthStage)
                        : '${crop.variety} • ${growthStageLabel(context, crop.growthStage)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: LinearProgressIndicator(
                            minHeight: 6,
                            value: crop.progressPercent / 100,
                            backgroundColor: AppColors.lightGreen,
                          ),
                        ),
                      ),
                      const SizedBox(width: 7),
                      Text(
                        '${crop.progressPercent}%',
                        style: const TextStyle(
                          color: AppColors.primaryDark,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 7),
                  _CropMeta(
                    icon: Icons.calendar_today_outlined,
                    text:
                        '${context.l10n.sownOn} ${MaterialLocalizations.of(context).formatMediumDate(crop.sowingDate)}',
                  ),
                  const SizedBox(height: 4),
                  _CropMeta(
                    icon: Icons.next_plan_outlined,
                    text:
                        '${cropTaskLabel(context, crop.nextTask)} • ${context.l10n.inDays(crop.daysUntilNextTask)}',
                    emphasized: true,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right_rounded, color: AppColors.primary),
          ],
        ),
      ),
    );
  }
}

class _HealthBadge extends StatelessWidget {
  const _HealthBadge({required this.crop, required this.color});
  final Crop crop;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(maxWidth: 92),
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.11),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      cropHealthLabel(context, crop.health),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w800),
    ),
  );
}

class _CropMeta extends StatelessWidget {
  const _CropMeta({
    required this.icon,
    required this.text,
    this.emphasized = false,
  });
  final IconData icon;
  final String text;
  final bool emphasized;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(
        icon,
        size: 14,
        color: emphasized ? AppColors.primary : Colors.grey.shade600,
      ),
      const SizedBox(width: 5),
      Expanded(
        child: Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: emphasized
                ? AppColors.primaryDark
                : Theme.of(context).colorScheme.onSurfaceVariant,
            fontWeight: emphasized ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    ],
  );
}

class _UpcomingTasks extends StatelessWidget {
  const _UpcomingTasks({
    required this.tasks,
    required this.crops,
    required this.onCompleted,
  });

  final List<CropTask> tasks;
  final List<Crop> crops;
  final Future<void> Function(String id) onCompleted;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Expanded(
            child: Text(
              context.l10n.upcomingTasks,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: AppColors.primaryDark,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          AppPressable(
            haptic: AppPressableHaptic.selection,
            child: TextButton(
              onPressed: () =>
                  Navigator.of(context).pushNamed(AppRoutes.cropCalendar),
              child: Text(context.l10n.viewCalendar),
            ),
          ),
        ],
      ),
      const SizedBox(height: 8),
      if (tasks.isEmpty)
        Container(
          key: const Key('my_crops_tasks_empty_state'),
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
          ),
          child: Row(
            children: [
              const Icon(Icons.task_alt_rounded, color: AppColors.primary),
              const SizedBox(width: 10),
              Expanded(child: Text(context.l10n.noCropTasksScheduled)),
            ],
          ),
        )
      else
        ...tasks.map(
          (task) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _TaskCard(
              task: task,
              cropName: _cropName(context, task.cropId),
              onDone: () => onCompleted(task.id),
            ),
          ),
        ),
    ],
  );

  String _cropName(BuildContext context, String id) {
    for (final crop in crops) {
      if (crop.id == id) return cropKindLabel(context, crop);
    }
    return '';
  }
}

class _TaskCard extends StatelessWidget {
  const _TaskCard({
    required this.task,
    required this.cropName,
    required this.onDone,
  });
  final CropTask task;
  final String cropName;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(17),
      border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
    ),
    child: Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: AppColors.lightGreen,
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(
            cropTaskReminderIcon(task.type),
            color: AppColors.primary,
            size: 22,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                cropTaskReminderLabel(context, task.type),
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              Text(
                [
                  if (cropName.isNotEmpty) cropName,
                  MaterialLocalizations.of(
                    context,
                  ).formatMediumDate(task.dueDate),
                ].join(' • '),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        AppPressable(
          haptic: AppPressableHaptic.selection,
          child: TextButton(
            onPressed: onDone,
            style: TextButton.styleFrom(
              minimumSize: const Size(48, 44),
              padding: const EdgeInsets.symmetric(horizontal: 8),
            ),
            child: Text(_markDoneLabel(context)),
          ),
        ),
      ],
    ),
  );

  String _markDoneLabel(BuildContext context) =>
      switch (Localizations.localeOf(context).languageCode) {
        'bn' => 'সম্পন্ন',
        'hi' => 'पूर्ण करें',
        _ => 'Mark Done',
      };
}

class _SyncStatus extends StatelessWidget {
  const _SyncStatus({required this.controller});

  final CropController controller;

  @override
  Widget build(BuildContext context) {
    final isError =
        controller.error != null ||
        controller.syncIssue == CropSyncIssue.server ||
        controller.syncIssue == CropSyncIssue.unauthorized;
    final message = isError
        ? context.l10n.cropServerError
        : controller.hasPendingChanges
        ? context.l10n.cropChangesPending
        : context.l10n.cropOfflineCache;
    return Material(
      color: const Color(0xFFF5F7F5),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.fromLTRB(11, 4, 6, 4),
        decoration: BoxDecoration(
          border: Border.all(
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Icon(
              isError ? Icons.cloud_off_outlined : Icons.cloud_sync_outlined,
              size: 18,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                message,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            TextButton(
              onPressed: controller.isLoading ? null : controller.refresh,
              style: TextButton.styleFrom(
                minimumSize: const Size(48, 42),
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              child: Text(context.l10n.retry),
            ),
          ],
        ),
      ),
    );
  }
}

String _yourCropsLabel(BuildContext context) =>
    switch (Localizations.localeOf(context).languageCode) {
      'bn' => 'আপনার ফসল',
      'hi' => 'आपकी फसलें',
      _ => 'Your Crops',
    };
