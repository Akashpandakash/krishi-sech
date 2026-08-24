import 'package:flutter/material.dart';
import 'package:krishi_sech/app/theme/app_colors.dart';
import 'package:krishi_sech/core/localization/app_date_format.dart';
import 'package:krishi_sech/features/market/domain/entities/mandi_price.dart';
import 'package:krishi_sech/features/market/domain/repositories/mandi_price_repository.dart';
import 'package:krishi_sech/features/my_crop/domain/entities/crop.dart';
import 'package:krishi_sech/features/my_crop/presentation/crop_asset.dart';
import 'package:krishi_sech/l10n/l10n.dart';

class MandiPricesView extends StatefulWidget {
  const MandiPricesView({super.key, required this.repository});

  final MandiPriceRepository repository;

  @override
  State<MandiPricesView> createState() => _MandiPricesViewState();
}

class _MandiPricesViewState extends State<MandiPricesView> {
  List<MandiPrice> _prices = const [];
  MandiCrop? _crop;
  String? _district;
  String? _market;
  Object? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final prices = await widget.repository.getPrices();
      if (!mounted) return;
      setState(() => _prices = prices);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<MandiPrice> get _filtered => _prices
      .where(
        (price) =>
            (_crop == null || price.crop == _crop) &&
            (_district == null || price.district == _district) &&
            (_market == null || price.marketName == _market),
      )
      .toList(growable: false);

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const _MandiLoadingState();
    }
    if (_error != null) {
      return _MandiState(
        icon: Icons.cloud_off_outlined,
        message: context.l10n.mandiLoadError,
        actionLabel: context.l10n.retry,
        onAction: _load,
      );
    }

    final districts = _prices.map((price) => price.district).toSet().toList()
      ..sort();
    final markets = _prices.map((price) => price.marketName).toSet().toList()
      ..sort();
    final prices = _filtered;

    return ListView(
      key: const Key('mandi_prices_list'),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        _MarketOverview(priceCount: _prices.length),
        if (_prices.any(
          (price) => price.provenance == MandiPriceProvenance.bundledReference,
        )) ...[
          const SizedBox(height: 8),
          _DataNotice(
            key: const Key('mandi_reference_notice'),
            text: context.l10n.mandiReferenceNotice,
          ),
        ],
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final filterWidth = constraints.maxWidth >= 680
                ? (constraints.maxWidth - 16) / 3
                : (constraints.maxWidth - 8) / 2;
            return Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                SizedBox(
                  width: filterWidth,
                  child: _FilterMenu<MandiCrop>(
                    key: const Key('mandi_crop_filter'),
                    label: context.l10n.mandiCropFilter,
                    valueLabel: _crop == null
                        ? context.l10n.all
                        : _cropName(context, _crop!),
                    values: MandiCrop.values,
                    itemLabel: (crop) => _cropName(context, crop),
                    onSelected: (crop) => setState(() => _crop = crop),
                    onClear: () => setState(() => _crop = null),
                  ),
                ),
                SizedBox(
                  width: filterWidth,
                  child: _FilterMenu<String>(
                    key: const Key('mandi_district_filter'),
                    label: context.l10n.mandiDistrictFilter,
                    valueLabel: _district ?? context.l10n.all,
                    values: districts,
                    itemLabel: (value) => value,
                    onSelected: (value) => setState(() => _district = value),
                    onClear: () => setState(() => _district = null),
                  ),
                ),
                SizedBox(
                  width: constraints.maxWidth >= 680
                      ? filterWidth
                      : constraints.maxWidth,
                  child: _FilterMenu<String>(
                    key: const Key('mandi_market_filter'),
                    label: context.l10n.mandiMarketFilter,
                    valueLabel: _market ?? context.l10n.all,
                    values: markets,
                    itemLabel: (value) => value,
                    onSelected: (value) => setState(() => _market = value),
                    onClear: () => setState(() => _market = null),
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 16),
        if (prices.isEmpty)
          _MandiState(
            key: const Key('mandi_empty_state'),
            icon: Icons.search_off,
            message: context.l10n.noMandiPrices,
          )
        else
          for (final price in prices) ...[
            _MandiPriceCard(price: price),
            const SizedBox(height: 12),
          ],
      ],
    );
  }

  String _cropName(BuildContext context, MandiCrop crop) => switch (crop) {
    MandiCrop.paddy => context.l10n.paddy,
    MandiCrop.wheat => context.l10n.wheat,
    MandiCrop.maize => context.l10n.maize,
    MandiCrop.mustard => context.l10n.mustard,
    MandiCrop.tomato => context.l10n.tomato,
    MandiCrop.potato => context.l10n.potato,
    MandiCrop.onion => context.l10n.onion,
  };
}

