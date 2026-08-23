import 'dart:io';

import 'package:flutter/material.dart';
import 'package:krishi_sech/app/router/app_routes.dart';
import 'package:krishi_sech/app/theme/app_colors.dart';
import 'package:krishi_sech/app/theme/app_motion.dart';
import 'package:krishi_sech/features/my_crop/domain/entities/crop.dart';
import 'package:krishi_sech/features/my_crop/domain/entities/crop_health_record.dart';
import 'package:krishi_sech/features/my_crop/presentation/crop_asset.dart';
import 'package:krishi_sech/features/my_crop/presentation/crop_health_record_labels.dart';
import 'package:krishi_sech/features/my_crop/presentation/crop_health_record_scope.dart';
import 'package:krishi_sech/features/my_crop/presentation/crop_labels.dart';
import 'package:krishi_sech/features/my_crop/presentation/crop_scope.dart';
import 'package:krishi_sech/features/my_crop/presentation/pages/add_edit_crop_health_record_page.dart';
import 'package:krishi_sech/l10n/l10n.dart';
import 'package:krishi_sech/shared/presentation/widgets/app_pressable.dart';
import 'package:krishi_sech/shared/presentation/widgets/responsive_content.dart';

class CropHealthRecordsPage extends StatelessWidget {
  const CropHealthRecordsPage({super.key, required this.cropId});

  final String cropId;

  void _addRecord(BuildContext context) => Navigator.of(context).pushNamed(
    AppRoutes.addCropHealthRecord,
    arguments: CropHealthRecordFormArguments(cropId: cropId),
  );

  void _editRecord(BuildContext context, CropHealthRecord record) =>
      Navigator.of(context).pushNamed(
        AppRoutes.editCropHealthRecord,
        arguments: CropHealthRecordFormArguments(
          cropId: cropId,
          recordId: record.id,
        ),
      );

