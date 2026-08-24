import 'dart:io';

import 'package:flutter/material.dart';
import 'package:krishi_sech/app/theme/app_colors.dart';
import 'package:krishi_sech/features/disease_scan/data/repositories/image_picker_repository.dart';
import 'package:krishi_sech/features/my_crop/data/datasources/local_crop_health_photo_store.dart';
import 'package:krishi_sech/features/my_crop/domain/entities/crop.dart';
import 'package:krishi_sech/features/my_crop/domain/entities/crop_health_record.dart';
import 'package:krishi_sech/features/my_crop/domain/repositories/crop_health_photo_store.dart';
import 'package:krishi_sech/features/my_crop/presentation/crop_asset.dart';
import 'package:krishi_sech/features/my_crop/presentation/crop_health_record_labels.dart';
import 'package:krishi_sech/features/my_crop/presentation/crop_health_record_scope.dart';
import 'package:krishi_sech/features/my_crop/presentation/crop_labels.dart';
import 'package:krishi_sech/features/my_crop/presentation/crop_scope.dart';
import 'package:krishi_sech/l10n/l10n.dart';
import 'package:krishi_sech/shared/presentation/widgets/responsive_content.dart';
import 'package:krishi_sech/shared/presentation/widgets/app_pressable.dart';

class CropHealthRecordFormArguments {
  const CropHealthRecordFormArguments({required this.cropId, this.recordId});

  final String cropId;
  final String? recordId;
}

class AddEditCropHealthRecordPage extends StatefulWidget {
  const AddEditCropHealthRecordPage({
    super.key,
    required this.arguments,
    this.photoStore = const LocalCropHealthPhotoStore(),
  });

  final CropHealthRecordFormArguments arguments;
  final CropHealthPhotoStore photoStore;

  @override
  State<AddEditCropHealthRecordPage> createState() =>
      _AddEditCropHealthRecordPageState();
}

