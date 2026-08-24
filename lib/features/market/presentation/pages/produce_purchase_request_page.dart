import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:krishi_sech/app/router/app_routes.dart';
import 'package:krishi_sech/app/theme/app_colors.dart';
import 'package:krishi_sech/features/market/presentation/produce_listing_text.dart';
import 'package:krishi_sech/features/market/presentation/wholesale/produce_purchase_request_models.dart';
import 'package:krishi_sech/features/market/presentation/wholesale/produce_purchase_widgets.dart';
import 'package:krishi_sech/l10n/l10n.dart';
import 'package:krishi_sech/shared/presentation/widgets/responsive_content.dart';

class ProducePurchaseRequestPage extends StatefulWidget {
  const ProducePurchaseRequestPage({required this.arguments, super.key});
  final ProducePurchaseRequestArguments arguments;

  @override
  State<ProducePurchaseRequestPage> createState() =>
      _ProducePurchaseRequestPageState();
}

class _ProducePurchaseRequestPageState
    extends State<ProducePurchaseRequestPage> {
  final _formKey = GlobalKey<FormState>();
  final _buyer = TextEditingController();
  final _contact = TextEditingController();
  final _mobile = TextEditingController();
  final _business = TextEditingController();
  final _locality = TextEditingController();
  final _district = TextEditingController();
  final _state = TextEditingController();
  final _pin = TextEditingController();
  final _message = TextEditingController();
  late double _quantity;
  var _preference = ProduceFulfillmentPreference.pickup;

  @override
  void initState() {
    super.initState();
    _quantity = widget.arguments.requestedQuantity;
  }

  @override
  void dispose() {
    for (final controller in [
      _buyer,
      _contact,
      _mobile,
      _business,
      _locality,
      _district,
      _state,
      _pin,
      _message,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  String? _required(String? value) =>
      value?.trim().isEmpty ?? true ? context.l10n.requiredField : null;

  void _review() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pushNamed(
      AppRoutes.marketProduceReviewRequest,
      arguments: ProduceReviewRequestArguments(
        listing: widget.arguments.listing,
        requestedQuantity: _quantity,
        buyerDetails: ProduceBuyerDetails(
          buyerName: _buyer.text.trim(),
          contactPerson: _contact.text.trim(),
          mobileNumber: _mobile.text.trim(),
          businessName: _business.text.trim().isEmpty
              ? null
              : _business.text.trim(),
          locality: _locality.text.trim(),
          district: _district.text.trim(),
          state: _state.text.trim(),
          pinCode: _pin.text.trim(),
          fulfillmentPreference: _preference,
          message: _message.text.trim().isEmpty ? null : _message.text.trim(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final listing = widget.arguments.listing;
    final unit = produceUnitLabel(context, listing.quantityUnit);
    return Scaffold(
      backgroundColor: AppColors.paleGreen,
      appBar: AppBar(
        title: Text(context.l10n.purchaseRequest),
        backgroundColor: AppColors.paleGreen,
        surfaceTintColor: Colors.transparent,
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          key: const Key('produce_purchase_request_scroll'),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom > 0 ? 24 : 0,
          ),
          child: ResponsiveContent(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 30),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    context.l10n.purchaseRequestSubtitle,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                  const SizedBox(height: 12),
                  ProduceSummaryCard(listing: listing),
                  const SizedBox(height: 12),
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
                        const SizedBox(height: 10),
                        ProduceInfoRow(
                          label: context.l10n.estimatedValue,
                          value: producePrice(listing.askingPrice * _quantity),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  ProduceSectionCard(
                    title: context.l10n.buyerDetails,
                    icon: Icons.badge_outlined,
                    child: Column(
                      children: [
                        _Field(
                          key: const Key('produce_buyer_name'),
                          controller: _buyer,
                          label: context.l10n.buyerBusinessName,
                          validator: _required,
                        ),
                        _Field(
                          key: const Key('produce_contact_person'),
                          controller: _contact,
                          label: context.l10n.contactPerson,
                          validator: _required,
                        ),
                        _Field(
                          key: const Key('produce_mobile'),
                          controller: _mobile,
                          label: context.l10n.mobileNumber,
                          keyboardType: TextInputType.phone,
                          formatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(10),
                          ],
                          validator: (value) =>
                              RegExp(r'^\d{10}$').hasMatch(value?.trim() ?? '')
                              ? null
                              : context.l10n.validMobileRequired,
                        ),
                        _Field(
                          key: const Key('produce_business_optional'),
                          controller: _business,
                          label: context.l10n.businessFirmOptional,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  ProduceSectionCard(
                    title: context.l10n.fulfillmentPreference,
                    icon: Icons.local_shipping_outlined,
                    child: Column(
                      children: [
                        _PreferenceOption(
                          key: const Key('produce_pickup_preference'),
                          selected:
                              _preference ==
                              ProduceFulfillmentPreference.pickup,
                          icon: Icons.agriculture_outlined,
                          label: context.l10n.pickupFromFarmer,
                          onTap: () => setState(
                            () => _preference =
                                ProduceFulfillmentPreference.pickup,
                          ),
                        ),
                        const SizedBox(height: 8),
                        _PreferenceOption(
                          key: const Key('produce_delivery_preference'),
                          selected:
                              _preference ==
                              ProduceFulfillmentPreference.requestDelivery,
                          icon: Icons.local_shipping_outlined,
                          label: context.l10n.requestDelivery,
                          onTap: () => setState(
                            () => _preference =
                                ProduceFulfillmentPreference.requestDelivery,
                          ),
                        ),
                        if (_preference ==
                            ProduceFulfillmentPreference.requestDelivery) ...[
                          const SizedBox(height: 10),
                          _Notice(text: context.l10n.deliverySetupWarning),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  ProduceSectionCard(
                    title: context.l10n.buyerLocation,
                    icon: Icons.location_on_outlined,
                    child: Column(
                      children: [
                        _Field(
                          key: const Key('produce_locality'),
                          controller: _locality,
                          label: context.l10n.locality,
                          validator: _required,
                        ),
                        _Field(
                          key: const Key('produce_district'),
                          controller: _district,
                          label: context.l10n.district,
                          validator: _required,
                        ),
                        _Field(
                          key: const Key('produce_state'),
                          controller: _state,
                          label: context.l10n.state,
                          validator: _required,
                        ),
                        _Field(
                          key: const Key('produce_pin'),
                          controller: _pin,
                          label: context.l10n.pinCode,
                          keyboardType: TextInputType.number,
                          formatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(6),
                          ],
                          validator: (value) =>
                              RegExp(r'^\d{6}$').hasMatch(value?.trim() ?? '')
                              ? null
                              : context.l10n.validPinRequired,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  ProduceSectionCard(
                    title: context.l10n.messageOptional,
                    icon: Icons.chat_bubble_outline,
                    child: TextFormField(
                      key: const Key('produce_request_message'),
                      controller: _message,
                      minLines: 3,
                      maxLines: 5,
                      decoration: InputDecoration(
                        hintText: context.l10n.messageToFarmerHint,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    key: const Key('review_purchase_request'),
                    onPressed: _review,
                    icon: const Icon(Icons.fact_check_outlined),
                    label: Text(context.l10n.reviewRequest),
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
    this.validator,
    this.keyboardType,
    this.formatters,
    super.key,
  });
  final TextEditingController controller;
  final String label;
  final String? Function(String?)? validator;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? formatters;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      inputFormatters: formatters,
      validator: validator,
      decoration: InputDecoration(labelText: label),
    ),
  );
}

class _Notice extends StatelessWidget {
  const _Notice({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(11),
    decoration: BoxDecoration(
      color: const Color(0xFFFFF4DE),
      borderRadius: BorderRadius.circular(13),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.info_outline, size: 20, color: Color(0xFF916000)),
        const SizedBox(width: 8),
        Expanded(child: Text(text)),
      ],
    ),
  );
}

class _PreferenceOption extends StatelessWidget {
  const _PreferenceOption({
    required this.selected,
    required this.icon,
    required this.label,
    required this.onTap,
    super.key,
  });

  final bool selected;
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: selected ? AppColors.lightGreen : const Color(0xFFF7FAF7),
    borderRadius: BorderRadius.circular(14),
    child: InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          child: Row(
            children: [
              Icon(icon, color: AppColors.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              Icon(
                selected ? Icons.radio_button_checked : Icons.radio_button_off,
                color: selected ? AppColors.primary : const Color(0xFF839087),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
