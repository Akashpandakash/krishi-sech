import 'dart:io';

import 'package:flutter/material.dart';
import 'package:krishi_sech/app/theme/app_colors.dart';
import 'package:krishi_sech/features/disease_scan/presentation/expert_support/expert_support_models.dart';
import 'package:krishi_sech/features/disease_scan/presentation/expert_support/expert_support_widgets.dart';
import 'package:krishi_sech/l10n/l10n.dart';
import 'package:krishi_sech/shared/presentation/widgets/responsive_content.dart';

class ExpertSupportReviewPage extends StatelessWidget {
  const ExpertSupportReviewPage({required this.arguments, super.key});
  final ExpertSupportRequest arguments;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.paleGreen,
    appBar: AppBar(
      title: Text(context.l10n.reviewSupportRequest),
      backgroundColor: AppColors.paleGreen,
      surfaceTintColor: Colors.transparent,
    ),
    body: SafeArea(
      top: false,
      child: SingleChildScrollView(
        key: const Key('expert_review_scroll'),
        child: ResponsiveContent(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 30),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ExpertContextCard(contextData: arguments.context),
              const SizedBox(height: 14),
              ExpertSectionCard(
                title: context.l10n.requestDetails,
                icon: Icons.fact_check_outlined,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _ReviewRow(
                      label: context.l10n.problemDescription,
                      value: arguments.problemDescription,
                    ),
                    _ReviewRow(
                      label: context.l10n.preferredLanguage,
                      value: _languageLabel(
                        context,
                        arguments.preferredLanguage,
                      ),
                    ),
                    if (arguments.photoPath != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        context.l10n.attachedPhoto,
                        style: Theme.of(context).textTheme.labelLarge,
                      ),
                      const SizedBox(height: 7),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Image.file(
                          File(arguments.photoPath!),
                          height: 150,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const SizedBox.shrink(),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),
              IntegrationNotice(text: context.l10n.expertServiceNotConnected),
              const SizedBox(height: 16),
              FilledButton.icon(
                key: const Key('support_setup_required'),
                onPressed: null,
                icon: const Icon(Icons.link_off_outlined),
                label: Text(context.l10n.supportSetupRequired),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _ReviewRow extends StatelessWidget {
  const _ReviewRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 3),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
      ],
    ),
  );
}

String _languageLabel(BuildContext context, ExpertSupportLanguage language) =>
    switch (language) {
      ExpertSupportLanguage.bengali => context.l10n.bangla,
      ExpertSupportLanguage.hindi => context.l10n.hindi,
      ExpertSupportLanguage.english => context.l10n.english,
    };