class _AddEditCropHealthRecordPageState
    extends State<AddEditCropHealthRecordPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _detailsController;
  CropHealthRecordType _type = CropHealthRecordType.disease;
  DateTime _date = DateTime.now();
  String? _photoPath;
  bool _initialized = false;
  bool _saving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    final existing = widget.arguments.recordId == null
        ? null
        : CropHealthRecordScope.of(
            context,
          ).recordById(widget.arguments.recordId!);
    _type = existing?.type ?? CropHealthRecordType.disease;
    _date = existing?.occurredAt ?? DateTime.now();
    _photoPath = existing?.photoPath;
    _titleController = TextEditingController(text: existing?.title);
    _detailsController = TextEditingController(text: existing?.details);
    _initialized = true;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _detailsController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto(bool camera) async {
    try {
      final picker = ImagePickerRepository();
      final source = camera
          ? await picker.takePhoto()
          : await picker.chooseFromGallery();
      if (source == null) return;
      final saved = await widget.photoStore.savePhoto(source);
      if (mounted) setState(() => _photoPath = saved);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.imageCouldNotBeOpened)),
      );
    }
  }

  Future<void> _pickDate() async {
    final value = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (value != null) setState(() => _date = value);
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    final controller = CropHealthRecordScope.of(context);
    final existing = widget.arguments.recordId == null
        ? null
        : controller.recordById(widget.arguments.recordId!);
    final now = DateTime.now();
    final record = CropHealthRecord(
      id: existing?.id ?? now.microsecondsSinceEpoch.toString(),
      cropId: widget.arguments.cropId,
      type: _type,
      title: _titleController.text.trim(),
      details: _emptyToNull(_detailsController.text),
      photoPath: _photoPath,
      occurredAt: _date,
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
    );
    if (existing == null) {
      await controller.addRecord(record);
    } else {
      await controller.updateRecord(record);
    }
    if (mounted) Navigator.pop(context);
  }

  String? _emptyToNull(String value) =>
      value.trim().isEmpty ? null : value.trim();

  @override
  Widget build(BuildContext context) {
    if (!_initialized) return const SizedBox.shrink();
    final crop = CropScope.of(context).cropById(widget.arguments.cropId);
    final isEditing = widget.arguments.recordId != null;
    return Scaffold(
      backgroundColor: AppColors.lightBackground,
      appBar: AppBar(
        title: Text(isEditing ? context.l10n.editRecord : _addTitle(context)),
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
      ),
      body: SafeArea(
        top: false,
        child: Form(
          key: _formKey,
          child: ListView(
            key: const Key('health_record_form_scroll'),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.only(bottom: 28),
            children: [
              ResponsiveContent(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (crop != null) ...[
                      _CropContextStrip(crop: crop),
                      const SizedBox(height: 14),
                    ],
                    _FormSection(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _SectionLabel(
                            icon: Icons.health_and_safety_outlined,
                            label: context.l10n.recordType,
                          ),
                          const SizedBox(height: 8),
                          DropdownButtonFormField<CropHealthRecordType>(
                            key: const Key('health_record_type'),
                            initialValue: _type,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              prefixIcon: Icon(
                                Icons.medical_information_outlined,
                              ),
                            ),
                            items: CropHealthRecordType.values
                                .map(
                                  (type) => DropdownMenuItem(
                                    value: type,
                                    child: Text(
                                      cropHealthRecordTypeLabel(context, type),
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (value) {
                              if (value != null) setState(() => _type = value);
                            },
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            key: const Key('health_record_title'),
                            controller: _titleController,
                            textInputAction: TextInputAction.next,
                            decoration: InputDecoration(
                              labelText: context.l10n.recordTitle,
                              hintText: _titleHint(context),
                              prefixIcon: const Icon(Icons.title_rounded),
                            ),
                            validator: (value) => value?.trim().isEmpty ?? true
                                ? context.l10n.recordTitleRequired
                                : null,
                          ),
                          const SizedBox(height: 14),
                          Text(
                            context.l10n.recordDate,
                            style: Theme.of(context).textTheme.labelLarge
                                ?.copyWith(
                                  color: AppColors.primaryDark,
                                  fontWeight: FontWeight.w800,
                                ),
                          ),
                          const SizedBox(height: 7),
                          Material(
                            color: const Color(0xFFF7FAF7),
                            borderRadius: BorderRadius.circular(16),
                            child: InkWell(
                              key: const Key('health_record_date'),
                              onTap: _pickDate,
                              borderRadius: BorderRadius.circular(16),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 14,
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.calendar_month_outlined,
                                      color: AppColors.primary,
                                    ),
                                    const SizedBox(width: 11),
                                    Expanded(
                                      child: Text(
                                        MaterialLocalizations.of(
                                          context,
                                        ).formatMediumDate(_date),
                                        style: const TextStyle(
                                          color: AppColors.primaryDark,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    const Icon(
                                      Icons.chevron_right_rounded,
                                      color: AppColors.primary,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            key: const Key('health_record_details'),
                            controller: _detailsController,
                            minLines: 3,
                            maxLines: 5,
                            textInputAction: TextInputAction.newline,
                            decoration: InputDecoration(
                              labelText: _detailsLabel(context),
                              hintText: _detailsHint(context),
                              alignLabelWithHint: true,
                              prefixIcon: const Padding(
                                padding: EdgeInsets.only(bottom: 58),
                                child: Icon(Icons.notes_rounded),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    _FormSection(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _SectionLabel(
                            icon: Icons.add_a_photo_outlined,
                            label: _cropPhotoLabel(context),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            _cropPhotoHelp(context),
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
                                ),
                          ),
                          if (_photoPath case final path?) ...[
                            const SizedBox(height: 12),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(16),
                              child: Image.file(
                                File(path),
                                key: const Key('health_record_photo_preview'),
                                height: 156,
                                cacheWidth:
                                    (MediaQuery.sizeOf(context).width *
                                            MediaQuery.devicePixelRatioOf(
                                              context,
                                            ))
                                        .ceil(),
                                fit: BoxFit.cover,
                              ),
                            ),
                          ],
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: _PhotoAction(
                                  key: const Key('take_health_record_photo'),
                                  icon: Icons.camera_alt_outlined,
                                  label: context.l10n.takePhoto,
                                  onTap: () => _pickPhoto(true),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _PhotoAction(
                                  key: const Key('choose_health_record_photo'),
                                  icon: Icons.photo_library_outlined,
                                  label: _galleryLabel(context),
                                  onTap: () => _pickPhoto(false),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    AppPressable(
                      enabled: !_saving,
                      haptic: AppPressableHaptic.medium,
                      child: FilledButton.icon(
                        key: const Key('save_health_record'),
                        onPressed: _saving ? null : _save,
                        icon: _saving
                            ? const SizedBox.square(
                                dimension: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.check_rounded),
                        label: Text(
                          isEditing
                              ? context.l10n.saveRecord
                              : _saveHealthRecordLabel(context),
                        ),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(54),
                          backgroundColor: AppColors.primaryDark,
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

class _CropContextStrip extends StatelessWidget {
  const _CropContextStrip({required this.crop});

  final Crop crop;

  @override
  Widget build(BuildContext context) => Container(
    key: const Key('health_record_crop_context'),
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
            key: ValueKey('health_record_crop_asset_${crop.kind.name}'),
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
                const SizedBox(height: 2),
                Text(
                  crop.variety,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    ),
  );
}

class _FormSection extends StatelessWidget {
  const _FormSection({required this.child});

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

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, color: AppColors.primary, size: 21),
      const SizedBox(width: 8),
      Expanded(
        child: Text(
          label,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: AppColors.primaryDark,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    ],
  );
}

class _PhotoAction extends StatelessWidget {
  const _PhotoAction({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => AppPressable(
    haptic: AppPressableHaptic.light,
    child: OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(62),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
        side: const BorderSide(color: Color(0xFFCFE2D2)),
        backgroundColor: const Color(0xFFF7FBF7),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: AppColors.primary, size: 23),
          const SizedBox(height: 3),
          Text(
            label,
            maxLines: 2,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    ),
  );
}

String _localized(
  BuildContext context, {
  required String en,
  required String bn,
  required String hi,
}) => switch (Localizations.localeOf(context).languageCode) {
  'bn' => bn,
  'hi' => hi,
  _ => en,
};

String _addTitle(BuildContext context) => _localized(
  context,
  en: 'Add Health Record',
  bn: 'স্বাস্থ্য রেকর্ড যোগ করুন',
  hi: 'स्वास्थ्य रिकॉर्ड जोड़ें',
);

String _titleHint(BuildContext context) => _localized(
  context,
  en: 'e.g. Yellow spots on leaves',
  bn: 'যেমন পাতায় হলুদ দাগ',
  hi: 'जैसे पत्तियों पर पीले धब्बे',
);

String _detailsLabel(BuildContext context) => _localized(
  context,
  en: 'Observation / Details',
  bn: 'পর্যবেক্ষণ / বিস্তারিত',
  hi: 'अवलोकन / विवरण',
);

String _detailsHint(BuildContext context) => _localized(
  context,
  en: 'Describe what you noticed',
  bn: 'আপনি কী লক্ষ্য করেছেন তা লিখুন',
  hi: 'आपने जो देखा उसका वर्णन करें',
);

String _cropPhotoLabel(BuildContext context) =>
    _localized(context, en: 'Crop Photo', bn: 'ফসলের ছবি', hi: 'फसल की तस्वीर');

String _cropPhotoHelp(BuildContext context) => _localized(
  context,
  en: 'Add a photo to keep a visual health history.',
  bn: 'ফসলের স্বাস্থ্যের দৃশ্যমান ইতিহাস রাখতে ছবি যোগ করুন।',
  hi: 'फसल के स्वास्थ्य का दृश्य इतिहास रखने के लिए तस्वीर जोड़ें।',
);

String _galleryLabel(BuildContext context) => _localized(
  context,
  en: 'Choose from Gallery',
  bn: 'গ্যালারি থেকে বেছে নিন',
  hi: 'गैलरी से चुनें',
);

String _saveHealthRecordLabel(BuildContext context) => _localized(
  context,
  en: 'Save Health Record',
  bn: 'স্বাস্থ্য রেকর্ড সংরক্ষণ করুন',
  hi: 'स्वास्थ्य रिकॉर्ड सहेजें',
);