class _FilterMenu<T> extends StatelessWidget {
  const _FilterMenu({
    super.key,
    required this.label,
    required this.valueLabel,
    required this.values,
    required this.itemLabel,
    required this.onSelected,
    required this.onClear,
  });

  final String label;
  final String valueLabel;
  final List<T> values;
  final String Function(T value) itemLabel;
  final ValueChanged<T> onSelected;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final selected = valueLabel != context.l10n.all;
    return PopupMenuButton<Object>(
      onSelected: (value) {
        if (value == _clearFilter) {
          onClear();
        } else {
          onSelected(value as T);
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem(value: _clearFilter, child: Text(context.l10n.all)),
        for (final value in values)
          PopupMenuItem(value: value, child: Text(itemLabel(value))),
      ],
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? AppColors.lightGreen : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected
                ? AppColors.primary.withValues(alpha: 0.36)
                : const Color(0xFFDCE7DE),
          ),
        ),
        child: Row(
          children: [
            Icon(
              _filterIcon(label, context),
              size: 18,
              color: selected ? AppColors.primary : const Color(0xFF66736A),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: const Color(0xFF66736A),
                    ),
                  ),
                  Text(
                    valueLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.keyboard_arrow_down_rounded, size: 19),
          ],
        ),
      ),
    );
  }

  IconData _filterIcon(String label, BuildContext context) {
    if (label == context.l10n.mandiCropFilter) return Icons.grass_rounded;
    if (label == context.l10n.mandiDistrictFilter) {
      return Icons.location_on_outlined;
    }
    return Icons.storefront_outlined;
  }
}

const _clearFilter = '__all__';

class _MandiPriceCard extends StatelessWidget {
  const _MandiPriceCard({required this.price});

  final MandiPrice price;

