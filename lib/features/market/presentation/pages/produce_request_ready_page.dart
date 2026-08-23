import 'package:flutter/material.dart';
import 'package:krishi_sech/app/theme/app_colors.dart';
import 'package:krishi_sech/features/market/presentation/produce_listing_text.dart';
import 'package:krishi_sech/features/market/presentation/wholesale/produce_purchase_request_models.dart';
import 'package:krishi_sech/features/market/presentation/wholesale/produce_purchase_widgets.dart';
import 'package:krishi_sech/l10n/l10n.dart';
import 'package:krishi_sech/shared/presentation/widgets/responsive_content.dart';

class ProduceRequestReadyPage extends StatelessWidget {
  const ProduceRequestReadyPage({required this.arguments, super.key});
  final ProduceReviewRequestArguments arguments;

  @override
  Widget build(BuildContext context) {
    final listing = arguments.listing;
    return Scaffold(
      backgroundColor: AppColors.paleGreen,
      appBar: AppBar(
        title: Text(context.l10n.purchaseRequestReady),
        backgroundColor: AppColors.paleGreen,
        surfaceTintColor: Colors.transparent,
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          key: const Key('produce_request_ready'),
          padding: EdgeInsets.zero,
          children: [
            ResponsiveContent(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFDFF4E3), Color(0xFFF9FCF9)],
                      ),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Column(
                      children: [
                        Container(
                          width: 62,
                          height: 62,
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.request_quote_outlined,
                            color: AppColors.primary,
                            size: 32,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          context.l10n.purchaseRequestReady,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(
                                color: AppColors.primaryDark,
                                fontWeight: FontWeight.w900,
                              ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          context.l10n.purchaseRequestReadyMessage,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  ProduceSummaryCard(listing: listing),
                  const SizedBox(height: 12),
                  ProduceSectionCard(
                    title: context.l10n.quantityAndEstimate,
                    icon: Icons.calculate_outlined,
                    child: Column(
                      children: [
                        ProduceInfoRow(
                          label: context.l10n.requestQuantity,
                          value:
                              '${produceNumber(arguments.requestedQuantity)} ${produceUnitLabel(context, listing.quantityUnit)}',
                        ),
                        ProduceInfoRow(
                          label: context.l10n.estimatedValue,
                          value: producePrice(arguments.estimatedValue),
                        ),
                        ProduceInfoRow(
                          label: context.l10n.fulfillmentPreference,
                          value:
                              arguments.buyerDetails.fulfillmentPreference ==
                                  ProduceFulfillmentPreference.pickup
                              ? context.l10n.pickupFromFarmer
                              : context.l10n.requestDelivery,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF3DD),
                      borderRadius: BorderRadius.circular(17),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.pending_actions_outlined,
                          color: Color(0xFF855A00),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(context.l10n.farmerResponsePending),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    key: const Key('submission_setup_required'),
                    onPressed: null,
                    icon: const Icon(Icons.lock_clock_outlined),
                    label: Text(context.l10n.submissionSetupRequired),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
