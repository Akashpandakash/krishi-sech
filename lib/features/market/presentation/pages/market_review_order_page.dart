import 'package:flutter/material.dart';
import 'package:krishi_sech/app/router/app_routes.dart';
import 'package:krishi_sech/app/theme/app_colors.dart';
import 'package:krishi_sech/features/market/presentation/checkout/market_checkout_models.dart';
import 'package:krishi_sech/features/market/presentation/checkout/market_purchase_widgets.dart';
import 'package:krishi_sech/features/market/presentation/market_product_text.dart';
import 'package:krishi_sech/l10n/l10n.dart';
import 'package:krishi_sech/shared/presentation/widgets/responsive_content.dart';

class MarketReviewOrderPage extends StatefulWidget {
  const MarketReviewOrderPage({required this.arguments, super.key});
  final MarketReviewOrderArguments arguments;

  @override
  State<MarketReviewOrderPage> createState() => _MarketReviewOrderPageState();
}

class _MarketReviewOrderPageState extends State<MarketReviewOrderPage> {
  late int _quantity;

  @override
  void initState() {
    super.initState();
    _quantity = widget.arguments.quantity;
  }

  @override
  Widget build(BuildContext context) {
    final arguments = widget.arguments.copyWith(quantity: _quantity);
    final product = arguments.product;
    return Scaffold(
      backgroundColor: AppColors.paleGreen,
      appBar: AppBar(
        title: Text(context.l10n.marketReviewOrder),
        backgroundColor: AppColors.paleGreen,
        surfaceTintColor: Colors.transparent,
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: ResponsiveContent(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                MarketProductSummaryCard(
                  product: product,
                  quantity: _quantity,
                  keyPrefix: 'review',
                ),
                const SizedBox(height: 14),
                _ReviewCard(
                  icon: Icons.storefront_outlined,
                  title: context.l10n.marketProductAndSeller,
                  children: [
                    _ValueRow(
                      label: context.l10n.marketSeller,
                      value: product.vendor,
                    ),
                    _ValueRow(
                      label: context.l10n.marketPricePerUnit,
                      value: product.priceLabel(context),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: Text(context.l10n.marketChangeQuantity),
                        ),
                        MarketQuantitySelector(
                          quantity: _quantity,
                          maximum: product.stockQuantity,
                          compact: true,
                          onChanged: (value) =>
                              setState(() => _quantity = value),
                        ),
                      ],
                    ),
                    const Divider(height: 24),
                    _ValueRow(
                      label: context.l10n.marketItemSubtotal,
                      value: marketMoney(arguments.subtotal),
                      strong: true,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _ReviewCard(
                  icon: Icons.location_on_outlined,
                  title: context.l10n.marketDeliveryDetails,
                  trailing: TextButton(
                    key: const Key('market_edit_delivery'),
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(context.l10n.marketEditDeliveryDetails),
                  ),
                  children: [
                    Text(
                      arguments.deliveryDetails.fullName,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 4),
                    Text(arguments.deliveryDetails.phoneNumber),
                    const SizedBox(height: 5),
                    Text(
                      [
                        arguments.deliveryDetails.address,
                        arguments.deliveryDetails.locality,
                        arguments.deliveryDetails.district,
                        arguments.deliveryDetails.state,
                        arguments.deliveryDetails.pinCode,
                      ].join(', '),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _MethodBadge(method: arguments.fulfillmentMethod),
                  ],
                ),
                const SizedBox(height: 14),
                _ReviewCard(
                  icon: Icons.receipt_long_outlined,
                  title: context.l10n.marketOrderSummary,
                  children: [
                    _ValueRow(
                      label: context.l10n.marketItemSubtotal,
                      value: marketMoney(arguments.subtotal),
                    ),
                    _ValueRow(
                      label: context.l10n.marketDelivery,
                      value: context.l10n.marketNotCalculated,
                    ),
                    const Divider(height: 20),
                    _ValueRow(
                      label: context.l10n.marketPurchaseTotal,
                      value: marketMoney(arguments.subtotal),
                      strong: true,
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                FilledButton.icon(
                  key: const Key('market_continue_payment'),
                  onPressed: () => Navigator.of(
                    context,
                  ).pushNamed(AppRoutes.marketPayment, arguments: arguments),
                  icon: const Icon(Icons.arrow_forward_rounded),
                  label: Text(context.l10n.marketContinueToPayment),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard({
    required this.icon,
    required this.title,
    required this.children,
    this.trailing,
  });
  final IconData icon;
  final String title;
  final List<Widget> children;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, color: AppColors.primary, size: 22),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    ),
  );
}

class _ValueRow extends StatelessWidget {
  const _ValueRow({
    required this.label,
    required this.value,
    this.strong = false,
  });
  final String label;
  final String value;
  final bool strong;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: Text(label)),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              color: strong ? AppColors.primaryDark : null,
              fontSize: strong ? 18 : null,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    ),
  );
}

class _MethodBadge extends StatelessWidget {
  const _MethodBadge({required this.method});
  final MarketFulfillmentMethod method;

  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.lightGreen,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        method == MarketFulfillmentMethod.delivery
            ? context.l10n.marketDelivery
            : context.l10n.marketPickup,
        style: const TextStyle(
          color: AppColors.primaryDark,
          fontWeight: FontWeight.w800,
        ),
      ),
    ),
  );
}
