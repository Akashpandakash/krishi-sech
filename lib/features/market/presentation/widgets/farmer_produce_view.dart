import 'dart:io';

import 'package:flutter/material.dart';
import 'package:krishi_sech/app/theme/app_colors.dart';
import 'package:krishi_sech/features/market/domain/entities/produce_listing.dart';
import 'package:krishi_sech/features/market/presentation/controllers/produce_listing_controller.dart';
import 'package:krishi_sech/features/market/presentation/pages/farmer_produce_details_page.dart';
import 'package:krishi_sech/features/market/presentation/produce_listing_text.dart';
import 'package:krishi_sech/features/my_crop/domain/entities/crop.dart';
import 'package:krishi_sech/features/my_crop/presentation/crop_asset.dart';
import 'package:krishi_sech/l10n/l10n.dart';
import 'package:krishi_sech/shared/presentation/widgets/app_pressable.dart';

class FarmerProduceView extends StatefulWidget {
  const FarmerProduceView({super.key, required this.controller});

  final ProduceListingController controller;

  @override
  State<FarmerProduceView> createState() => _FarmerProduceViewState();
}

class _FarmerProduceViewState extends State<FarmerProduceView> {
  final _searchController = TextEditingController();
  CropKind? _crop;
  String? _location;
  ProduceAvailability? _availability;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<ProduceListing> _visibleListings(BuildContext context) {
    final query = _searchController.text.trim().toLowerCase();
    return widget.controller.listings
        .where((listing) {
          if (listing.status != ProduceListingStatus.live) return false;
          final matchesQuery =
              query.isEmpty ||
              produceCropLabel(
                context,
                listing.crop,
              ).toLowerCase().contains(query) ||
              listing.location.toLowerCase().contains(query);
          return matchesQuery &&
              (_crop == null || listing.crop == _crop) &&
              (_location == null || listing.location == _location) &&
              (_availability == null || listing.availability == _availability);
        })
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final liveSource = widget.controller.listings
            .where((listing) => listing.status == ProduceListingStatus.live)
            .toList(growable: false);
        final listings = _visibleListings(context);
        final locations =
            liveSource.map((item) => item.location).toSet().toList()..sort();
        return CustomScrollView(
          key: const Key('farmer_produce_view'),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 7),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFE8F7EB), Color(0xFFF8FCF8)],
                        ),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.agriculture_outlined,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  context.l10n.farmerProduceHeroTitle,
                                  style: Theme.of(context).textTheme.titleMedium
                                      ?.copyWith(
                                        color: AppColors.primaryDark,
                                        fontWeight: FontWeight.w800,
                                      ),
                                ),
                                const SizedBox(height: 3),
                                Text(context.l10n.farmerProduceHeroSubtitle),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      key: const Key('farmer_produce_search'),
                      controller: _searchController,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        isDense: true,
                        prefixIcon: const Icon(Icons.search),
                        hintText: context.l10n.searchFarmerProduce,
                      ),
                    ),
                    const SizedBox(height: 7),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final cropFilter = _FilterDropdown<CropKind?>(
                          key: const Key('farmer_produce_crop_filter'),
                          value: _crop,
                          icon: Icons.spa_outlined,
                          label: context.l10n.farmerProduceCropFilter,
                          allLabel: context.l10n.all,
                          items: [
                            DropdownMenuItem(
                              value: null,
                              child: Text(context.l10n.all),
                            ),
                            for (final crop in CropKind.values)
                              DropdownMenuItem(
                                value: crop,
                                child: Text(produceCropLabel(context, crop)),
                              ),
                          ],
                          onChanged: (value) => setState(() => _crop = value),
                        );
                        final locationFilter = _FilterDropdown<String?>(
                          key: const Key('farmer_produce_location_filter'),
                          value: _location,
                          icon: Icons.location_on_outlined,
                          label: context.l10n.farmerProduceLocationFilter,
                          allLabel: context.l10n.all,
                          items: [
                            DropdownMenuItem(
                              value: null,
                              child: Text(context.l10n.all),
                            ),
                            for (final location in locations)
                              DropdownMenuItem(
                                value: location,
                                child: Text(location),
                              ),
                          ],
                          onChanged: (value) =>
                              setState(() => _location = value),
                        );
                        final availabilityFilter =
                            _FilterDropdown<ProduceAvailability?>(
                              key: const Key(
                                'farmer_produce_availability_filter',
                              ),
                              value: _availability,
                              icon: Icons.event_available_outlined,
                              label:
                                  context.l10n.farmerProduceAvailabilityFilter,
                              allLabel: context.l10n.all,
                              items: [
                                DropdownMenuItem(
                                  value: null,
                                  child: Text(context.l10n.all),
                                ),
                                DropdownMenuItem(
                                  value: ProduceAvailability.availableNow,
                                  child: Text(context.l10n.sellAvailableNow),
                                ),
                                DropdownMenuItem(
                                  value: ProduceAvailability.availableFrom,
                                  child: Text(context.l10n.sellAvailableFrom),
                                ),
                              ],
                              onChanged: (value) =>
                                  setState(() => _availability = value),
                            );
                        if (constraints.maxWidth < 300) {
                          return Column(
                            children: [
                              cropFilter,
                              const SizedBox(height: 7),
                              locationFilter,
                              const SizedBox(height: 7),
                              availabilityFilter,
                            ],
                          );
                        }
                        return Column(
                          children: [
                            Row(
                              children: [
                                Expanded(child: cropFilter),
                                const SizedBox(width: 8),
                                Expanded(child: locationFilter),
                              ],
                            ),
                            const SizedBox(height: 7),
                            availabilityFilter,
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
            if (widget.controller.isLoading)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(child: CircularProgressIndicator()),
              )
            else if (widget.controller.error != null)
              SliverFillRemaining(
                hasScrollBody: false,
                child: _ProduceMessage(
                  icon: Icons.cloud_off_outlined,
                  message: context.l10n.farmerProduceLoadError,
                  actionLabel: context.l10n.retry,
                  onAction: widget.controller.load,
                ),
              )
            else if (listings.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: _ProduceMessage(
                  key: const Key('farmer_produce_empty'),
                  icon: Icons.eco_outlined,
                  message: liveSource.isEmpty
                      ? context.l10n.noFarmerProduce
                      : context.l10n.noFarmerProduceMatches,
                  supportingText: liveSource.isEmpty
                      ? context.l10n.approvedListingsAppearHere
                      : null,
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                sliver: SliverList.separated(
                  itemCount: listings.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) => _ProduceCard(
                    listing: listings[index],
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            FarmerProduceDetailsPage(listing: listings[index]),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _ProduceCard extends StatelessWidget {
  const _ProduceCard({required this.listing, required this.onTap});

  final ProduceListing listing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => AppPressable(
    key: Key('farmer_produce_${listing.id}'),
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [BoxShadow(color: Color(0x0A173E25), blurRadius: 12)],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(15),
            child: Container(
              width: 92,
              height: 104,
              color: AppColors.paleGreen,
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
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  produceCropLabel(context, listing.crop),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 3),
                Text(
                  '₹${_number(listing.askingPrice)} / ${produceUnitLabel(context, listing.priceUnit)}',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  context.l10n.produceQuantityAvailable(
                    _number(listing.quantity),
                    produceUnitLabel(context, listing.quantityUnit),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      size: 16,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 3),
                    Expanded(
                      child: Text(
                        listing.location,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: AppColors.primary),
        ],
      ),
    ),
  );
}

class _FilterDropdown<T> extends StatelessWidget {
  const _FilterDropdown({
    super.key,
    required this.value,
    required this.icon,
    required this.label,
    required this.allLabel,
    required this.items,
    required this.onChanged,
  });

  final T value;
  final IconData icon;
  final String label;
  final String allLabel;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 58),
    padding: const EdgeInsets.fromLTRB(10, 6, 8, 5),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: const Color(0xFFDCE8DF)),
      borderRadius: BorderRadius.circular(13),
    ),
    child: Row(
      children: [
        Icon(icon, size: 18, color: AppColors.primary),
        const SizedBox(width: 7),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: const Color(0xFF637068),
                  fontWeight: FontWeight.w600,
                ),
              ),
              DropdownButtonHideUnderline(
                child: DropdownButton<T>(
                  value: value,
                  hint: Text(
                    allLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  isDense: true,
                  isExpanded: true,
                  items: items,
                  onChanged: onChanged,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _ProduceMessage extends StatelessWidget {
  const _ProduceMessage({
    super.key,
    required this.icon,
    required this.message,
    this.supportingText,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String message;
  final String? supportingText;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(24, 18, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 52, color: AppColors.primary),
          const SizedBox(height: 10),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          if (supportingText != null) ...[
            const SizedBox(height: 5),
            Text(supportingText!, textAlign: TextAlign.center),
          ],
          if (onAction != null && actionLabel != null) ...[
            const SizedBox(height: 12),
            FilledButton.tonal(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ],
      ),
    ),
  );
}

String _number(double value) => value == value.roundToDouble()
    ? value.toInt().toString()
    : value.toStringAsFixed(1);
