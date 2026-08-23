import 'dart:io';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:krishi_sech/app/theme/app_colors.dart';
import 'package:krishi_sech/features/disease_scan/domain/repositories/image_repository.dart';
import 'package:krishi_sech/features/market/domain/entities/produce_listing.dart';
import 'package:krishi_sech/features/market/presentation/controllers/produce_listing_controller.dart';
import 'package:krishi_sech/features/market/presentation/pages/sell_product_page.dart';
import 'package:krishi_sech/features/market/presentation/produce_listing_text.dart';
import 'package:krishi_sech/features/my_crop/presentation/crop_asset.dart';
import 'package:krishi_sech/l10n/l10n.dart';

class SellListingDetailsPage extends StatelessWidget {
  const SellListingDetailsPage({
    super.key,
    required this.controller,
    required this.listingId,
    this.imageRepository,
  });

  final ProduceListingController controller;
  final String listingId;
  final ImageRepository? imageRepository;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final listing = controller.listings
            .where((item) => item.id == listingId)
            .firstOrNull;
        if (listing == null) {
          return Scaffold(
            appBar: AppBar(title: Text(context.l10n.sellListingDetails)),
            body: Center(child: Text(context.l10n.sellListingNotFound)),
          );
        }
        return Scaffold(
          backgroundColor: AppColors.lightBackground,
          appBar: AppBar(title: Text(context.l10n.sellListingDetails)),
          body: SafeArea(
            child: ListView(
              key: const Key('sell_listing_details'),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              children: [
                Container(
                  height: 210,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: AppColors.paleGreen,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: listing.imagePath == null
                      ? Image.asset(
                          cropAssetPath(listing.crop),
                          fit: BoxFit.contain,
                        )
                      : Image.file(
                          File(listing.imagePath!),
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Image.asset(
                            cropAssetPath(listing.crop),
                            fit: BoxFit.contain,
                          ),
                        ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        produceCropLabel(context, listing.crop),
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w900),
                      ),
                    ),
                    Chip(
                      label: Text(produceStatusLabel(context, listing.status)),
                      backgroundColor: const Color(0xFFFFF3D5),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _InfoCard(
                  children: [
                    _InfoRow(
                      label: context.l10n.sellAvailableQuantity,
                      value:
                          '${_number(listing.quantity)} ${produceUnitLabel(context, listing.quantityUnit)}',
                    ),
                    _InfoRow(
                      label: context.l10n.sellAskingPrice,
                      value:
                          '₹${_number(listing.askingPrice)} / ${produceUnitLabel(context, listing.priceUnit)}',
                    ),
                    _InfoRow(
                      label: context.l10n.sellCollectionLocation,
                      value: listing.location,
                    ),
                    _InfoRow(
                      label: context.l10n.sellAvailability,
                      value:
                          listing.availability ==
                              ProduceAvailability.availableNow
                          ? context.l10n.sellAvailableNow
                          : context.l10n.sellAvailableFromDate(
                              DateFormat.yMMMd().format(listing.availableFrom!),
                            ),
                    ),
                    if (listing.quality != null)
                      _InfoRow(
                        label: context.l10n.sellQualityOptional,
                        value: listing.quality!,
                      ),
                    if (listing.notes != null)
                      _InfoRow(
                        label: context.l10n.sellNotesOptional,
                        value: listing.notes!,
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        key: const Key('sell_edit_listing'),
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => SellProductPage(
                              controller: controller,
                              listing: listing,
                              imageRepository: imageRepository,
                            ),
                          ),
                        ),
                        icon: const Icon(Icons.edit_outlined),
                        label: Text(context.l10n.editListing),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        key: const Key('sell_delete_listing'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red.shade700,
                        ),
                        onPressed: () => _delete(context, listing),
                        icon: const Icon(Icons.delete_outline),
                        label: Text(context.l10n.deleteListing),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _delete(BuildContext context, ProduceListing listing) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(context.l10n.deleteListing),
        content: Text(context.l10n.sellDeleteConfirmation),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(context.l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(context.l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final deleted = await controller.delete(listing.id);
    if (deleted && context.mounted) Navigator.of(context).pop();
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: const Color(0xFFE1EAE3)),
    ),
    child: Column(children: children),
  );
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 11),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: Text(label)),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    ),
  );
}

String _number(double value) => value == value.roundToDouble()
    ? value.toInt().toString()
    : value.toString();
