import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:krishi_sech/app/theme/app_colors.dart';
import 'package:krishi_sech/features/disease_scan/data/repositories/image_picker_repository.dart';
import 'package:krishi_sech/features/disease_scan/domain/repositories/image_repository.dart';
import 'package:krishi_sech/features/market/domain/entities/produce_listing.dart';
import 'package:krishi_sech/features/market/presentation/controllers/produce_listing_controller.dart';
import 'package:krishi_sech/features/market/presentation/produce_listing_text.dart';
import 'package:krishi_sech/features/my_crop/domain/entities/crop.dart';
import 'package:krishi_sech/features/my_crop/presentation/crop_asset.dart';
import 'package:krishi_sech/l10n/l10n.dart';
import 'package:krishi_sech/shared/presentation/widgets/app_pressable.dart';

class SellProductPage extends StatefulWidget {
  const SellProductPage({
    super.key,
    required this.controller,
    this.listing,
    this.imageRepository,
    this.initialLocation,
  });

  final ProduceListingController controller;
  final ProduceListing? listing;
  final ImageRepository? imageRepository;
  final String? initialLocation;

  @override
  State<SellProductPage> createState() => _SellProductPageState();
}

class _SellProductPageState extends State<SellProductPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _quantityController;
  late final TextEditingController _priceController;
  late final TextEditingController _qualityController;
  late final TextEditingController _locationController;
  late final TextEditingController _notesController;
  CropKind? _crop;
  ProduceQuantityUnit _quantityUnit = ProduceQuantityUnit.quintal;
  ProduceQuantityUnit _priceUnit = ProduceQuantityUnit.quintal;
  ProduceAvailability _availability = ProduceAvailability.availableNow;
  DateTime? _availableFrom;
  String? _imagePath;
  bool _submitting = false;

  ImageRepository get _imageRepository =>
      widget.imageRepository ?? ImagePickerRepository();

  @override
  void initState() {
    super.initState();
    final listing = widget.listing;
    _crop = listing?.crop;
    _quantityController = TextEditingController(
      text: listing == null ? '' : _number(listing.quantity),
    );
    _priceController = TextEditingController(
      text: listing == null ? '' : _number(listing.askingPrice),
    );
    _qualityController = TextEditingController(text: listing?.quality ?? '');
    _locationController = TextEditingController(text: listing?.location ?? '');
    _notesController = TextEditingController(text: listing?.notes ?? '');
    _quantityUnit = listing?.quantityUnit ?? ProduceQuantityUnit.quintal;
    _priceUnit = listing?.priceUnit ?? ProduceQuantityUnit.quintal;
    _availability = listing?.availability ?? ProduceAvailability.availableNow;
    _availableFrom = listing?.availableFrom;
    _imagePath = listing?.imagePath;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _locationController.text.trim().isNotEmpty) return;
      _locationController.text = widget.initialLocation ?? '';
    });
  }

  @override
  void dispose() {
    _quantityController.dispose();
    _priceController.dispose();
    _qualityController.dispose();
    _locationController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  String _number(double value) => value == value.roundToDouble()
      ? value.toInt().toString()
      : value.toString();

  Future<void> _pickImage(bool camera) async {
    try {
      final path = camera
          ? await _imageRepository.takePhoto()
          : await _imageRepository.chooseFromGallery();
      if (mounted && path != null) setState(() => _imagePath = path);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.sellPhotoUnavailable)),
      );
    }
  }

  Future<void> _replaceImage() async {
    final useCamera = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                key: const Key('sell_replace_camera'),
                leading: const Icon(Icons.camera_alt_outlined),
                title: Text(context.l10n.takePhoto),
                onTap: () => Navigator.pop(sheetContext, true),
              ),
              ListTile(
                key: const Key('sell_replace_gallery'),
                leading: const Icon(Icons.photo_library_outlined),
                title: Text(context.l10n.chooseFromGallery),
                onTap: () => Navigator.pop(sheetContext, false),
              ),
            ],
          ),
        ),
      ),
    );
    if (useCamera != null && mounted) await _pickImage(useCamera);
  }

  Future<void> _selectDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _availableFrom ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (mounted && selected != null) setState(() => _availableFrom = selected);
  }

  Future<void> _submit() async {
    if (_submitting || !_formKey.currentState!.validate()) return;
    if (_crop == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.sellCropRequired)));
      return;
    }
    if (_availability == ProduceAvailability.availableFrom &&
        _availableFrom == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.sellDateRequired)));
      return;
    }
    setState(() => _submitting = true);
    final current = widget.listing;
    final listing = ProduceListing(
      id: current?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
      crop: _crop!,
      quantity: double.parse(_quantityController.text.trim()),
      quantityUnit: _quantityUnit,
      askingPrice: double.parse(_priceController.text.trim()),
      priceUnit: _priceUnit,
      availability: _availability,
      availableFrom: _availability == ProduceAvailability.availableFrom
          ? _availableFrom
          : null,
      location: _locationController.text.trim(),
      quality: _emptyToNull(_qualityController.text),
      notes: _emptyToNull(_notesController.text),
      imagePath: _imagePath,
      status: current?.status ?? ProduceListingStatus.underReview,
      createdAt: current?.createdAt ?? DateTime.now(),
    );
    final saved = current == null
        ? await widget.controller.add(listing)
        : await widget.controller.update(listing);
    if (!mounted) return;
    setState(() => _submitting = false);
    if (saved) {
      Navigator.of(context).pop(true);
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.sellSubmitError)));
    }
  }

  String? _emptyToNull(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.lightBackground,
      appBar: AppBar(
        title: Text(
          widget.listing == null
              ? context.l10n.sellProduct
              : context.l10n.editListing,
        ),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            key: const Key('sell_product_form'),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: EdgeInsets.fromLTRB(
              16,
              12,
              16,
              24 + MediaQuery.viewInsetsOf(context).bottom,
            ),
            children: [
              _StepSection(
                step: 1,
                icon: Icons.spa_outlined,
                title: context.l10n.sellSelectCrop,
                child: GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: CropKind.values.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                    childAspectRatio: 2.65,
                  ),
                  itemBuilder: (context, index) {
                    final crop = CropKind.values[index];
                    final selected = _crop == crop;
                    return AppPressable(
                      onTap: () => setState(() => _crop = crop),
                      haptic: AppPressableHaptic.selection,
                      child: Container(
                        key: Key('sell_crop_${crop.name}'),
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        decoration: BoxDecoration(
                          color: selected ? AppColors.lightGreen : Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: selected
                                ? AppColors.primary
                                : const Color(0xFFDDE7DF),
                            width: selected ? 2 : 1,
                          ),
                        ),
                        child: Stack(
                          children: [
                            Row(
                              children: [
                                Image.asset(
                                  cropAssetPath(crop),
                                  width: 38,
                                  height: 38,
                                  fit: BoxFit.contain,
                                ),
                                const SizedBox(width: 5),
                                Expanded(
                                  child: Text(
                                    produceCropLabel(context, crop),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                if (selected) const SizedBox(width: 14),
                              ],
                            ),
                            if (selected)
                              const Positioned(
                                right: 0,
                                top: 6,
                                child: Icon(
                                  Icons.check_circle,
                                  size: 16,
                                  color: AppColors.primary,
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              _StepSection(
                step: 2,
                icon: Icons.add_a_photo_outlined,
                title: context.l10n.sellProductPhotos,
                child: Column(
                  children: [
                    if (_imagePath != null) ...[
                      Container(
                        key: const Key('sell_photo_preview'),
                        height: 116,
                        width: double.infinity,
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(
                          color: AppColors.paleGreen,
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: Image.file(
                          File(_imagePath!),
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const Icon(
                            Icons.image_not_supported_outlined,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 7),
                      Row(
                        children: [
                          const Icon(
                            Icons.check_circle,
                            size: 18,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              context.l10n.sellPhotoAdded,
                              style: const TextStyle(
                                color: AppColors.primaryDark,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          TextButton.icon(
                            key: const Key('sell_replace_photo'),
                            onPressed: _replaceImage,
                            icon: const Icon(Icons.swap_horiz, size: 18),
                            label: Text(context.l10n.sellReplacePhoto),
                          ),
                          IconButton(
                            key: const Key('sell_remove_photo'),
                            tooltip: context.l10n.sellRemovePhoto,
                            onPressed: () => setState(() => _imagePath = null),
                            icon: const Icon(Icons.delete_outline),
                          ),
                        ],
                      ),
                    ] else
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              key: const Key('sell_take_photo'),
                              onPressed: () => _pickImage(true),
                              icon: const Icon(Icons.camera_alt_outlined),
                              label: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(context.l10n.takePhoto),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton.icon(
                              key: const Key('sell_choose_gallery'),
                              onPressed: () => _pickImage(false),
                              icon: const Icon(Icons.photo_library_outlined),
                              label: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(context.l10n.chooseFromGallery),
                              ),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
              _StepSection(
                step: 3,
                icon: Icons.currency_rupee,
                title: context.l10n.sellSellingDetails,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _CompactFieldLabel(context.l10n.sellAvailableQuantity),
                    const SizedBox(height: 6),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: TextFormField(
                            key: const Key('sell_quantity'),
                            controller: _quantityController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(
                                RegExp(r'[0-9.]'),
                              ),
                            ],
                            decoration: InputDecoration(
                              labelText: context.l10n.sellQuantity,
                            ),
                            validator: _positiveValidator,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _unitDropdown(_quantityUnit, (value) {
                            setState(() => _quantityUnit = value);
                          }, const Key('sell_quantity_unit')),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _CompactFieldLabel(context.l10n.sellAskingPrice),
                    const SizedBox(height: 6),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: TextFormField(
                            key: const Key('sell_price'),
                            controller: _priceController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(
                                RegExp(r'[0-9.]'),
                              ),
                            ],
                            decoration: InputDecoration(
                              labelText: context.l10n.sellPrice,
                              prefixText: '₹ ',
                            ),
                            validator: _positiveValidator,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _unitDropdown(
                            _priceUnit,
                            (value) => setState(() => _priceUnit = value),
                            const Key('sell_price_unit'),
                            label: context.l10n.sellPerUnit,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _CompactFieldLabel(context.l10n.sellQualityOptional),
                    const SizedBox(height: 6),
                    TextFormField(
                      key: const Key('sell_quality'),
                      controller: _qualityController,
                      decoration: InputDecoration(
                        isDense: true,
                        hintText: context.l10n.sellQualityHint,
                        prefixIcon: const Icon(
                          Icons.workspace_premium_outlined,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              _StepSection(
                step: 4,
                icon: Icons.event_available_outlined,
                title: context.l10n.sellAvailability,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SegmentedButton<ProduceAvailability>(
                      selectedIcon: const Icon(Icons.check, size: 17),
                      style: ButtonStyle(
                        backgroundColor: WidgetStateProperty.resolveWith(
                          (states) => states.contains(WidgetState.selected)
                              ? AppColors.lightGreen
                              : Colors.white,
                        ),
                        foregroundColor: WidgetStateProperty.resolveWith(
                          (states) => states.contains(WidgetState.selected)
                              ? AppColors.primaryDark
                              : const Color(0xFF4A5B50),
                        ),
                      ),
                      segments: [
                        ButtonSegment(
                          value: ProduceAvailability.availableNow,
                          label: Text(
                            context.l10n.sellAvailableNow,
                            key: const Key('sell_available_now_option'),
                          ),
                        ),
                        ButtonSegment(
                          value: ProduceAvailability.availableFrom,
                          label: Text(
                            context.l10n.sellAvailableFrom,
                            key: const Key('sell_available_from_option'),
                          ),
                        ),
                      ],
                      selected: {_availability},
                      onSelectionChanged: (value) =>
                          setState(() => _availability = value.first),
                    ),
                    if (_availability == ProduceAvailability.availableFrom) ...[
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        key: const Key('sell_availability_date'),
                        onPressed: _selectDate,
                        icon: const Icon(Icons.calendar_today_outlined),
                        label: Text(
                          _availableFrom == null
                              ? context.l10n.selectDate
                              : DateFormat.yMMMd().format(_availableFrom!),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    _CompactFieldLabel(context.l10n.sellCollectionLocation),
                    const SizedBox(height: 6),
                    TextFormField(
                      key: const Key('sell_location'),
                      controller: _locationController,
                      maxLines: 1,
                      decoration: InputDecoration(
                        isDense: true,
                        prefixIcon: const Icon(Icons.location_on_outlined),
                        hintText: context.l10n.sellLocationHint,
                      ),
                      validator: (value) => value?.trim().isEmpty ?? true
                          ? context.l10n.requiredField
                          : null,
                    ),
                  ],
                ),
              ),
              _StepSection(
                step: 5,
                icon: Icons.notes_outlined,
                title: context.l10n.sellNotesOptional,
                child: TextFormField(
                  key: const Key('sell_notes'),
                  controller: _notesController,
                  minLines: 2,
                  maxLines: 5,
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: context.l10n.sellNotesHint,
                  ),
                ),
              ),
              AppPressable(
                enabled: !_submitting,
                haptic: AppPressableHaptic.medium,
                child: FilledButton.icon(
                  key: const Key('sell_submit'),
                  onPressed: _submitting ? null : _submit,
                  icon: _submitting
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.verified_outlined),
                  label: Text(context.l10n.sellSubmitForReview),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String? _positiveValidator(String? value) {
    final parsed = double.tryParse(value?.trim() ?? '');
    return parsed == null || parsed <= 0
        ? context.l10n.sellPositiveNumber
        : null;
  }

  Widget _unitDropdown(
    ProduceQuantityUnit value,
    ValueChanged<ProduceQuantityUnit> onChanged,
    Key key, {
    String? label,
  }) => DropdownButtonFormField<ProduceQuantityUnit>(
    key: key,
    initialValue: value,
    isExpanded: true,
    decoration: InputDecoration(labelText: label ?? context.l10n.sellUnit),
    items: [
      for (final unit in ProduceQuantityUnit.values)
        DropdownMenuItem(
          value: unit,
          child: Text(
            produceUnitLabel(context, unit),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
    ],
    onChanged: (unit) {
      if (unit != null) onChanged(unit);
    },
  );
}

class _StepSection extends StatelessWidget {
  const _StepSection({
    required this.step,
    required this.icon,
    required this.title,
    required this.child,
  });

  final int step;
  final IconData icon;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.all(11),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(19),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0A173E25),
          blurRadius: 12,
          offset: Offset(0, 3),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 30,
              height: 30,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: AppColors.lightGreen,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 17, color: AppColors.primary),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '$step. $title',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: AppColors.primaryDark,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        child,
      ],
    ),
  );
}

class _CompactFieldLabel extends StatelessWidget {
  const _CompactFieldLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Text(
    label,
    style: Theme.of(context).textTheme.labelLarge?.copyWith(
      color: AppColors.primaryDark,
      fontWeight: FontWeight.w700,
    ),
  );
}
