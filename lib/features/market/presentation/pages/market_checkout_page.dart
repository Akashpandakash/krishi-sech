import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:krishi_sech/app/router/app_routes.dart';
import 'package:krishi_sech/app/theme/app_colors.dart';
import 'package:krishi_sech/features/market/presentation/checkout/market_checkout_models.dart';
import 'package:krishi_sech/features/market/presentation/checkout/market_purchase_widgets.dart';
import 'package:krishi_sech/features/market/presentation/market_product_text.dart';
import 'package:krishi_sech/l10n/l10n.dart';
import 'package:krishi_sech/shared/presentation/widgets/responsive_content.dart';

class MarketCheckoutPage extends StatefulWidget {
  const MarketCheckoutPage({required this.arguments, super.key});
  final MarketCheckoutArguments arguments;

  @override
  State<MarketCheckoutPage> createState() => _MarketCheckoutPageState();
}

class _MarketCheckoutPageState extends State<MarketCheckoutPage> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  final _locality = TextEditingController();
  final _district = TextEditingController();
  final _state = TextEditingController();
  final _pinCode = TextEditingController();
  late int _quantity;
  var _method = MarketFulfillmentMethod.delivery;

  @override
  void initState() {
    super.initState();
    _quantity = widget.arguments.quantity.clamp(
      1,
      widget.arguments.product.stockQuantity,
    );
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _address.dispose();
    _locality.dispose();
    _district.dispose();
    _state.dispose();
    _pinCode.dispose();
    super.dispose();
  }

  void _reviewOrder() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pushNamed(
      AppRoutes.marketReviewOrder,
      arguments: MarketReviewOrderArguments(
        product: widget.arguments.product,
        quantity: _quantity,
        fulfillmentMethod: _method,
        deliveryDetails: MarketDeliveryDetails(
          fullName: _name.text.trim(),
          phoneNumber: _phone.text.trim(),
          address: _address.text.trim(),
          locality: _locality.text.trim(),
          district: _district.text.trim(),
          state: _state.text.trim(),
          pinCode: _pinCode.text.trim(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.arguments.product;
    final subtotal = product.price * _quantity;
    return Scaffold(
      backgroundColor: AppColors.paleGreen,
      appBar: AppBar(
        title: Text(context.l10n.marketCheckout),
        backgroundColor: AppColors.paleGreen,
        surfaceTintColor: Colors.transparent,
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          key: const Key('market_checkout_scroll'),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom > 0 ? 24 : 0,
          ),
          child: ResponsiveContent(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 30),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  MarketProductSummaryCard(
                    product: product,
                    quantity: _quantity,
                  ),
                  const SizedBox(height: 14),
                  _SectionCard(
                    title: context.l10n.marketPurchaseQuantity,
                    icon: Icons.shopping_bag_outlined,
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            product.priceLabel(context),
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        MarketQuantitySelector(
                          quantity: _quantity,
                          maximum: product.stockQuantity,
                          onChanged: (value) =>
                              setState(() => _quantity = value),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  _SectionCard(
                    title: context.l10n.marketDeliveryDetails,
                    icon: Icons.location_on_outlined,
                    child: Column(
                      children: [
                        _Field(
                          key: const Key('checkout_full_name'),
                          controller: _name,
                          label: context.l10n.fullName,
                        ),
                        _Field(
                          key: const Key('checkout_phone'),
                          controller: _phone,
                          label: context.l10n.mobileNumber,
                          keyboardType: TextInputType.phone,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                        ),
                        _Field(
                          key: const Key('checkout_address'),
                          controller: _address,
                          label: context.l10n.marketDeliveryAddress,
                          maxLines: 2,
                        ),
                        _Field(
                          key: const Key('checkout_locality'),
                          controller: _locality,
                          label: context.l10n.marketVillageLocality,
                        ),
                        _Field(
                          key: const Key('checkout_district'),
                          controller: _district,
                          label: context.l10n.district,
                        ),
                        _Field(
                          key: const Key('checkout_state'),
                          controller: _state,
                          label: context.l10n.state,
                        ),
                        _Field(
                          key: const Key('checkout_pin_code'),
                          controller: _pinCode,
                          label: context.l10n.marketPinCode,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          textInputAction: TextInputAction.done,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  _SectionCard(
                    title: context.l10n.marketFulfillmentMethod,
                    icon: Icons.local_shipping_outlined,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SegmentedButton<MarketFulfillmentMethod>(
                          segments: [
                            ButtonSegment(
                              value: MarketFulfillmentMethod.delivery,
                              icon: const Icon(Icons.local_shipping_outlined),
                              label: Text(context.l10n.marketDelivery),
                            ),
                            ButtonSegment(
                              value: MarketFulfillmentMethod.pickup,
                              icon: const Icon(
                                Icons.store_mall_directory_outlined,
                              ),
                              label: Text(context.l10n.marketPickup),
                            ),
                          ],
                          selected: {_method},
                          onSelectionChanged: (value) =>
                              setState(() => _method = value.first),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          context.l10n.marketFulfillmentNotice,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  _OrderSummary(subtotal: subtotal),
                  const SizedBox(height: 18),
                  FilledButton.icon(
                    key: const Key('market_review_order'),
                    onPressed: _reviewOrder,
                    icon: const Icon(Icons.arrow_forward_rounded),
                    label: Text(context.l10n.marketReviewOrder),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.controller,
    required this.label,
    this.keyboardType,
    this.inputFormatters,
    this.textInputAction = TextInputAction.next,
    this.maxLines = 1,
    super.key,
  });

  final TextEditingController controller;
  final String label;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final TextInputAction textInputAction;
  final int maxLines;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      textInputAction: textInputAction,
      maxLines: maxLines,
      decoration: InputDecoration(labelText: label),
      validator: (value) =>
          value?.trim().isEmpty ?? true ? context.l10n.requiredField : null,
    ),
  );
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.icon,
    required this.child,
  });
  final String title;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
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
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    ),
  );
}

class _OrderSummary extends StatelessWidget {
  const _OrderSummary({required this.subtotal});
  final int subtotal;

  @override
  Widget build(BuildContext context) => _SectionCard(
    title: context.l10n.marketOrderSummary,
    icon: Icons.receipt_long_outlined,
    child: Column(
      children: [
        _SummaryRow(
          label: context.l10n.marketItemSubtotal,
          value: marketMoney(subtotal),
        ),
        const SizedBox(height: 10),
        _SummaryRow(
          label: context.l10n.marketDelivery,
          value: context.l10n.marketNotCalculated,
        ),
        const Divider(height: 24),
        _SummaryRow(
          label: context.l10n.marketPurchaseTotal,
          value: marketMoney(subtotal),
          strong: true,
        ),
      ],
    ),
  );
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.strong = false,
  });
  final String label;
  final String value;
  final bool strong;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: Text(label)),
      const SizedBox(width: 12),
      Text(
        value,
        key: strong ? const Key('market_checkout_total') : null,
        style: TextStyle(
          color: strong ? AppColors.primaryDark : null,
          fontSize: strong ? 18 : null,
          fontWeight: strong ? FontWeight.w900 : FontWeight.w700,
        ),
      ),
    ],
  );
}
