import 'dart:io';

import 'package:flutter/material.dart';
import 'package:krishi_sech/app/theme/app_colors.dart';
import 'package:krishi_sech/features/disease_scan/domain/repositories/image_repository.dart';
import 'package:krishi_sech/features/location/presentation/location_scope.dart';
import 'package:krishi_sech/features/market/domain/entities/produce_listing.dart';
import 'package:krishi_sech/features/market/presentation/controllers/produce_listing_controller.dart';
import 'package:krishi_sech/features/market/presentation/produce_listing_text.dart';
import 'package:krishi_sech/features/market/presentation/pages/sell_listing_details_page.dart';
import 'package:krishi_sech/features/market/presentation/pages/sell_product_page.dart';
import 'package:krishi_sech/features/my_crop/presentation/crop_asset.dart';
import 'package:krishi_sech/l10n/l10n.dart';
import 'package:krishi_sech/shared/presentation/widgets/app_pressable.dart';

class SellMarketView extends StatelessWidget {
  const SellMarketView({
    super.key,
    required this.controller,
    this.imageRepository,
  });

  final ProduceListingController controller;
  final ImageRepository? imageRepository;

  Future<void> _openForm(BuildContext context) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SellProductPage(
          controller: controller,
          imageRepository: imageRepository,
          initialLocation: LocationScope.of(context).location?.displayName,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final listings = controller.listings;
        return ListView(
          key: const Key('sell_market_view'),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF1F783A), Color(0xFF3B9550)],
                ),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.l10n.sellYourProduce,
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                              ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          context.l10n.sellReachBuyers,
                          style: const TextStyle(color: Color(0xFFE7F6E9)),
                        ),
                        const SizedBox(height: 14),
                        FilledButton.icon(
                          key: const Key('sell_add_product_top'),
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: AppColors.primaryDark,
                          ),
                          onPressed: () => _openForm(context),
                          icon: const Icon(Icons.add_rounded),
                          label: Text(context.l10n.sellAProduct),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Icon(
                    Icons.agriculture_rounded,
                    color: Colors.white,
                    size: 64,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            _ListingSummary(listings: listings),
            const SizedBox(height: 16),
            Text(
              context.l10n.sellMyListings,
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            if (controller.isLoading && listings.isEmpty)
              const Center(child: CircularProgressIndicator())
            else if (controller.error != null && listings.isEmpty)
              _SellState(
                icon: Icons.error_outline_rounded,
                title: context.l10n.sellListingsUnavailable,
                action: context.l10n.retry,
                onTap: controller.load,
              )
            else if (listings.isEmpty)
              _SellState(
                key: const Key('sell_empty_state'),
                icon: Icons.inventory_2_outlined,
                title: context.l10n.sellNoListings,
                message: context.l10n.sellEmptyHelp,
                action: context.l10n.sellAProduct,
                onTap: () => _openForm(context),
              )
            else
              for (final listing in listings) ...[
                _ListingCard(
                  listing: listing,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => SellListingDetailsPage(
                        controller: controller,
                        listingId: listing.id,
                        imageRepository: imageRepository,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
              ],
          ],
        );
      },
    );
  }
}

class _ListingSummary extends StatelessWidget {
  const _ListingSummary({required this.listings});

  final List<ProduceListing> listings;

  @override
  Widget build(BuildContext context) {
    final pending = listings
        .where((item) => item.status == ProduceListingStatus.underReview)
        .length;
    final live = listings
        .where((item) => item.status == ProduceListingStatus.live)
        .length;
    final sold = listings
        .where((item) => item.status == ProduceListingStatus.sold)
        .length;
    return Row(
      children: [
        _Metric(value: listings.length, label: context.l10n.sellMyListings),
        _Metric(value: pending, label: context.l10n.sellPending),
        _Metric(value: live, label: context.l10n.sellLive),
        _Metric(value: sold, label: context.l10n.sellSold),
      ],
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.value, required this.label});

  final int value;
  final String label;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      margin: const EdgeInsets.symmetric(horizontal: 3),
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 3),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFFE1EAE3)),
      ),
      child: Column(
        children: [
          Text(
            '$value',
            style: const TextStyle(
              color: AppColors.primaryDark,
              fontSize: 20,
              fontWeight: FontWeight.w900,
            ),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelSmall,
          ),
        ],
      ),
    ),
  );
}

class _ListingCard extends StatelessWidget {
  const _ListingCard({required this.listing, required this.onTap});

  final ProduceListing listing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => AppPressable(
    onTap: onTap,
    child: Container(
      key: Key('sell_listing_${listing.id}'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE0EAE2)),
      ),
      child: Row(
        children: [
          Container(
            width: 70,
            height: 70,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: AppColors.paleGreen,
              borderRadius: BorderRadius.circular(17),
            ),
            child: listing.imagePath == null
                ? Image.asset(cropAssetPath(listing.crop), fit: BoxFit.contain)
                : Image.file(
                    File(listing.imagePath!),
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Image.asset(
                      cropAssetPath(listing.crop),
                      fit: BoxFit.contain,
                    ),
                  ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        produceCropLabel(context, listing.crop),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    _StatusBadge(status: listing.status),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  '${_number(listing.quantity)} ${produceUnitLabel(context, listing.quantityUnit)}  •  ₹${_number(listing.askingPrice)} / ${produceUnitLabel(context, listing.priceUnit)}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text(
                  listing.location,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded),
        ],
      ),
    ),
  );
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});

  final ProduceListingStatus status;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: const Color(0xFFFFF4D8),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      produceStatusLabel(context, status),
      style: const TextStyle(
        color: Color(0xFF8A5A00),
        fontSize: 11,
        fontWeight: FontWeight.w800,
      ),
    ),
  );
}

class _SellState extends StatelessWidget {
  const _SellState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    required this.action,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String? message;
  final String action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
    decoration: BoxDecoration(
      color: AppColors.paleGreen,
      borderRadius: BorderRadius.circular(22),
    ),
    child: Column(
      children: [
        Icon(icon, size: 44, color: AppColors.primary),
        const SizedBox(height: 10),
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        if (message != null) ...[
          const SizedBox(height: 5),
          Text(message!, textAlign: TextAlign.center),
        ],
        const SizedBox(height: 14),
        FilledButton.icon(
          onPressed: onTap,
          icon: const Icon(Icons.add_rounded),
          label: Text(action),
        ),
      ],
    ),
  );
}

String _number(double value) => value == value.roundToDouble()
    ? value.toInt().toString()
    : value.toString();