  @override
  Widget build(BuildContext context) {
    final trend = switch (price.trend) {
      PriceTrend.up => (Icons.trending_up, Colors.green, context.l10n.trendUp),
      PriceTrend.down => (
        Icons.trending_down,
        Colors.red,
        context.l10n.trendDown,
      ),
      PriceTrend.stable => (
        Icons.trending_flat,
        Colors.orange,
        context.l10n.trendStable,
      ),
      // No previous point to compare against, so no direction is claimed.
      PriceTrend.unknown => (
        Icons.remove_rounded,
        Colors.grey,
        context.l10n.mandiFreshnessUnavailable,
      ),
    };
    final showVerifiedTrend = price.provenance == MandiPriceProvenance.live;
    return Container(
      key: Key('mandi_price_${price.id}'),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2ECE4)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D163B24),
            blurRadius: 14,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(13, 12, 13, 11),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: AppColors.paleGreen,
                    borderRadius: BorderRadius.circular(17),
                  ),
                  child: Builder(
                    builder: (context) {
                      final crop = price.crop;
                      const fallback = Icon(
                        Icons.grass_rounded,
                        size: 34,
                        color: AppColors.primary,
                      );
                      if (crop == null) {
                        return const Center(
                          key: Key('mandi_crop_asset_unmapped'),
                          child: fallback,
                        );
                      }
                      return Image.asset(
                        cropAssetPath(_cropKind(crop)),
                        key: Key('mandi_crop_asset_${crop.name}'),
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) => fallback,
                      );
                    },
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _commodityLabel(context, price),
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        price.marketName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            size: 14,
                            color: Color(0xFF718078),
                          ),
                          const SizedBox(width: 3),
                          Expanded(
                            child: Text(
                              price.district,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: const Color(0xFF657269)),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                if (showVerifiedTrend)
                  Semantics(
                    label: trend.$3,
                    child: Container(
                      key: Key('mandi_trend_${price.trend.name}'),
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: trend.$2.withValues(alpha: 0.10),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(trend.$1, color: trend.$2, size: 21),
                    ),
                  )
                else
                  Semantics(
                    label: context.l10n.mandiTrendNotVerified,
                    child: const Icon(
                      Icons.info_outline_rounded,
                      key: Key('mandi_trend_unverified'),
                      color: Color(0xFF6F7D74),
                      size: 22,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: AppColors.paleGreen,
                borderRadius: BorderRadius.circular(15),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.l10n.modalPrice.toUpperCase(),
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                color: const Color(0xFF607267),
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.45,
                              ),
                        ),
                        const SizedBox(height: 1),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            '₹${price.modalPrice}',
                            style: Theme.of(context).textTheme.headlineSmall
                                ?.copyWith(
                                  color: AppColors.primaryDark,
                                  fontWeight: FontWeight.w900,
                                  height: 1.05,
                                ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Flexible(
                    child: Text(
                      context.l10n.mandiPriceUnit(price.unit),
                      textAlign: TextAlign.end,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: const Color(0xFF526158),
                        height: 1.15,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 9),
            Row(
              children: [
                Expanded(
                  child: _PriceValue(
                    label: context.l10n.minimumPrice,
                    value: '₹${price.minPrice}',
                  ),
                ),
                Container(width: 1, height: 28, color: const Color(0xFFE2E9E3)),
                Expanded(
                  child: _PriceValue(
                    label: context.l10n.maximumPrice,
                    value: '₹${price.maxPrice}',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              _freshnessLabel(context, price),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: const Color(0xFF6F7D74),
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _freshnessLabel(BuildContext context, MandiPrice price) {
    // A mandi quote is stamped with the arrival *day*, normalised upstream to
    // UTC midnight, so a time component would always read 12:00 AM. Routed
    // through AppDateFormat because several of the app's 23 locales have no
    // `intl` date symbols and constructing DateFormat with them throws.
    final formatted = AppDateFormat.pattern(
      'dd MMM yyyy',
      Localizations.localeOf(context).languageCode,
    ).format(price.arrivalDate);
    return switch (price.provenance) {
      MandiPriceProvenance.live => context.l10n.mandiUpdatedAt(formatted),
      MandiPriceProvenance.cached => context.l10n.mandiCachedAt(formatted),
      MandiPriceProvenance.bundledReference =>
        context.l10n.mandiReferenceRecordedAt(formatted),
      MandiPriceProvenance.unknown => context.l10n.mandiFreshnessUnavailable,
    };
  }

  /// Translated where the commodity is one of the staples the app knows,
  /// otherwise shown exactly as AGMARKNET published it rather than dropped.
  String _commodityLabel(BuildContext context, MandiPrice price) {
    final crop = price.crop;
    return crop == null ? price.commodity : _cropLabel(context, crop);
  }

  String _cropLabel(BuildContext context, MandiCrop crop) => switch (crop) {
    MandiCrop.paddy => context.l10n.paddy,
    MandiCrop.wheat => context.l10n.wheat,
    MandiCrop.maize => context.l10n.maize,
    MandiCrop.mustard => context.l10n.mustard,
    MandiCrop.tomato => context.l10n.tomato,
    MandiCrop.potato => context.l10n.potato,
    MandiCrop.onion => context.l10n.onion,
  };

  CropKind _cropKind(MandiCrop crop) => switch (crop) {
    MandiCrop.paddy => CropKind.paddy,
    MandiCrop.wheat => CropKind.wheat,
    MandiCrop.maize => CropKind.maize,
    MandiCrop.mustard => CropKind.mustard,
    MandiCrop.tomato => CropKind.tomato,
    MandiCrop.potato => CropKind.potato,
    MandiCrop.onion => CropKind.onion,
  };
}

class _DataNotice extends StatelessWidget {
  const _DataNotice({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
    decoration: BoxDecoration(
      color: const Color(0xFFF5F7F5),
      borderRadius: BorderRadius.circular(13),
      border: Border.all(color: const Color(0xFFE0E6E1)),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(
          Icons.info_outline_rounded,
          size: 17,
          color: Color(0xFF607067),
        ),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: const Color(0xFF56645B),
              height: 1.3,
            ),
          ),
        ),
      ],
    ),
  );
}

class _PriceValue extends StatelessWidget {
  const _PriceValue({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 2),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w800)),
      ],
    );
  }
}

class _MandiState extends StatelessWidget {
  const _MandiState({
    super.key,
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: AppColors.primary),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            if (onAction != null && actionLabel != null) ...[
              const SizedBox(height: 16),
              FilledButton.tonal(
                onPressed: onAction,
                child: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MarketOverview extends StatelessWidget {
  const _MarketOverview({required this.priceCount});

  final int priceCount;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFE8F6EA), Color(0xFFF6FBF6)],
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.storefront_rounded,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Text(
              context.l10n.mandiPrices,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: AppColors.primaryDark,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          if (priceCount > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '$priceCount',
                style: const TextStyle(
                  color: AppColors.primaryDark,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _MandiLoadingState extends StatelessWidget {
  const _MandiLoadingState();

  @override
  Widget build(BuildContext context) {
    return ListView(
      key: const Key('mandi_loading_state'),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        const _LoadingBlock(height: 64),
        const SizedBox(height: 12),
        Row(
          children: const [
            Expanded(child: _LoadingBlock(height: 48)),
            SizedBox(width: 8),
            Expanded(child: _LoadingBlock(height: 48)),
          ],
        ),
        const SizedBox(height: 8),
        const _LoadingBlock(height: 48),
        const SizedBox(height: 16),
        for (var index = 0; index < 3; index++) ...[
          const _LoadingBlock(height: 194),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}

class _LoadingBlock extends StatelessWidget {
  const _LoadingBlock({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) => Container(
    height: height,
    decoration: BoxDecoration(
      color: const Color(0xFFEAF0EB),
      borderRadius: BorderRadius.circular(18),
    ),
  );
}
