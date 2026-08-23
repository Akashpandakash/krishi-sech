import 'dart:io';

import 'package:flutter/material.dart';
import 'package:krishi_sech/app/router/app_routes.dart';
import 'package:krishi_sech/app/theme/app_colors.dart';
import 'package:krishi_sech/app/theme/app_motion.dart';
import 'package:krishi_sech/features/disease_scan/data/repositories/image_picker_repository.dart';
import 'package:krishi_sech/features/disease_scan/domain/repositories/image_repository.dart';
import 'package:krishi_sech/features/disease_scan/presentation/expert_support/expert_support_models.dart';
import 'package:krishi_sech/features/disease_scan/presentation/expert_support/expert_support_widgets.dart';
import 'package:krishi_sech/l10n/l10n.dart';
import 'package:krishi_sech/shared/presentation/widgets/responsive_content.dart';

class ExpertSupportRequestPage extends StatefulWidget {
  const ExpertSupportRequestPage({
    required this.arguments,
    this.imageRepository,
    super.key,
  });

  final ExpertSupportContext arguments;
  final ImageRepository? imageRepository;

  @override
  State<ExpertSupportRequestPage> createState() =>
      _ExpertSupportRequestPageState();
}

class _ExpertSupportRequestPageState extends State<ExpertSupportRequestPage> {
  final _formKey = GlobalKey<FormState>();
  final _description = TextEditingController();
  late ExpertSupportLanguage _language;
  String? _photoPath;
  bool _pickingImage = false;

  ImageRepository get _images =>
      widget.imageRepository ?? ImagePickerRepository();

  @override
  void initState() {
    super.initState();
    _language = switch (WidgetsBinding
        .instance
        .platformDispatcher
        .locale
        .languageCode) {
      'bn' => ExpertSupportLanguage.bengali,
      'hi' => ExpertSupportLanguage.hindi,
      _ => ExpertSupportLanguage.english,
    };
  }

  @override
  void dispose() {
    _description.dispose();
    super.dispose();
  }

  Future<void> _choosePhoto() async {
    if (_pickingImage) return;
    final source = await AppMotion.showBottomSheet<_PhotoSource>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.camera_alt_outlined),
                title: Text(context.l10n.takePhoto),
                onTap: () => Navigator.pop(sheetContext, _PhotoSource.camera),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: Text(context.l10n.chooseFromGallery),
                onTap: () => Navigator.pop(sheetContext, _PhotoSource.gallery),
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
    if (source == null || !mounted) return;
    setState(() => _pickingImage = true);
    try {
      final path = source == _PhotoSource.camera
          ? await _images.takePhoto()
          : await _images.chooseFromGallery();
      if (mounted && path != null) setState(() => _photoPath = path);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.photoCouldNotBeAdded)),
        );
      }
    } finally {
      if (mounted) setState(() => _pickingImage = false);
    }
  }

  void _review() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pushNamed(
      AppRoutes.diseaseSupportReview,
      arguments: ExpertSupportRequest(
        context: widget.arguments,
        problemDescription: _description.text.trim(),
        preferredLanguage: _language,
        photoPath: _photoPath,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.paleGreen,
    appBar: AppBar(
      title: Text(context.l10n.prepareSupportRequest),
      backgroundColor: AppColors.paleGreen,
      surfaceTintColor: Colors.transparent,
    ),
    body: SafeArea(
      top: false,
      child: SingleChildScrollView(
        key: const Key('expert_request_scroll'),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom > 0 ? 20 : 0,
        ),
        child: ResponsiveContent(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 30),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ExpertContextCard(contextData: widget.arguments),
                const SizedBox(height: 14),
                ExpertSectionCard(
                  title: context.l10n.problemDescription,
                  icon: Icons.description_outlined,
                  child: TextFormField(
                    key: const Key('expert_problem_description'),
                    controller: _description,
                    minLines: 4,
                    maxLines: 7,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      hintText: context.l10n.problemDescriptionHint,
                    ),
                    validator: (value) => value?.trim().isEmpty ?? true
                        ? context.l10n.problemDescriptionRequired
                        : null,
                  ),
                ),
                const SizedBox(height: 14),
                ExpertSectionCard(
                  title: context.l10n.preferredLanguage,
                  icon: Icons.translate_outlined,
                  child: SegmentedButton<ExpertSupportLanguage>(
                    key: const Key('expert_preferred_language'),
                    segments: [
                      ButtonSegment(
                        value: ExpertSupportLanguage.bengali,
                        label: Text(context.l10n.bangla),
                      ),
                      ButtonSegment(
                        value: ExpertSupportLanguage.hindi,
                        label: Text(context.l10n.hindi),
                      ),
                      ButtonSegment(
                        value: ExpertSupportLanguage.english,
                        label: Text(context.l10n.english),
                      ),
                    ],
                    selected: {_language},
                    showSelectedIcon: false,
                    onSelectionChanged: (selection) =>
                        setState(() => _language = selection.first),
                  ),
                ),
                const SizedBox(height: 14),
                if (_photoPath != null) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: Image.file(
                      File(_photoPath!),
                      key: const Key('expert_optional_photo'),
                      height: 150,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                OutlinedButton.icon(
                  key: const Key('expert_add_photo'),
                  onPressed: _pickingImage ? null : _choosePhoto,
                  icon: _pickingImage
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.add_a_photo_outlined),
                  label: Text(
                    _photoPath == null
                        ? context.l10n.addPhotoOptional
                        : context.l10n.changePhoto,
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  key: const Key('review_support_request'),
                  onPressed: _review,
                  icon: const Icon(Icons.fact_check_outlined),
                  label: Text(context.l10n.reviewRequest),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

enum _PhotoSource { camera, gallery }
