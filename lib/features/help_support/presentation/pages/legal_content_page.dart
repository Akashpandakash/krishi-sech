import 'package:flutter/material.dart';
import 'package:krishi_sech/app/theme/app_colors.dart';
import 'package:krishi_sech/features/help_support/presentation/help_support_config.dart';
import 'package:krishi_sech/l10n/l10n.dart';
import 'package:krishi_sech/shared/presentation/widgets/responsive_content.dart';

enum LegalContentType { privacyPolicy, termsAndConditions }

class LegalContentPage extends StatelessWidget {
  const LegalContentPage({required this.type, super.key});

  final LegalContentType type;

  @override
  Widget build(BuildContext context) {
    final isPrivacy = type == LegalContentType.privacyPolicy;
    final title = isPrivacy
        ? context.l10n.privacyPolicy
        : context.l10n.termsAndConditions;
    final content = isPrivacy ? _privacyPolicy : _termsAndConditions;
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          key: Key(
            isPrivacy ? 'privacy_policy_scroll' : 'terms_conditions_scroll',
          ),
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          child: ResponsiveContent(
            padding: EdgeInsets.zero,
            child: Column(
              key: Key(
                isPrivacy
                    ? 'privacy_policy_content'
                    : 'terms_conditions_content',
              ),
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEAF6EE),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        isPrivacy
                            ? Icons.privacy_tip_outlined
                            : Icons.description_outlined,
                        color: AppColors.primary,
                        size: 28,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(
                                    color: AppColors.primaryDark,
                                    fontWeight: FontWeight.w800,
                                  ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              content.introduction,
                              style: Theme.of(
                                context,
                              ).textTheme.bodyMedium?.copyWith(height: 1.5),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                for (final section in content.sections) ...[
                  _LegalSectionCard(section: section),
                  const SizedBox(height: 12),
                ],
                Container(
                  key: const Key('legal_support_contact'),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF5F7F5),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFE0E6E1)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Contact',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              color: AppColors.primaryDark,
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Questions about this ${isPrivacy ? 'Privacy Policy' : 'Terms and Conditions'} may be sent to:',
                        style: Theme.of(
                          context,
                        ).textTheme.bodyMedium?.copyWith(height: 1.45),
                      ),
                      const SizedBox(height: 8),
                      const SelectableText(
                        HelpSupportConfig.supportEmail,
                        key: Key('legal_support_email'),
                        style: TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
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

class _LegalSectionCard extends StatelessWidget {
  const _LegalSectionCard({required this.section});

  final _LegalSection section;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0xFFE4E9E5)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          section.title,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: AppColors.primaryDark,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        for (var index = 0; index < section.paragraphs.length; index++) ...[
          Text(
            section.paragraphs[index],
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(height: 1.5),
          ),
          if (index != section.paragraphs.length - 1) const SizedBox(height: 8),
        ],
      ],
    ),
  );
}

class _LegalDocument {
  const _LegalDocument({required this.introduction, required this.sections});

  final String introduction;
  final List<_LegalSection> sections;
}

class _LegalSection {
  const _LegalSection({required this.title, required this.paragraphs});

  final String title;
  final List<String> paragraphs;
}

