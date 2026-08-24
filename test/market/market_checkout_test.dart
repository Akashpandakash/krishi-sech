import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:krishi_sech/app/router/app_router.dart';
import 'package:krishi_sech/features/market/domain/entities/market_product.dart';
import 'package:krishi_sech/features/market/presentation/pages/product_details_page.dart';
import 'package:krishi_sech/features/my_crop/domain/entities/crop.dart';
import 'package:krishi_sech/features/my_crop/presentation/crop_asset.dart';
import 'package:krishi_sech/l10n/generated/app_localizations.dart';

void main() {
  testWidgets('in-stock purchase quantity and total respect stock', (
    tester,
  ) async {
    await _pumpProduct(tester, _wheatWithStock(2));

    expect(find.text('1'), findsOneWidget);
    expect(find.text('Total ₹1250'), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(find.byKey(const Key('market_buy_now')))
          .onPressed,
      isNotNull,
    );

    await tester.tap(find.byKey(const Key('market_quantity_decrease')));
    await tester.pump();
    expect(find.text('1'), findsOneWidget);

    await tester.tap(find.byKey(const Key('market_quantity_increase')));
    await tester.pump();
    expect(find.text('2'), findsOneWidget);
    expect(find.text('Total ₹2500'), findsOneWidget);

    await tester.tap(find.byKey(const Key('market_quantity_increase')));
    await tester.pump();
    expect(find.text('2'), findsOneWidget);
    expect(find.text('Total ₹2500'), findsOneWidget);
  });

  testWidgets('Buy Now reaches checkout, review, and safe payment stop', (
    tester,
  ) async {
    await _pumpProduct(tester, _wheatWithStock(48));
    await tester.tap(find.byKey(const Key('market_quantity_increase')));
    await tester.tap(find.byKey(const Key('market_buy_now')));
    await tester.pumpAndSettle();

    expect(find.text('Checkout'), findsOneWidget);
    expect(find.text('Premium Wheat Seeds'), findsOneWidget);
    expect(find.text('₹1250 / bag'), findsWidgets);
    expect(find.text('₹2500'), findsWidgets);
    expect(
      (tester
                  .widget<Image>(
                    find.byKey(
                      const Key('checkout_product_asset_premium-wheat-seeds'),
                    ),
                  )
                  .image
              as AssetImage)
          .assetName,
      cropAssetPath(CropKind.wheat),
    );

    await _tapVisible(tester, const Key('market_review_order'));
    expect(find.text('This field is required.'), findsWidgets);

    await _fillDelivery(tester);
    await _tapVisible(tester, const Key('market_review_order'));
    expect(find.text('Review Order'), findsOneWidget);
    expect(find.text('Krishi Sech Seeds Cooperative'), findsOneWidget);
    expect(find.text('₹1250 / bag'), findsWidgets);
    expect(find.text('₹2500'), findsWidgets);

    await _tapVisible(tester, const Key('market_continue_payment'));
    expect(find.text('Payment'), findsOneWidget);
    expect(
      find.byKey(const Key('market_payment_unavailable_notice')),
      findsOneWidget,
    );
    expect(
      find.text(
        'Payment integration is not available yet. No payment or order will be created.',
      ),
      findsOneWidget,
    );
    expect(
      tester
          .widget<FilledButton>(
            find.byKey(const Key('market_payment_setup_required')),
          )
          .onPressed,
      isNull,
    );
    expect(find.textContaining('Order Successful'), findsNothing);
    expect(find.textContaining('Order Placed'), findsNothing);
  });

  testWidgets('out-of-stock Tomato cannot enter checkout', (tester) async {
    await _pumpProduct(tester, _tomato);

    expect(find.text('Currently out of stock'), findsWidgets);
    expect(
      tester
          .widget<FilledButton>(find.byKey(const Key('market_buy_now')))
          .onPressed,
      isNull,
    );
    expect(find.byKey(const Key('market_quantity_increase')), findsNothing);
    final image = tester.widget<Image>(
      find.byKey(const Key('market_product_detail_asset_tomato-seeds')),
    );
    expect(
      (image.image as AssetImage).assetName,
      cropAssetPath(CropKind.tomato),
    );
  });

  testWidgets('Review allows quantity change without creating an order', (
    tester,
  ) async {
    await _reachReview(tester);
    expect(find.text('₹1250'), findsWidgets);

    await tester.tap(find.byKey(const Key('market_quantity_increase')));
    await tester.pump();
    expect(find.text('₹2500'), findsWidgets);

    await tester.tap(find.byKey(const Key('market_edit_delivery')));
    await tester.pumpAndSettle();
    expect(find.text('Checkout'), findsOneWidget);
    expect(find.byKey(const Key('checkout_full_name')), findsOneWidget);
  });

  for (final locale in const [Locale('bn'), Locale('hi')]) {
    testWidgets('checkout is responsive in ${locale.languageCode} at 320x568', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 568);
      tester.view.viewInsets = const FakeViewPadding(bottom: 220);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetViewInsets);

      await _pumpProduct(tester, _wheatWithStock(48), locale: locale);
      await tester.tap(find.byKey(const Key('market_buy_now')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('checkout_pin_code')));
      await tester.showKeyboard(find.byKey(const Key('checkout_pin_code')));
      await tester.pump();

      expect(find.byKey(const Key('market_checkout_scroll')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('back navigation returns through each checkout step', (
    tester,
  ) async {
    await _reachReview(tester);
    await _tapVisible(tester, const Key('market_continue_payment'));
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Review Order'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Checkout'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Product Details'), findsOneWidget);
  });
}

Future<void> _reachReview(WidgetTester tester) async {
  await _pumpProduct(tester, _wheatWithStock(48));
  await tester.tap(find.byKey(const Key('market_buy_now')));
  await tester.pumpAndSettle();
  await _fillDelivery(tester);
  await _tapVisible(tester, const Key('market_review_order'));
}

Future<void> _fillDelivery(WidgetTester tester) async {
  await tester.enterText(find.byKey(const Key('checkout_full_name')), 'Farmer');
  await tester.enterText(find.byKey(const Key('checkout_phone')), '9999999999');
  await tester.enterText(
    find.byKey(const Key('checkout_address')),
    'Farm Road',
  );
  await tester.enterText(find.byKey(const Key('checkout_locality')), 'Village');
  await tester.enterText(find.byKey(const Key('checkout_district')), 'Hooghly');
  await tester.enterText(
    find.byKey(const Key('checkout_state')),
    'West Bengal',
  );
  await tester.enterText(find.byKey(const Key('checkout_pin_code')), '712001');
}

Future<void> _tapVisible(WidgetTester tester, Key key) async {
  await tester.ensureVisible(find.byKey(key));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(key));
  await tester.pumpAndSettle();
}

Future<void> _pumpProduct(
  WidgetTester tester,
  MarketProduct product, {
  Locale locale = const Locale('en'),
}) async {
  await tester.pumpWidget(
    MaterialApp(
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      onGenerateRoute: AppRouter.onGenerateRoute,
      home: ProductDetailsPage(product: product),
    ),
  );
  await tester.pumpAndSettle();
}

MarketProduct _wheatWithStock(int stock) => MarketProduct(
  id: 'premium-wheat-seeds',
  kind: MarketProductKind.premiumWheatSeeds,
  category: MarketCategory.seeds,
  price: 1250,
  unit: MarketUnit.bag,
  stockQuantity: stock,
  vendor: 'Krishi Sech Seeds Cooperative',
  provenance: MarketProductProvenance.liveInventory,
);

const _tomato = MarketProduct(
  id: 'tomato-seeds',
  kind: MarketProductKind.tomatoSeeds,
  category: MarketCategory.seeds,
  price: 320,
  unit: MarketUnit.pack,
  stockQuantity: 0,
  vendor: 'Krishi Sech Seeds Cooperative',
  provenance: MarketProductProvenance.liveInventory,
);
