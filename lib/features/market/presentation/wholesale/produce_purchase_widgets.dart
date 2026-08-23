import 'dart:io';

import 'package:flutter/material.dart';
import 'package:krishi_sech/app/theme/app_colors.dart';
import 'package:krishi_sech/features/market/domain/entities/produce_listing.dart';
import 'package:krishi_sech/features/market/presentation/produce_listing_text.dart';
import 'package:krishi_sech/features/my_crop/presentation/crop_asset.dart';
import 'package:krishi_sech/l10n/l10n.dart';

String produceNumber(double value) => value == value.roundToDouble()
    ? value.toInt().toString()
    : value.toStringAsFixed(1);

String producePrice(double value) => '₹${produceNumber(value)}';

class ProduceVisual extends StatelessWidget {
  const ProduceVisual({
    required this.listing,
    this.fit = BoxFit.contain,
    super.key,
  });

  final ProduceListing listing;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final fallback = Image.asset(
      cropAssetPath(listing.crop),
      fit: BoxFit.contain,
    );
    final path = listing.imagePath;
    if (path == null || path.trim().isEmpty) return fallback;
    return Image.file(
      File(path),
      fit: fit,
      errorBuilder: (_, _, _) => fallback,
    );
  }
}

class ProduceSummaryCard extends StatelessWidget {
  const ProduceSummaryCard({required this.listing, super.key});

  final ProduceListing listing;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [Color(0xFFE3F4E6), Color(0xFFF9FCF9)],
      ),
      borderRadius: BorderRadius.circular(22),
    ),
    child: Row(
      children: [
        Container(
          width: 88,
          height: 88,
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .72),
            borderRadius: BorderRadius.circular(18),
          ),
          child: ProduceVisual(listing: listing),
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  context.l10n.wholesaleProduce,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 7),
              Text(
                produceCropLabel(context, listing.crop),
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: AppColors.primaryDark,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                '${producePrice(listing.askingPrice)} / ${produceUnitLabel(context, listing.priceUnit)}',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                context.l10n.produceQuantityAvailable(
                  produceNumber(listing.quantity),
                  produceUnitLabel(context, listing.quantityUnit),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class ProduceQuantitySelector extends StatelessWidget {
  const ProduceQuantitySelector({
    required this.value,
    required this.maximum,
    required this.unit,
    required this.onChanged,
    super.key,
  });

  final double value;
  final double maximum;
  final String unit;
  final ValueChanged<double> onChanged;

  double get _step => maximum < 1 ? maximum : 1;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      _Button(
        key: const Key('produce_quantity_decrease'),
        icon: Icons.remove,
        tooltip: context.l10n.decreaseQuantity,
        enabled: value > _step,
        onTap: () => onChanged((value - _step).clamp(_step, maximum)),
      ),
      ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 82),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Text(
            '${produceNumber(value)} $unit',
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w900),
          ),
        ),
      ),
      _Button(
        key: const Key('produce_quantity_increase'),
        icon: Icons.add,
        tooltip: context.l10n.increaseQuantity,
        enabled: value < maximum,
        onTap: () => onChanged((value + _step).clamp(_step, maximum)),
      ),
    ],
  );
}

class _Button extends StatelessWidget {
  const _Button({
    required this.icon,
    required this.tooltip,
    required this.enabled,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final String tooltip;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => IconButton.filledTonal(
    tooltip: tooltip,
    onPressed: enabled ? onTap : null,
    icon: Icon(icon),
  );
}

class ProduceSectionCard extends StatelessWidget {
  const ProduceSectionCard({
    required this.title,
    required this.icon,
    required this.child,
    this.trailing,
    super.key,
  });

  final String title;
  final IconData icon;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      boxShadow: const [BoxShadow(color: Color(0x09153721), blurRadius: 14)],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 21, color: AppColors.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(fontWeight: FontWeight.w900),
              ),
            ),
            ?trailing,
          ],
        ),
        const SizedBox(height: 12),
        child,
      ],
    ),
  );
}

class ProduceInfoRow extends StatelessWidget {
  const ProduceInfoRow({required this.label, required this.value, super.key});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(label, style: const TextStyle(color: Color(0xFF68756B))),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
      ],
    ),
  );
}