const _privacyPolicy = _LegalDocument(
  introduction:
      'This Privacy Policy explains how Krishi Sech handles information when you use the app and its current farming features.',
  sections: [
    _LegalSection(
      title: 'Information you provide',
      paragraphs: [
        'Krishi Sech may handle account and profile information, including your name, mobile number, preferred language, profile photo, and the location details you choose to provide.',
        'Farm and crop information may include farm details, crop names, varieties, sowing dates, land area, growth stages, health records, tasks, notes, and other farming details you enter.',
      ],
    ),
    _LegalSection(
      title: 'Location, photos, and feature inputs',
      paragraphs: [
        'Location information is used only when you provide it or allow location access for features such as local weather and farming context. You can manage location permissions through your device settings.',
        'When you choose camera or gallery features, Krishi Sech may handle the selected crop or profile image. Crop images submitted for Disease Scan are processed only to provide the requested scan experience.',
        'Questions and messages entered in the AI Assistant may be processed to provide a response and may be stored in app history where that feature is available.',
      ],
    ),
    _LegalSection(
      title: 'Market information',
      paragraphs: [
        'Information you enter for Market, Sell, or Purchase Request experiences may include produce details, quantity, price, location, availability, notes, and buyer or seller information required by the displayed form.',
        'Current marketplace request screens do not guarantee a completed purchase, payment, delivery, or logistics service.',
      ],
    ),
    _LegalSection(
      title: 'How information is used',
      paragraphs: [
        'Information is used to provide the app features you request, maintain your saved app experience, show relevant crop and farm context, process authenticated requests, and support troubleshooting and service operation.',
        'Some information may be processed on your device. Features that require the Krishi Sech backend or another configured service may send the information needed to provide that feature.',
      ],
    ),
    _LegalSection(
      title: 'Data retention and your choices',
      paragraphs: [
        'Information is retained only as reasonably needed to provide and maintain the available app features. Some information is stored locally on your device, while authenticated features may use backend storage.',
        'You can choose whether to provide optional information, manage device permissions, edit available profile and farm details, remove supported records, or stop using the app. Removing the app may remove information stored only on that device.',
      ],
    ),
    _LegalSection(
      title: 'Data security',
      paragraphs: [
        'Krishi Sech uses reasonable safeguards intended to protect information. No storage or transmission method can be guaranteed to be completely secure, so users should avoid entering unnecessary sensitive information.',
      ],
    ),
    _LegalSection(
      title: 'Changes to this policy',
      paragraphs: [
        'This policy may be updated when the app or its information practices change. The current in-app version will describe the policy that applies to the available service.',
      ],
    ),
  ],
);

const _termsAndConditions = _LegalDocument(
  introduction:
      'These Terms and Conditions describe the responsible use of the current Krishi Sech farming application and its available features.',
  sections: [
    _LegalSection(
      title: 'Using Krishi Sech',
      paragraphs: [
        'You are responsible for using the app lawfully and for providing accurate information when creating an account, maintaining farm or crop records, or using Market features.',
        'You must not misuse the app, interfere with its operation, attempt unauthorized access, submit harmful or deceptive content, or use another person’s information without permission.',
      ],
    ),
    _LegalSection(
      title: 'Agricultural and AI guidance',
      paragraphs: [
        'Crop, irrigation, fertilizer, seasonal, disease-risk, weather, and AI Assistant information is advisory. It may be incomplete, delayed, unavailable, or unsuitable for a particular field or situation.',
        'Disease Scan and AI responses are not guaranteed diagnoses or outcomes. Consider local field conditions, product instructions, and qualified agricultural advice before making important farming or safety decisions.',
      ],
    ),
    _LegalSection(
      title: 'Weather and market information',
      paragraphs: [
        'Weather, mandi prices, availability, and other time-sensitive information may be delayed, unavailable, or different from actual local conditions. Verify important information before acting on it.',
      ],
    ),
    _LegalSection(
      title: 'Listings and purchase requests',
      paragraphs: [
        'Farmers and buyers are responsible for the accuracy of information they provide in listings and request forms. Displaying a listing or preparing a purchase request does not guarantee approval, availability, quality, price, or a completed transaction.',
        'Checkout, payment, confirmed delivery, logistics, and guaranteed expert consultation are not provided unless the app clearly states that the relevant service is active. Current informational or integration-required screens must not be treated as transaction confirmation.',
      ],
    ),
    _LegalSection(
      title: 'Service availability',
      paragraphs: [
        'Krishi Sech may change, suspend, or discontinue features as the service evolves. Network, device, location, weather, AI, or other service dependencies may affect availability.',
      ],
    ),
    _LegalSection(
      title: 'Responsibility and limitations',
      paragraphs: [
        'You remain responsible for farming, financial, marketplace, and safety decisions made using information from the app. To the extent permitted by applicable rules, Krishi Sech is not responsible for losses caused by reliance on unavailable, delayed, incomplete, or inaccurate informational content.',
      ],
    ),
    _LegalSection(
      title: 'Changes to these terms',
      paragraphs: [
        'These terms may be updated as Krishi Sech features change. Continued use after an updated in-app version becomes available means you should review and follow the current terms.',
      ],
    ),
  ],
);
