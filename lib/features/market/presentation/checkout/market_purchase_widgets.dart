import 'package:flutter/material.dart';
import 'package:krishi_sech/app/theme/app_colors.dart';
import 'package:krishi_sech/features/market/domain/entities/market_product.dart';
import 'package:krishi_sech/features/market/presentation/market_product_text.dart';
import 'package:krishi_sech/l10n/l10n.dart';
import 'package:krishi_sech/shared/presentation/widgets/app_pressable.dart';

class MarketProductVisual extends StatelessWidget {
  const MarketProductVisual({
    required this.product,
    this.size = 72,
    this.keyPrefix = 'checkout',
    super.key,
  });

  final MarketProduct product;
  final double size;
  final String keyPrefix;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    padding: EdgeInsets.all(size * 0.09),
    decoration: BoxDecoration(
      color: const Color(0xFFF0F7F1),
      borderRadius: BorderRadius.circular(size * 0.18),
    ),
    child: product.visualAssetPath == null
        ? Icon(
            product.icon,
            key: Key('${keyPrefix}_product_fallback_${product.id}'),
            color: AppColors.primary,
            size: size * 0.4,
          )
        : Image.asset(
            product.visualAssetPath!,
            key: Key('${keyPrefix}_product_asset_${product.id}'),
            fit: BoxFit.contain,
          ),
  );
}

class MarketQuantitySelector extends StatelessWidget {
  const MarketQuantitySelector({
    required this.quantity,
    required this.maximum,
    required this.onChanged,
    this.compact = false,
    super.key,
  });

  final int quantity;
  final int maximum;
  final ValueChanged<int> onChanged;
  final bool compact;

  @override
  Widget build(BuildContext context) => Semantics(
    label: context.l10n.marketPurchaseQuantity,
    value: '$quantity',
    child: Container(
      decoration: BoxDecoration(
        color: AppColors.lightGreen,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _QuantityButton(
            key: const Key('market_quantity_decrease'),
            icon: Icons.remove,
            enabled: quantity > 1,
            onTap: () => onChanged(quantity - 1),
          ),
          SizedBox(
            width: compact ? 32 : 40,
            child: Text(
              '$quantity',
              key: const Key('market_quantity_value'),
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
          ),
          _QuantityButton(
            key: const Key('market_quantity_increase'),
            icon: Icons.add,
            enabled: quantity < maximum,
            onTap: () => onChanged(quantity + 1),
          ),
        ],
      ),
    ),
  );
}

class _QuantityButton extends StatelessWidget {
  const _QuantityButton({
    required this.icon,
    required this.enabled,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => AppPressable(
    enabled: enabled,
    onTap: enabled ? onTap : null,
    child: SizedBox(
      width: 48,
      height: 48,
      child: Icon(
        icon,
        color: enabled ? AppColors.primary : Theme.of(context).disabledColor,
      ),
    ),
  );
}

class MarketProductSummaryCard extends StatelessWidget {
  const MarketProductSummaryCard({
    required this.product,
    required this.quantity,
    this.keyPrefix = 'checkout',
    super.key,
  });

  final MarketProduct product;
  final int quantity;
  final String keyPrefix;

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.all(15),
      child: Row(
        children: [
          MarketProductVisual(product: product, keyPrefix: keyPrefix),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.resolvedName(context),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  product.priceLabel(context),
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(context.l10n.marketQuantityValue(quantity)),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

String marketMoney(int value) => '₹$value';