  Future<void> _delete(BuildContext context, CropHealthRecord record) async {
    final confirmed = await AppMotion.showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.deleteRecord),
        content: Text(context.l10n.deleteRecordConfirmation),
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
      await CropHealthRecordScope.of(context).deleteRecord(record.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final recordController = CropHealthRecordScope.of(context);
    final cropController = CropScope.of(context);
    return Scaffold(
      backgroundColor: AppColors.lightBackground,
      appBar: AppBar(
        title: Text(_healthRecordsTitle(context)),
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
      ),
      body: AnimatedBuilder(
        animation: Listenable.merge([recordController, cropController]),
        builder: (context, _) {
          final crop = cropController.cropById(cropId);
          final records = recordController.recordsForCrop(cropId);
          return SafeArea(
            top: false,
            child: ListView(
              key: const Key('health_records_scroll_view'),
              padding: const EdgeInsets.only(bottom: 28),
              children: [
                ResponsiveContent(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (crop != null) ...[
                        _CropContextHeader(crop: crop),
                        const SizedBox(height: 12),
                        _HealthSummary(crop: crop, records: records),
                        const SizedBox(height: 12),
                      ],
                      if (records.isNotEmpty) ...[
                        AppPressable(
                          haptic: AppPressableHaptic.medium,
                          child: FilledButton.icon(
                            key: const Key('add_health_record'),
                            onPressed: () => _addRecord(context),
                            icon: const Icon(Icons.add_rounded),
                            label: Text(_addHealthRecordLabel(context)),
                            style: FilledButton.styleFrom(
                              minimumSize: const Size.fromHeight(52),
                              backgroundColor: AppColors.primaryDark,
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                      ],
                      if (records.isEmpty)
                        _EmptyHealthRecords(onAdd: () => _addRecord(context))
                      else ...[
                        Text(
                          _healthHistoryLabel(context),
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(
                                color: AppColors.primaryDark,
                                fontWeight: FontWeight.w900,
                              ),
                        ),
                        const SizedBox(height: 10),
                        for (var index = 0; index < records.length; index++)
                          _HealthTimelineRecord(
                            record: records[index],
                            isLast: index == records.length - 1,
                            onEdit: () => _editRecord(context, records[index]),
                            onDelete: () => _delete(context, records[index]),
                          ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _CropContextHeader extends StatelessWidget {
  const _CropContextHeader({required this.crop});

  final Crop crop;

  @override
  Widget build(BuildContext context) {
    final colors = _healthColors(crop.health);
    return Container(
      key: const Key('health_records_crop_header'),
      padding: const EdgeInsets.fromLTRB(12, 10, 14, 10),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFF1F8F2), Color(0xFFE5F3E8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 74,
            height: 74,
            child: Image.asset(
              cropAssetPath(crop.kind),
              key: ValueKey('health_records_crop_asset_${crop.kind.name}'),
              fit: BoxFit.contain,
              filterQuality: FilterQuality.medium,
              semanticLabel: cropKindLabel(context, crop),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  cropKindLabel(context, crop),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: AppColors.primaryDark,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                if (crop.variety.trim().isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    crop.variety,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
                const SizedBox(height: 7),
                _StatusChip(
                  label: cropHealthLabel(context, crop.health),
                  foreground: colors.foreground,
                  background: colors.background,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HealthSummary extends StatelessWidget {
  const _HealthSummary({required this.crop, required this.records});

  final Crop crop;
  final List<CropHealthRecord> records;

  @override
  Widget build(BuildContext context) {
    final colors = _healthColors(crop.health);
    final date = MaterialLocalizations.of(context);
    return Container(
      key: const Key('health_records_summary'),
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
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
      child: Column(
        children: [
          _SummaryRow(
            icon: Icons.health_and_safety_outlined,
            label: _currentHealthLabel(context),
            value: cropHealthLabel(context, crop.health),
            valueColor: colors.foreground,
          ),
          if (records.isNotEmpty) ...[
            const Divider(height: 17, color: Color(0xFFEDF1ED)),
            _SummaryRow(
              icon: Icons.event_available_outlined,
              label: _lastCheckedLabel(context),
              value: date.formatMediumDate(records.first.occurredAt),
            ),
          ],
          const Divider(height: 17, color: Color(0xFFEDF1ED)),
          _SummaryRow(
            icon: Icons.history_rounded,
            label: _recordsLabel(context),
            value: '${records.length}',
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, color: AppColors.primary, size: 20),
      const SizedBox(width: 9),
      Expanded(
        child: Text(
          label,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      Text(
        value,
        style: TextStyle(
          color: valueColor ?? AppColors.primaryDark,
          fontWeight: FontWeight.w800,
        ),
      ),
    ],
  );
}

class _HealthTimelineRecord extends StatelessWidget {
  const _HealthTimelineRecord({
    required this.record,
    required this.isLast,
    required this.onEdit,
    required this.onDelete,
  });

  final CropHealthRecord record;
  final bool isLast;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = _recordTypeColors(record.type);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 24,
            child: Column(
              children: [
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: colors.foreground,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: colors.foreground.withValues(alpha: 0.2),
                        blurRadius: 5,
                      ),
                    ],
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(width: 2, color: const Color(0xFFDCE8DE)),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Container(
              key: ValueKey('health_record_${record.id}'),
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.fromLTRB(13, 11, 5, 11),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x0C174E2C),
                    blurRadius: 12,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _RecordVisual(record: record, colors: colors),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                MaterialLocalizations.of(
                                  context,
                                ).formatMediumDate(record.occurredAt),
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                            ),
                            _StatusChip(
                              label: cropHealthRecordTypeLabel(
                                context,
                                record.type,
                              ),
                              foreground: colors.foreground,
                              background: colors.background,
                            ),
                          ],
                        ),
                        const SizedBox(height: 7),
                        Text(
                          record.title,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(
                                color: AppColors.primaryDark,
                                fontWeight: FontWeight.w900,
                              ),
                        ),
                        if (record.details?.trim().isNotEmpty ?? false) ...[
                          const SizedBox(height: 4),
                          Text(
                            record.details!,
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
                                ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  PopupMenuButton<String>(
                    onSelected: (action) =>
                        action == 'edit' ? onEdit() : onDelete(),
                    itemBuilder: (context) => [
                      PopupMenuItem(
                        value: 'edit',
                        child: Text(context.l10n.editRecord),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Text(context.l10n.deleteRecord),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RecordVisual extends StatelessWidget {
  const _RecordVisual({required this.record, required this.colors});

  final CropHealthRecord record;
  final ({Color foreground, Color background}) colors;

  @override
  Widget build(BuildContext context) {
    final path = record.photoPath;
    if (path != null && File(path).existsSync()) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.file(
          File(path),
          width: 48,
          height: 48,
          cacheWidth: 192,
          cacheHeight: 192,
          fit: BoxFit.cover,
        ),
      );
    }
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: BorderRadius.circular(13),
      ),
      child: Icon(_iconFor(record.type), color: colors.foreground, size: 22),
    );
  }
}

class _EmptyHealthRecords extends StatelessWidget {
  const _EmptyHealthRecords({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) => Container(
    key: const Key('health_records_empty_state'),
    padding: const EdgeInsets.fromLTRB(16, 14, 16, 15),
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
    child: Column(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: const BoxDecoration(
            color: Color(0xFFEAF5EC),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.health_and_safety_outlined,
            color: AppColors.primary,
            size: 25,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          context.l10n.noHealthRecords,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: AppColors.primaryDark,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          _emptyHealthRecordsSubtitle(context),
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 10),
        AppPressable(
          haptic: AppPressableHaptic.medium,
          child: FilledButton.icon(
            key: const Key('empty_add_health_record'),
            onPressed: onAdd,
            icon: const Icon(Icons.add_rounded),
            label: Text(_addHealthRecordLabel(context)),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
              backgroundColor: AppColors.primaryDark,
            ),
          ),
        ),
      ],
    ),
  );
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({
    required this.label,
    required this.foreground,
    required this.background,
  });

  final String label;
  final Color foreground;
  final Color background;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        color: foreground,
        fontSize: 10,
        fontWeight: FontWeight.w800,
      ),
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

({Color foreground, Color background}) _recordTypeColors(
  CropHealthRecordType type,
) => switch (type) {
  CropHealthRecordType.disease || CropHealthRecordType.scan => (
    foreground: const Color(0xFFB24733),
    background: const Color(0xFFFCECE8),
  ),
  CropHealthRecordType.spray || CropHealthRecordType.fertilizer => (
    foreground: const Color(0xFF8B6200),
    background: const Color(0xFFFFF3D8),
  ),
  CropHealthRecordType.irrigation ||
  CropHealthRecordType.note ||
  CropHealthRecordType.photo => (
    foreground: const Color(0xFF176B35),
    background: const Color(0xFFE7F5EA),
  ),
};

IconData _iconFor(CropHealthRecordType type) => switch (type) {
  CropHealthRecordType.disease => Icons.coronavirus_outlined,
  CropHealthRecordType.fertilizer => Icons.compost_outlined,
  CropHealthRecordType.irrigation => Icons.water_drop_outlined,
  CropHealthRecordType.spray => Icons.sanitizer_outlined,
  CropHealthRecordType.scan => Icons.document_scanner_outlined,
  CropHealthRecordType.note => Icons.notes_outlined,
  CropHealthRecordType.photo => Icons.photo_outlined,
};

String _healthRecordsTitle(BuildContext context) =>
    switch (Localizations.localeOf(context).languageCode) {
      'bn' => 'স্বাস্থ্য রেকর্ড',
      'hi' => 'स्वास्थ्य रिकॉर्ड',
      _ => 'Health Records',
    };

String _addHealthRecordLabel(BuildContext context) =>
    switch (Localizations.localeOf(context).languageCode) {
      'bn' => 'স্বাস্থ্য রেকর্ড যোগ করুন',
      'hi' => 'स्वास्थ्य रिकॉर्ड जोड़ें',
      _ => 'Add Health Record',
    };

String _healthHistoryLabel(BuildContext context) =>
    switch (Localizations.localeOf(context).languageCode) {
      'bn' => 'স্বাস্থ্য ইতিহাস',
      'hi' => 'स्वास्थ्य इतिहास',
      _ => 'Health History',
    };

String _currentHealthLabel(BuildContext context) =>
    switch (Localizations.localeOf(context).languageCode) {
      'bn' => 'বর্তমান স্বাস্থ্য',
      'hi' => 'वर्तमान स्वास्थ्य',
      _ => 'Current Health',
    };

String _lastCheckedLabel(BuildContext context) =>
    switch (Localizations.localeOf(context).languageCode) {
      'bn' => 'শেষ পরীক্ষা',
      'hi' => 'अंतिम जाँच',
      _ => 'Last Checked',
    };

String _recordsLabel(BuildContext context) =>
    switch (Localizations.localeOf(context).languageCode) {
      'bn' => 'রেকর্ড',
      'hi' => 'रिकॉर्ड',
      _ => 'Records',
    };

String _emptyHealthRecordsSubtitle(
  BuildContext context,
) => switch (Localizations.localeOf(context).languageCode) {
  'bn' => 'সময়ের সাথে ফসলের অবস্থা জানতে প্রথম স্বাস্থ্য পরীক্ষা যোগ করুন।',
  'hi' => 'समय के साथ फसल की स्थिति जानने के लिए पहली स्वास्थ्य जाँच जोड़ें।',
  _ => 'Add your first health check to track your crop over time.',
};
