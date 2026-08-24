import 'dart:math';

import 'package:flutter/material.dart';
import 'package:krishi_sech/app/theme/app_colors.dart';
import 'package:krishi_sech/app/theme/app_motion.dart';
import 'package:krishi_sech/features/my_crop/domain/entities/crop.dart';
import 'package:krishi_sech/features/my_crop/presentation/crop_labels.dart';
import 'package:krishi_sech/features/my_crop/presentation/crop_asset.dart';
import 'package:krishi_sech/features/my_crop/presentation/crop_scope.dart';
import 'package:krishi_sech/l10n/l10n.dart';
import 'package:krishi_sech/shared/presentation/widgets/responsive_content.dart';
import 'package:krishi_sech/shared/presentation/widgets/app_pressable.dart';

class AddEditCropPage extends StatefulWidget {
  const AddEditCropPage({this.cropId, super.key});

  final String? cropId;

  @override
  State<AddEditCropPage> createState() => _AddEditCropPageState();
}

class _AddEditCropPageState extends State<AddEditCropPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _varietyController;
  late final TextEditingController _customNameController;
  late final TextEditingController _areaController;
  late final TextEditingController _farmController;
  late final TextEditingController _notesController;
  late final TextEditingController _seedBrandController;
  late final TextEditingController _fertilizerController;
  late final TextEditingController _pesticideController;
  CropKind? _kind;
  DateTime? _sowingDate;
  DateTime? _harvestDate;
  LandAreaUnit _areaUnit = LandAreaUnit.acre;
  GrowthStage _stage = GrowthStage.sowing;
  IrrigationType _irrigation = IrrigationType.manual;
  SoilType _soilType = SoilType.other;
  PlantingMethod _plantingMethod = PlantingMethod.other;
  CropHealth _health = CropHealth.healthy;
  bool _initialized = false;
  bool _saving = false;
  bool _moreDetailsExpanded = false;
  late final String _createRequestId = widget.cropId ?? _uuidV4();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    final crop = widget.cropId == null
        ? null
        : CropScope.of(context).cropById(widget.cropId!);
    _kind = crop?.kind;
    _sowingDate = crop?.sowingDate;
    _harvestDate = crop?.expectedHarvestDate;
    _areaUnit = crop?.landAreaUnit ?? LandAreaUnit.acre;
    _stage = crop?.growthStage ?? GrowthStage.sowing;
    _irrigation = crop?.irrigationType ?? IrrigationType.manual;
    _soilType = crop?.soilType ?? SoilType.other;
    _plantingMethod = crop?.plantingMethod ?? PlantingMethod.other;
    _health = crop?.health ?? CropHealth.healthy;
    _moreDetailsExpanded = crop != null;
    _varietyController = TextEditingController(text: crop?.variety);
    _customNameController = TextEditingController(text: crop?.customName);
    _areaController = TextEditingController(
      text: crop == null ? '' : crop.landArea.toString(),
    );
    _farmController = TextEditingController(text: crop?.farmName);
    _notesController = TextEditingController(text: crop?.notes);
    _seedBrandController = TextEditingController(text: crop?.seedBrand);
    _fertilizerController = TextEditingController(
      text: crop?.lastFertilizerUsed,
    );
    _pesticideController = TextEditingController(text: crop?.lastPesticideUsed);
    _initialized = true;
  }

  @override
  void dispose() {
    _varietyController.dispose();
    _customNameController.dispose();
    _areaController.dispose();
    _farmController.dispose();
    _notesController.dispose();
    _seedBrandController.dispose();
    _fertilizerController.dispose();
    _pesticideController.dispose();
    super.dispose();
  }

  Future<void> _pickSowingDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _sowingDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (date != null) setState(() => _sowingDate = date);
  }

  Future<void> _pickHarvestDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _harvestDate ?? DateTime.now().add(const Duration(days: 60)),
      firstDate: _sowingDate ?? DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 1500)),
    );
    if (date != null) setState(() => _harvestDate = date);
  }

  Future<void> _save() async {
    if (_saving) return;
    final valid = _formKey.currentState?.validate() ?? false;
    if (_kind == null || _sowingDate == null) {
      setState(() {});
      return;
    }
    if (!valid) return;
    if (_sowingDate!.isAfter(DateTime.now())) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.sowingDateFutureError)),
      );
      return;
    }

    setState(() => _saving = true);
    final controller = CropScope.of(context);
    final existing = widget.cropId == null
        ? null
        : controller.cropById(widget.cropId!);
    final now = DateTime.now();
    final crop = Crop(
      id: _createRequestId,
      userId: existing?.userId ?? 'local-user',
      kind: _kind!,
      customName: _kind == CropKind.other
          ? _customNameController.text.trim()
          : null,
      variety: _varietyController.text.trim(),
      sowingDate: _sowingDate!,
      landArea: double.parse(_areaController.text.trim()),
      landAreaUnit: _areaUnit,
      growthStage: _stage,
      irrigationType: _irrigation,
      soilType: _soilType,
      plantingMethod: _plantingMethod,
      seedBrand: _emptyToNull(_seedBrandController.text),
      lastFertilizerUsed: _emptyToNull(_fertilizerController.text),
      lastPesticideUsed: _emptyToNull(_pesticideController.text),
      farmName: _emptyToNull(_farmController.text),
      expectedHarvestDate: _harvestDate,
      notes: _emptyToNull(_notesController.text),
      health: _health,
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
    );
    final saved = widget.cropId == null
        ? await controller.addCrop(crop)
        : await controller.updateCrop(crop);
    if (!mounted) return;
    if (saved) {
      if (widget.cropId == null) {
        Navigator.of(context).pop(true);
        return;
      }
      final current = controller.cropById(crop.id);
      if (current != null &&
          current.variety == crop.variety &&
          current.health == crop.health) {
        Navigator.of(context).pop(true);
        return;
      }
      setState(() => _saving = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.cropServerError)));
    } else {
      setState(() => _saving = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.cropServerError)));
    }
  }

  String? _emptyToNull(String value) =>
      value.trim().isEmpty ? null : value.trim();

  String _uuidV4() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final value = bytes
        .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
        .join();
    return '${value.substring(0, 8)}-${value.substring(8, 12)}-'
        '${value.substring(12, 16)}-${value.substring(16, 20)}-'
        '${value.substring(20)}';
  }

  @override
  Widget build(BuildContext context) {
    if (!_initialized) return const SizedBox.shrink();
    return Scaffold(
      backgroundColor: const Color(0xFFF7FBF7),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        leading: AppPressable(
          haptic: AppPressableHaptic.selection,
          child: IconButton(
            key: const Key('add_crop_back_button'),
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.arrow_back_rounded),
          ),
        ),
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            key: const Key('add_crop_scroll_view'),
            physics: const AlwaysScrollableScrollPhysics(),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: EdgeInsets.only(
              bottom: 28 + MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Form(
                key: _formKey,
                child: ResponsiveContent(
                  padding: const EdgeInsets.fromLTRB(18, 4, 18, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _PageHeader(isEditing: widget.cropId != null),
                      const SizedBox(height: 20),
                      _SectionHeading(
                        icon: Icons.grass_rounded,
                        label: _selectCropLabel(context),
                      ),
                      const SizedBox(height: 10),
                      FormField<CropKind>(
                        key: const Key('crop_name_field'),
                        initialValue: _kind,
                        validator: (value) => value == null
                            ? context.l10n.cropNameRequired
                            : null,
                        builder: (field) => Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            LayoutBuilder(
                              builder: (context, constraints) {
                                final columns = constraints.maxWidth >= 430
                                    ? 3
                                    : 2;
                                return GridView.builder(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  itemCount: CropKind.values.length,
                                  gridDelegate:
                                      SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: columns,
                                        crossAxisSpacing: 9,
                                        mainAxisSpacing: 9,
                                        childAspectRatio: columns == 3
                                            ? 1.6
                                            : 2.05,
                                      ),
                                  itemBuilder: (context, index) {
                                    final kind = CropKind.values[index];
                                    return _CropOption(
                                      kind: kind,
                                      selected: _kind == kind,
                                      onTap: () {
                                        setState(() => _kind = kind);
                                        field.didChange(kind);
                                      },
                                    );
                                  },
                                );
                              },
                            ),
                            if (field.errorText != null) ...[
                              const SizedBox(height: 7),
                              Text(
                                field.errorText!,
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.error,
                                    ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      _SectionHeading(
                        icon: Icons.edit_note_rounded,
                        label: _basicDetailsLabel(context),
                      ),
                      const SizedBox(height: 10),
                      if (_kind == CropKind.other) ...[
                        TextFormField(
                          controller: _customNameController,
                          textInputAction: TextInputAction.next,
                          decoration: InputDecoration(
                            labelText: context.l10n.otherCropName,
                            prefixIcon: const Icon(Icons.eco_outlined),
                          ),
                          validator: (value) => value?.trim().isEmpty ?? true
                              ? context.l10n.cropNameRequired
                              : null,
                        ),
                      ],
                      const SizedBox(height: 12),
                      TextFormField(
                        key: const Key('crop_variety_field'),
                        controller: _varietyController,
                        textInputAction: TextInputAction.next,
                        decoration: InputDecoration(
                          labelText: context.l10n.variety,
                          prefixIcon: const Icon(Icons.category_outlined),
                        ),
                        validator: (value) => value?.trim().isEmpty ?? true
                            ? context.l10n.varietyRequired
                            : null,
                      ),
                      const SizedBox(height: 16),
                      _SectionHeading(
                        icon: Icons.calendar_month_outlined,
                        label: context.l10n.sowingDate,
                      ),
                      const SizedBox(height: 10),
                      _DateField(
                        key: const Key('crop_sowing_date'),
                        label: context.l10n.sowingDate,
                        date: _sowingDate,
                        errorText: _sowingDate == null
                            ? context.l10n.sowingDateRequired
                            : null,
                        onTap: _pickSowingDate,
                      ),
                      const SizedBox(height: 16),
                      _SectionHeading(
                        icon: Icons.landscape_outlined,
                        label: context.l10n.landArea,
                      ),
                      const SizedBox(height: 10),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: TextFormField(
                              key: const Key('crop_land_area'),
                              controller: _areaController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              textInputAction: TextInputAction.next,
                              decoration: InputDecoration(
                                labelText: context.l10n.landArea,
                                prefixIcon: const Icon(
                                  Icons.straighten_rounded,
                                ),
                              ),
                              validator: (value) {
                                final area = double.tryParse(
                                  value?.trim() ?? '',
                                );
                                return area == null || area <= 0
                                    ? context.l10n.landAreaPositive
                                    : null;
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: DropdownButtonFormField<LandAreaUnit>(
                              isExpanded: true,
                              initialValue: _areaUnit,
                              decoration: InputDecoration(
                                labelText: context.l10n.landAreaUnit,
                              ),
                              items: LandAreaUnit.values
                                  .map(
                                    (unit) => DropdownMenuItem(
                                      value: unit,
                                      child: Text(areaUnitLabel(context, unit)),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (value) {
                                if (value != null) {
                                  setState(() => _areaUnit = value);
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      _SectionHeading(
                        icon: Icons.location_on_outlined,
                        label: _farmLocationLabel(context),
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        key: const Key('crop_farm_location'),
                        controller: _farmController,
                        textInputAction: TextInputAction.next,
                        decoration: InputDecoration(
                          labelText: context.l10n.villageFarmOptional,
                          prefixIcon: const Icon(
                            Icons.add_location_alt_outlined,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      _OptionalSectionHeader(
                        expanded: _moreDetailsExpanded,
                        onTap: () => setState(
                          () => _moreDetailsExpanded = !_moreDetailsExpanded,
                        ),
                      ),
                      AnimatedSize(
                        duration: AppMotion.standard,
                        curve: AppMotion.standardCurve,
                        alignment: Alignment.topCenter,
                        child: _moreDetailsExpanded
                            ? Padding(
                                padding: const EdgeInsets.only(top: 10),
                                child: Column(
                                  children: [
                                    _EnumDropdown<GrowthStage>(
                                      label: context.l10n.currentGrowthStage,
                                      value: _stage,
                                      values: GrowthStage.values,
                                      labelBuilder: (value) =>
                                          growthStageLabel(context, value),
                                      onChanged: (value) =>
                                          setState(() => _stage = value),
                                    ),
                                    const SizedBox(height: 12),
                                    _EnumDropdown<IrrigationType>(
                                      label: context.l10n.irrigationMethod,
                                      value: _irrigation,
                                      values: IrrigationType.values,
                                      labelBuilder: (value) =>
                                          irrigationLabel(context, value),
                                      onChanged: (value) =>
                                          setState(() => _irrigation = value),
                                    ),
                                    const SizedBox(height: 12),
                                    _EnumDropdown<SoilType>(
                                      label: context.l10n.soilType,
                                      value: _soilType,
                                      values: SoilType.values,
                                      labelBuilder: (value) =>
                                          soilTypeLabel(context, value),
                                      onChanged: (value) =>
                                          setState(() => _soilType = value),
                                    ),
                                    const SizedBox(height: 12),
                                    _EnumDropdown<PlantingMethod>(
                                      label: context.l10n.plantingMethod,
                                      value: _plantingMethod,
                                      values: PlantingMethod.values,
                                      labelBuilder: (value) =>
                                          plantingMethodLabel(context, value),
                                      onChanged: (value) => setState(
                                        () => _plantingMethod = value,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    TextFormField(
                                      key: const Key('crop_seed_brand_field'),
                                      controller: _seedBrandController,
                                      decoration: InputDecoration(
                                        labelText: context.l10n.seedBrand,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    TextFormField(
                                      controller: _fertilizerController,
                                      decoration: InputDecoration(
                                        labelText:
                                            context.l10n.lastFertilizerUsed,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    TextFormField(
                                      controller: _pesticideController,
                                      decoration: InputDecoration(
                                        labelText:
                                            context.l10n.lastPesticideUsed,
                                      ),
                                    ),
                                    if (widget.cropId != null) ...[
                                      const SizedBox(height: 12),
                                      _EnumDropdown<CropHealth>(
                                        label: context.l10n.healthStatus,
                                        value: _health,
                                        values: CropHealth.values,
                                        labelBuilder: (value) =>
                                            cropHealthLabel(context, value),
                                        onChanged: (value) =>
                                            setState(() => _health = value),
                                      ),
                                    ],
                                    const SizedBox(height: 12),
                                    _DateField(
                                      label:
                                          context.l10n.expectedHarvestOptional,
                                      date: _harvestDate,
                                      onTap: _pickHarvestDate,
                                    ),
                                    const SizedBox(height: 12),
                                    TextFormField(
                                      key: const Key('crop_notes_field'),
                                      controller: _notesController,
                                      maxLines: 3,
                                      decoration: InputDecoration(
                                        labelText: context.l10n.notesOptional,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        child: AppPressable(
                          enabled: !_saving,
                          haptic: AppPressableHaptic.medium,
                          child: FilledButton(
                            key: const Key('save_crop_button'),
                            onPressed: _saving ? null : _save,
                            style: FilledButton.styleFrom(
                              minimumSize: const Size.fromHeight(58),
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(18),
                              ),
                              textStyle: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            child: _saving
                                ? const SizedBox.square(
                                    dimension: 20,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Text(context.l10n.saveCrop),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PageHeader extends StatelessWidget {
  const _PageHeader({required this.isEditing});

  final bool isEditing;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        isEditing ? context.l10n.editCrop : context.l10n.addCrop,
        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
          color: AppColors.primaryDark,
          fontWeight: FontWeight.w900,
          letterSpacing: -0.4,
        ),
      ),
      const SizedBox(height: 5),
      Text(
        _headerSubtitle(context, isEditing),
        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
          height: 1.3,
        ),
      ),
    ],
  );
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: AppColors.lightGreen,
          borderRadius: BorderRadius.circular(11),
        ),
        child: Icon(icon, color: AppColors.primary, size: 19),
      ),
      const SizedBox(width: 9),
      Expanded(
        child: Text(
          label,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: AppColors.primaryDark,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    ],
  );
}

class _OptionalSectionHeader extends StatelessWidget {
  const _OptionalSectionHeader({required this.expanded, required this.onTap});

  final bool expanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => AppPressable(
    key: const Key('more_details_toggle'),
    onTap: onTap,
    haptic: AppPressableHaptic.selection,
    child: Container(
      constraints: const BoxConstraints(minHeight: 58),
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F8F3),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFDDE9DC)),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.lightGreen,
              borderRadius: BorderRadius.circular(11),
            ),
            child: const Icon(
              Icons.tune_rounded,
              color: AppColors.primary,
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _moreDetailsLabel(context),
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: AppColors.primaryDark,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _moreDetailsHelper(context),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          AnimatedRotation(
            turns: expanded ? 0.5 : 0,
            duration: AppMotion.fast,
            curve: AppMotion.standardCurve,
            child: const Icon(
              Icons.keyboard_arrow_down_rounded,
              color: AppColors.primary,
              size: 26,
            ),
          ),
        ],
      ),
    ),
  );
}

class _CropOption extends StatelessWidget {
  const _CropOption({
    required this.kind,
    required this.selected,
    required this.onTap,
  });

  final CropKind kind;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => AppPressable(
    key: ValueKey('crop_option_${kind.name}'),
    onTap: onTap,
    haptic: AppPressableHaptic.selection,
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 140),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
      decoration: BoxDecoration(
        color: selected ? const Color(0xFFE3F3E7) : Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: selected
              ? AppColors.primary
              : Theme.of(context).colorScheme.outlineVariant,
          width: selected ? 1.6 : 1,
        ),
        boxShadow: selected
            ? [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: selected ? Colors.white : AppColors.lightGreen,
              borderRadius: BorderRadius.circular(12),
            ),
            padding: const EdgeInsets.all(3),
            child: Image.asset(
              cropAssetPath(kind),
              key: ValueKey('crop_asset_${kind.name}'),
              fit: BoxFit.contain,
              filterQuality: FilterQuality.medium,
              semanticLabel: cropKindOptionLabel(context, kind),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              cropKindOptionLabel(context, kind),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: AppColors.primaryDark,
                fontSize: 13,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
          ),
          if (selected)
            const Icon(
              Icons.check_circle_rounded,
              color: AppColors.primary,
              size: 18,
            ),
        ],
      ),
    ),
  );
}

String _headerSubtitle(BuildContext context, bool editing) =>
    switch (Localizations.localeOf(context).languageCode) {
      'bn' =>
        editing
            ? 'আপনার ফসলের তথ্য আপডেট করুন।'
            : 'আপনার ফসল সম্পর্কে কয়েকটি তথ্য দিন।',
      'hi' =>
        editing
            ? 'अपनी फसल की जानकारी अपडेट करें।'
            : 'अपनी फसल के बारे में कुछ जानकारी दें।',
      _ =>
        editing
            ? 'Update the details about your crop.'
            : 'Tell us a few details about your crop.',
    };

String _selectCropLabel(BuildContext context) =>
    switch (Localizations.localeOf(context).languageCode) {
      'bn' => 'ফসল নির্বাচন করুন',
      'hi' => 'फसल चुनें',
      _ => 'Select Crop',
    };

String _basicDetailsLabel(BuildContext context) =>
    switch (Localizations.localeOf(context).languageCode) {
      'bn' => 'ফসলের প্রাথমিক তথ্য',
      'hi' => 'फसल की सामान्य जानकारी',
      _ => 'Basic Crop Details',
    };

String _farmLocationLabel(BuildContext context) =>
    switch (Localizations.localeOf(context).languageCode) {
      'bn' => 'খামারের অবস্থান',
      'hi' => 'खेत का स्थान',
      _ => 'Farm Location',
    };

String _moreDetailsLabel(BuildContext context) =>
    switch (Localizations.localeOf(context).languageCode) {
      'bn' => 'আরও তথ্য (ঐচ্ছিক)',
      'hi' => 'अधिक जानकारी (वैकल्पिक)',
      _ => 'More Details (Optional)',
    };

String _moreDetailsHelper(BuildContext context) =>
    switch (Localizations.localeOf(context).languageCode) {
      'bn' => 'আরও ভালো পরামর্শের জন্য চাষের তথ্য যোগ করুন',
      'hi' => 'बेहतर सलाह के लिए खेती की जानकारी जोड़ें',
      _ => 'Add farming details for better guidance',
    };

class _EnumDropdown<T> extends StatelessWidget {
  const _EnumDropdown({
    required this.label,
    required this.value,
    required this.values,
    required this.labelBuilder,
    required this.onChanged,
  });
  final String label;
  final T value;
  final List<T> values;
  final String Function(T) labelBuilder;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<T>(
    isExpanded: true,
    initialValue: value,
    decoration: InputDecoration(labelText: label),
    items: values
        .map(
          (item) =>
              DropdownMenuItem(value: item, child: Text(labelBuilder(item))),
        )
        .toList(),
    onChanged: (item) {
      if (item != null) onChanged(item);
    },
  );
}

class _DateField extends StatelessWidget {
  const _DateField({
    required this.label,
    required this.date,
    required this.onTap,
    this.errorText,
    super.key,
  });
  final String label;
  final DateTime? date;
  final String? errorText;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            constraints: const BoxConstraints(minHeight: 58),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              border: Border.all(
                color: errorText == null
                    ? Theme.of(context).colorScheme.outlineVariant
                    : Theme.of(context).colorScheme.error,
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.calendar_today_outlined,
                  color: AppColors.primary,
                  size: 21,
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        date == null
                            ? context.l10n.selectDate
                            : MaterialLocalizations.of(
                                context,
                              ).formatMediumDate(date!),
                        style: const TextStyle(
                          color: AppColors.primaryDark,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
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
      if (errorText != null) ...[
        const SizedBox(height: 5),
        Padding(
          padding: const EdgeInsets.only(left: 12),
          child: Text(
            errorText!,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.error,
            ),
          ),
        ),
      ],
    ],
  );
}
