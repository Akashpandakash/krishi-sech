import 'package:flutter/material.dart';
import 'package:krishi_sech/app/router/app_routes.dart';
import 'package:krishi_sech/app/theme/app_colors.dart';
import 'package:krishi_sech/features/market/presentation/produce_listing_text.dart';
import 'package:krishi_sech/features/market/presentation/wholesale/produce_purchase_request_models.dart';
import 'package:krishi_sech/features/market/presentation/wholesale/produce_purchase_widgets.dart';
import 'package:krishi_sech/l10n/l10n.dart';
import 'package:krishi_sech/shared/presentation/widgets/responsive_content.dart';

class ProduceReviewRequestPage extends StatefulWidget {
  const ProduceReviewRequestPage({required this.arguments, super.key});
  final ProduceReviewRequestArguments arguments;

  @override
  State<ProduceReviewRequestPage> createState() =>
      _ProduceReviewRequestPageState();
}

class _ProduceReviewRequestPageState extends State<ProduceReviewRequestPage> {
  late double _quantity;
  late ProduceFulfillmentPreference _preference;

  @override
  void initState() {
    super.initState();
    _quantity = widget.arguments.requestedQuantity;
    _preference = widget.arguments.buyerDetails.fulfillmentPreference;
  }

  ProduceReviewRequestArguments get _current => widget.arguments.copyWith(
    requestedQuantity: _quantity,
    buyerDetails: widget.arguments.buyerDetails.copyWith(
      fulfillmentPreference: _preference,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final listing = widget.arguments.listing;
    final buyer = widget.arguments.buyerDetails;
    final unit = produceUnitLabel(context, listing.quantityUnit);
    return Scaffold(
      backgroundColor: AppColors.paleGreen,
      appBar: AppBar(
        title: Text(context.l10n.reviewPurchaseRequest),
        backgroundColor: AppColors.paleGreen,
        surfaceTintColor: Colors.transparent,
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          key: const Key('produce_review_request'),
          padding: EdgeInsets.zero,
          children: [
            ResponsiveContent(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 30),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ProduceSummaryCard(listing: listing),
                  const SizedBox(height: 12),
                  ProduceSectionCard(
                    title: context.l10n.quantityAndEstimate,
                    icon: Icons.calculate_outlined,
                    child: Column(
                      children: [
                        ProduceQuantitySelector(
                          value: _quantity,
                          maximum: listing.quantity,
                          unit: unit,
                          onChanged: (value) =>
                              setState(() => _quantity = value),
                        ),
                        const SizedBox(height: 10),
                        ProduceInfoRow(
                          label: context.l10n.estimatedValue,
                          value: producePrice(listing.askingPrice * _quantity),
                        ),
                        Text(
                          context.l10n.estimatedValueNote,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  ProduceSectionCard(
                    title: context.l10n.buyerInformation,
                    icon: Icons.badge_outlined,
                    trailing: TextButton(
                      key: const Key('edit_produce_buyer_details'),
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(context.l10n.editBuyerDetails),
                    ),
                    child: Column(
                      children: [
                        ProduceInfoRow(
                          label: context.l10n.buyerBusinessName,
                          value: buyer.buyerName,
                        ),
                        ProduceInfoRow(
                          label: context.l10n.contactPerson,
                          value: buyer.contactPerson,
                        ),
                        ProduceInfoRow(
                          label: context.l10n.mobileNumber,
                          value: _maskedPhone(buyer.mobileNumber),
                        ),
                        if (buyer.businessName != null)
                          ProduceInfoRow(
                            label: context.l10n.businessFirmOptional,
                            value: buyer.businessName!,
                          ),
                        ProduceInfoRow(
                          label: context.l10n.buyerLocation,
                          value:
                              '${buyer.locality}, ${buyer.district}, ${buyer.state} - ${buyer.pinCode}',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  ProduceSectionCard(
                    title: context.l10n.fulfillmentPreference,
                    icon: Icons.local_shipping_outlined,
                    child: Column(
                      children: [
                        RadioGroup<ProduceFulfillmentPreference>(
                          groupValue: _preference,
                          onChanged: (value) {
                            if (value != null) {
                              setState(() => _preference = value);
                            }
                          },
                          child: Column(
                            children: [
                              Material(
                                color: Colors.transparent,
                                child: RadioListTile(
                                  value: ProduceFulfillmentPreference.pickup,
                                  title: Text(context.l10n.pickupFromFarmer),
                                ),
                              ),
                              Material(
                                color: Colors.transparent,
                                child: RadioListTile(
                                  value: ProduceFulfillmentPreference
                                      .requestDelivery,
                                  title: Text(context.l10n.requestDelivery),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (_preference ==
                            ProduceFulfillmentPreference.requestDelivery)
                          Text(
                            context.l10n.deliverySetupWarning,
                            style: const TextStyle(color: Color(0xFF805700)),
                          ),
                      ],
                    ),
                  ),
                  if (buyer.message != null) ...[
                    const SizedBox(height: 12),
                    ProduceSectionCard(
                      title: context.l10n.requestNote,
                      icon: Icons.chat_bubble_outline,
                      child: Text(buyer.message!),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF4DE),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.info_outline,
                          color: Color(0xFF855A00),
                        ),
                        const SizedBox(width: 9),
                        Expanded(child: Text(context.l10n.notAnOrderNotice)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    key: const Key('prepare_purchase_request'),
                    onPressed: () => Navigator.of(context).pushNamed(
                      AppRoutes.marketProduceRequestReady,
                      arguments: _current,
                    ),
                    icon: const Icon(Icons.description_outlined),
                    label: Text(context.l10n.preparePurchaseRequest),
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

String _maskedPhone(String value) {
  if (value.length < 6) return value;
  return '${value.substring(0, 2)}••••${value.substring(value.length - 2)}';
}
