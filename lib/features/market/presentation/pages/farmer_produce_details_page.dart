import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:krishi_sech/app/router/app_routes.dart';
import 'package:krishi_sech/app/theme/app_colors.dart';
import 'package:krishi_sech/features/market/domain/entities/produce_listing.dart';
import 'package:krishi_sech/features/market/presentation/produce_listing_text.dart';
import 'package:krishi_sech/features/market/presentation/wholesale/produce_purchase_request_models.dart';
import 'package:krishi_sech/features/market/presentation/wholesale/produce_purchase_widgets.dart';
import 'package:krishi_sech/l10n/l10n.dart';
import 'package:krishi_sech/shared/presentation/widgets/responsive_content.dart';

class FarmerProduceDetailsPage extends StatefulWidget {
  const FarmerProduceDetailsPage({super.key, required this.listing});
  final ProduceListing listing;

  @override
  State<FarmerProduceDetailsPage> createState() =>
      _FarmerProduceDetailsPageState();
}

class _FarmerProduceDetailsPageState extends State<FarmerProduceDetailsPage> {
  late double _quantity;

  bool get _eligible =>
      widget.listing.status == ProduceListingStatus.live &&
      widget.listing.quantity > 0;

  @override
  void initState() {
    super.initState();
    _quantity = widget.listing.quantity < 1 ? widget.listing.quantity : 1;
  }

  @override
  Widget build(BuildContext context) {
    final listing = widget.listing;
    final unit = produceUnitLabel(context, listing.quantityUnit);
    final estimate = listing.askingPrice * _quantity;
    return Scaffold(
      backgroundColor: AppColors.paleGreen,
      appBar: AppBar(
        title: Text(context.l10n.farmerProduceDetails),
        backgroundColor: AppColors.paleGreen,
        surfaceTintColor: Colors.transparent,
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          key: const Key('farmer_produce_details'),
          padding: EdgeInsets.zero,
          children: [
            ResponsiveContent(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ProduceSummaryCard(listing: listing),
                  const SizedBox(height: 12),
                  ProduceSectionCard(
                    title: context.l10n.produceSummary,
                    icon: Icons.inventory_2_outlined,
                    child: Column(
                      children: [
                        ProduceInfoRow(
                          label: context.l10n.sellAvailableQuantity,
                          value: '${produceNumber(listing.quantity)} $unit',
                        ),
                        ProduceInfoRow(
                          label: context.l10n.sellAvailability,
                          value:
                              listing.availability ==
                                  ProduceAvailability.availableNow
                              ? context.l10n.sellAvailableNow
                              : context.l10n.sellAvailableFromDate(
                                  DateFormat.yMMMd().format(
                                    listing.availableFrom!,
                                  ),
                                ),
                        ),
                        ProduceInfoRow(
                          label: context.l10n.sellCollectionLocation,
                          value: listing.location,
                        ),
                        if (listing.quality?.trim().isNotEmpty ?? false)
                          ProduceInfoRow(
                            label: context.l10n.sellQualityOptional,
                            value: listing.quality!,
                          ),
                        if (listing.notes?.trim().isNotEmpty ?? false)
                          ProduceInfoRow(
                            label: context.l10n.sellNotesOptional,
                            value: listing.notes!,
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (_eligible) ...[
                    ProduceSectionCard(
                      title: context.l10n.requestQuantity,
                      icon: Icons.scale_outlined,
                      child: Column(
                        children: [
                          ProduceQuantitySelector(
                            value: _quantity,
                            maximum: listing.quantity,
                            unit: unit,
                            onChanged: (value) =>
                                setState(() => _quantity = value),
                          ),
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.lightGreen,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(context.l10n.estimatedValue),
                                ),
                                Text(
                                  producePrice(estimate),
                                  key: const Key('produce_estimated_value'),
                                  style: Theme.of(context).textTheme.titleLarge
                                      ?.copyWith(
                                        color: AppColors.primaryDark,
                                        fontWeight: FontWeight.w900,
                                      ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            context.l10n.estimatedValueNote,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    FilledButton.icon(
                      key: const Key('send_purchase_request'),
                      onPressed: () => Navigator.of(context).pushNamed(
                        AppRoutes.marketProducePurchaseRequest,
                        arguments: ProducePurchaseRequestArguments(
                          listing: listing,
                          requestedQuantity: _quantity,
                        ),
                      ),
                      icon: const Icon(Icons.request_quote_outlined),
                      label: Text(context.l10n.sendPurchaseRequest),
                    ),
                  ] else
                    Container(
                      key: const Key('farmer_purchase_unavailable'),
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF5E5),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.info_outline,
                            color: Color(0xFF9A6500),
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Text(context.l10n.produceListingUnavailable),
                          ),
                        ],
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
}
