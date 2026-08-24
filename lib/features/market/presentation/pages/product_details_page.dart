import 'package:flutter/material.dart';
import 'package:krishi_sech/app/router/app_routes.dart';
import 'package:krishi_sech/app/theme/app_colors.dart';
import 'package:krishi_sech/features/market/domain/entities/market_product.dart';
import 'package:krishi_sech/features/market/presentation/checkout/market_checkout_models.dart';
import 'package:krishi_sech/features/market/presentation/checkout/market_purchase_widgets.dart';
import 'package:krishi_sech/features/market/presentation/market_product_text.dart';
import 'package:krishi_sech/l10n/l10n.dart';
import 'package:krishi_sech/shared/presentation/widgets/responsive_content.dart';

class ProductDetailsPage extends StatefulWidget {
  const ProductDetailsPage({super.key, required this.product});

  final MarketProduct product;

  @override
  State<ProductDetailsPage> createState() => _ProductDetailsPageState();
}

class _ProductDetailsPageState extends State<ProductDetailsPage> {
  int _quantity = 1;

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    return Scaffold(
      backgroundColor: AppColors.paleGreen,
      appBar: AppBar(
        title: Text(context.l10n.productDetails),
        backgroundColor: AppColors.paleGreen,
        surfaceTintColor: Colors.transparent,
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: ResponsiveContent(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _ProductHero(product: product),
                const SizedBox(height: 14),
                if (!product.hasVerifiedLiveInventory) ...[
                  _CatalogProvenanceNotice(product: product),
                  const SizedBox(height: 14),
                ],
                _AvailabilityCard(product: product),
                const SizedBox(height: 14),
                _InformationCard(
                  key: const Key('market_product_description_card'),
                  icon: Icons.info_outline_rounded,
                  title: context.l10n.marketAboutProduct,
                  value: product.resolvedDescription(context),
                ),
                const SizedBox(height: 14),
                _InformationCard(
                  key: const Key('market_product_vendor_card'),
                  icon: Icons.storefront_outlined,
                  title: context.l10n.marketSeller,
                  value: product.vendor,
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: _PurchaseBar(
        product: product,
        quantity: _quantity,
        onQuantityChanged: (value) => setState(() => _quantity = value),
        onBuy: product.isAvailable
            ? () => Navigator.of(context).pushNamed(
                AppRoutes.marketCheckout,
                arguments: MarketCheckoutArguments(
                  product: product,
                  quantity: _quantity,
                ),
              )
            : null,
      ),
    );
  }
}

class _ProductHero extends StatelessWidget {
  const _ProductHero({required this.product});
  final MarketProduct product;

  @override
  Widget build(BuildContext context) => Container(
    key: const Key('market_product_image_placeholder'),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [Color(0xFFE1F3E5), Color(0xFFF5FBF6)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderRadius: BorderRadius.circular(24),
      boxShadow: const [
        BoxShadow(
          color: Color(0x100E4823),
          blurRadius: 18,
          offset: Offset(0, 7),
        ),
      ],
    ),
    child: LayoutBuilder(
      builder: (context, constraints) {
        final visualSize = constraints.maxWidth < 330 ? 96.0 : 118.0;
        return Row(
          children: [
            Container(
              width: visualSize,
              height: visualSize,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.78),
                borderRadius: BorderRadius.circular(20),
              ),
              child: product.visualAssetPath == null
                  ? Icon(
                      product.icon,
                      key: Key('market_product_detail_fallback_${product.id}'),
                      size: visualSize * 0.42,
                      color: AppColors.primary,
                    )
                  : Image.asset(
                      product.visualAssetPath!,
                      key: Key('market_product_detail_asset_${product.id}'),
                      fit: BoxFit.contain,
                    ),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.categoryName(context),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.7,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    product.resolvedName(context),
                    key: const Key('market_product_detail_name'),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: AppColors.primaryDark,
                      fontWeight: FontWeight.w900,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 9),
                  Text(
                    product.priceLabel(context),
                    key: const Key('market_product_detail_price'),
                    maxLines: 2,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w900,
                      height: 1.05,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    ),
  );
}

class _AvailabilityCard extends StatelessWidget {
  const _AvailabilityCard({required this.product});
  final MarketProduct product;

  @override
  Widget build(BuildContext context) {
    final available = product.isAvailable;
    final verified = product.hasVerifiedLiveInventory;
    final color = !verified
        ? const Color(0xFF5F6F65)
        : available
        ? AppColors.primary
        : const Color(0xFFB5473D);
    return Container(
      key: const Key('market_product_availability_card'),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: !verified
            ? const Color(0xFFF3F5F3)
            : available
            ? const Color(0xFFEAF6EC)
            : const Color(0xFFFFEFEC),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.74),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              !verified
                  ? Icons.inventory_2_outlined
                  : available
                  ? Icons.inventory_2_outlined
                  : Icons.inventory_outlined,
              color: color,
              size: 21,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l10n.marketAvailability,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _availabilityLabel(context, product),
                  style: TextStyle(color: color, fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _availabilityLabel(BuildContext context, MarketProduct product) {
    if (product.hasVerifiedLiveInventory) {
      return product.isAvailable
          ? context.l10n.marketInStock(product.stockQuantity)
          : context.l10n.marketOutOfStock;
    }
    return product.isAvailable
        ? context.l10n.marketReferenceQuantity(product.stockQuantity)
        : context.l10n.marketReferenceUnavailable;
  }
}

class _CatalogProvenanceNotice extends StatelessWidget {
  const _CatalogProvenanceNotice({required this.product});

  final MarketProduct product;

  @override
  Widget build(BuildContext context) => Container(
    key: const Key('market_product_reference_notice'),
    padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
    decoration: BoxDecoration(
      color: const Color(0xFFF5F7F5),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: const Color(0xFFE0E6E1)),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(
          Icons.info_outline_rounded,
          size: 18,
          color: Color(0xFF607067),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            context.l10n.marketReferenceCatalogNotice,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: const Color(0xFF56645B),
              height: 1.35,
            ),
          ),
        ),
      ],
    ),
  );
}

class _InformationCard extends StatelessWidget {
  const _InformationCard({
    required this.icon,
    required this.title,
    required this.value,
    super.key,
  });

  final IconData icon;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.all(17),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.lightGreen,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, color: AppColors.primary, size: 22),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: AppColors.primaryDark,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  value,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    height: 1.42,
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

class _PurchaseBar extends StatelessWidget {
  const _PurchaseBar({
    required this.product,
    required this.quantity,
    required this.onQuantityChanged,
    required this.onBuy,
  });

  final MarketProduct product;
  final int quantity;
  final ValueChanged<int> onQuantityChanged;
  final VoidCallback? onBuy;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Material(
      color: Colors.white,
      elevation: 10,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.priceLabel(context),
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        context.l10n.marketPurchaseTotalValue(
                          marketMoney(product.price * quantity),
                        ),
                        key: const Key('market_product_total'),
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                ),
                if (product.isAvailable)
                  MarketQuantitySelector(
                    quantity: quantity,
                    maximum: product.stockQuantity,
                    compact: true,
                    onChanged: onQuantityChanged,
                  ),
              ],
            ),
            const SizedBox(height: 9),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                key: const Key('market_buy_now'),
                onPressed: onBuy,
                child: Text(
                  !product.hasVerifiedLiveInventory && product.isAvailable
                      ? context.l10n.marketReviewPurchase
                      : product.isAvailable
                      ? context.l10n.marketBuyNow
                      : context.l10n.marketOutOfStock,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
