import 'package:flutter/material.dart';
import 'package:krishi_sech/app/router/app_routes.dart';
import 'package:krishi_sech/app/theme/app_colors.dart';
import 'package:krishi_sech/features/disease_scan/presentation/expert_support/expert_support_models.dart';
import 'package:krishi_sech/features/disease_scan/presentation/expert_support/expert_support_widgets.dart';
import 'package:krishi_sech/l10n/l10n.dart';
import 'package:krishi_sech/shared/presentation/widgets/responsive_content.dart';

class ExpertSupportPage extends StatelessWidget {
  const ExpertSupportPage({required this.arguments, super.key});
  final ExpertSupportContext arguments;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.paleGreen,
    appBar: AppBar(
      title: Text(context.l10n.expertSupport),
      backgroundColor: AppColors.paleGreen,
      surfaceTintColor: Colors.transparent,
    ),
    body: SafeArea(
      top: false,
      child: SingleChildScrollView(
        key: const Key('expert_support_scroll'),
        child: ResponsiveContent(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                context.l10n.expertSupportSubtitle,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const SizedBox(height: 16),
              ExpertContextCard(contextData: arguments),
              const SizedBox(height: 16),
              ExpertSectionCard(
                title: context.l10n.howWouldYouLikeHelp,
                icon: Icons.support_agent_outlined,
                child: Column(
                  children: [
                    _SupportOption(
                      icon: Icons.forum_outlined,
                      title: context.l10n.askAnExpert,
                      description: context.l10n.askAnExpertDescription,
                    ),
                    _SupportOption(
                      icon: Icons.calendar_month_outlined,
                      title: context.l10n.scheduleConsultation,
                      description: context.l10n.scheduleConsultationDescription,
                    ),
                    _SupportOption(
                      icon: Icons.call_outlined,
                      title: context.l10n.callSupport,
                      description: context.l10n.callSupportDescription,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                key: const Key('prepare_support_request'),
                onPressed: () => Navigator.of(context).pushNamed(
                  AppRoutes.diseaseSupportRequest,
                  arguments: arguments,
                ),
                icon: const Icon(Icons.edit_note_outlined),
                label: Text(context.l10n.prepareSupportRequest),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _SupportOption extends StatelessWidget {
  const _SupportOption({
    required this.icon,
    required this.title,
    required this.description,
  });
  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppColors.lightGreen,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.primary, size: 27),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 3),
                Text(description),
                const SizedBox(height: 7),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    context.l10n.comingSoon,
                    style: const TextStyle(
                      color: AppColors.primaryDark,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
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
