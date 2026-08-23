import 'dart:io';

import 'package:flutter/material.dart';
import 'package:krishi_sech/app/theme/app_colors.dart';
import 'package:krishi_sech/features/disease_scan/presentation/expert_support/expert_support_models.dart';
import 'package:krishi_sech/features/my_crop/domain/entities/crop.dart';
import 'package:krishi_sech/features/my_crop/presentation/crop_asset.dart';
import 'package:krishi_sech/l10n/l10n.dart';

class ExpertContextCard extends StatelessWidget {
  const ExpertContextCard({required this.contextData, super.key});

  final ExpertSupportContext contextData;

  @override
  Widget build(BuildContext context) {
    if (!contextData.hasCrop &&
        !contextData.hasIssue &&
        !contextData.hasSeverity &&
        contextData.imagePath == null) {
      return _Surface(
        child: Row(
          children: [
            const Icon(Icons.info_outline, color: AppColors.primary),
            const SizedBox(width: 12),
            Expanded(child: Text(context.l10n.expertSupportNoContext)),
          ],
        ),
      );
    }

    final cropKind = _cropKind(contextData.cropName);
    return _Surface(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 82,
            height: 82,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.lightGreen,
              borderRadius: BorderRadius.circular(18),
            ),
            child: cropKind == null
                ? _ScanImage(path: contextData.imagePath)
                : Image.asset(
                    cropAssetPath(cropKind),
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) =>
                        _ScanImage(path: contextData.imagePath),
                  ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (contextData.hasCrop)
                  Text(
                    contextData.cropName!,
                    key: const Key('expert_support_crop'),
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryDark,
                    ),
                  ),
                Text(
                  context.l10n.cropHealthSupport,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                if (contextData.hasIssue) ...[
                  const SizedBox(height: 10),
                  Text(
                    context.l10n.detectedIssue,
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                  Text(
                    contextData.issue!,
                    key: const Key('expert_support_issue'),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ],
                if (contextData.hasSeverity) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    children: [
                      Text('${context.l10n.riskLevel}:'),
                      Text(
                        contextData.severity!,
                        key: const Key('expert_support_severity'),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ExpertSectionCard extends StatelessWidget {
  const ExpertSectionCard({
    required this.title,
    required this.icon,
    required this.child,
    super.key,
  });

  final String title;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) => _Surface(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: AppColors.primary),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                title,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppColors.primaryDark,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        child,
      ],
    ),
  );
}

class IntegrationNotice extends StatelessWidget {
  const IntegrationNotice({required this.text, super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(
      color: const Color(0xFFFFF8E7),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.info_outline, color: AppColors.warning, size: 21),
        const SizedBox(width: 9),
        Expanded(child: Text(text)),
      ],
    ),
  );
}

class _Surface extends StatelessWidget {
  const _Surface({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      boxShadow: const [
        BoxShadow(
          color: Color(0x110F4424),
          blurRadius: 18,
          offset: Offset(0, 6),
        ),
      ],
    ),
    child: child,
  );
}

class _ScanImage extends StatelessWidget {
  const _ScanImage({this.path});
  final String? path;

  @override
  Widget build(BuildContext context) {
    final path = this.path;
    if (path == null || path.isEmpty) {
      return const Icon(Icons.eco_outlined, color: AppColors.primary, size: 42);
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Image.file(
        File(path),
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) =>
            const Icon(Icons.eco_outlined, color: AppColors.primary, size: 42),
      ),
    );
  }
}

CropKind? _cropKind(String? name) {
  final normalized = name?.trim().toLowerCase() ?? '';
  for (final kind in CropKind.values) {
    if (normalized == kind.name || normalized.contains(kind.name)) return kind;
  }
  if (normalized.contains('rice') || normalized.contains('ধান')) {
    return CropKind.paddy;
  }
  if (normalized.contains('eggplant') || normalized.contains('aubergine')) {
    return CropKind.brinjal;
  }
  return null;
}
