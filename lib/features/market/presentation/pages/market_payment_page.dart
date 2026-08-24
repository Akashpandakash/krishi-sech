import 'package:flutter/material.dart';
import 'package:krishi_sech/app/theme/app_colors.dart';
import 'package:krishi_sech/features/market/presentation/checkout/market_checkout_models.dart';
import 'package:krishi_sech/features/market/presentation/checkout/market_purchase_widgets.dart';
import 'package:krishi_sech/l10n/l10n.dart';
import 'package:krishi_sech/shared/presentation/widgets/responsive_content.dart';

class MarketPaymentPage extends StatelessWidget {
  const MarketPaymentPage({required this.arguments, super.key});
  final MarketReviewOrderArguments arguments;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.paleGreen,
    appBar: AppBar(
      title: Text(context.l10n.marketPayment),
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
                product: arguments.product,
                quantity: arguments.quantity,
                keyPrefix: 'payment',
              ),
              const SizedBox(height: 14),
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(17),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        context.l10n.marketPaymentMethod,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 12),
                      _DisabledPaymentMethod(
                        icon: Icons.account_balance_outlined,
                        label: context.l10n.marketUpi,
                      ),
                      _DisabledPaymentMethod(
                        icon: Icons.credit_card_outlined,
                        label: context.l10n.marketCard,
                      ),
                      _DisabledPaymentMethod(
                        icon: Icons.payments_outlined,
                        label: context.l10n.marketCashOnDelivery,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Container(
                key: const Key('market_payment_unavailable_notice'),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF7E8),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.info_outline, color: AppColors.warning),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Text(
                        context.l10n.marketPaymentUnavailable,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(17),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          context.l10n.marketPurchaseTotal,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      Text(
                        marketMoney(arguments.subtotal),
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: AppColors.primaryDark,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              FilledButton(
                key: const Key('market_payment_setup_required'),
                onPressed: null,
                child: Text(context.l10n.marketPaymentSetupRequired),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _DisabledPaymentMethod extends StatelessWidget {
  const _DisabledPaymentMethod({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 9),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, color: Theme.of(context).disabledColor),
          const SizedBox(width: 11),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: Theme.of(context).disabledColor,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Text(
            context.l10n.marketComingSoon,
            style: Theme.of(context).textTheme.labelSmall,
          ),
        ],
      ),
    ),
  );
}
