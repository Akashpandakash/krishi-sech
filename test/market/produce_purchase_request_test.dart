import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:krishi_sech/app/router/app_router.dart';
import 'package:krishi_sech/features/market/domain/entities/produce_listing.dart';
import 'package:krishi_sech/features/market/presentation/pages/farmer_produce_details_page.dart';
import 'package:krishi_sech/features/my_crop/domain/entities/crop.dart';
import 'package:krishi_sech/features/my_crop/presentation/crop_asset.dart';
import 'package:krishi_sech/l10n/generated/app_localizations.dart';

void main() {
  testWidgets('only a live listing exposes the purchase request action', (
    tester,
  ) async {
    await _pump(tester, _listing(status: ProduceListingStatus.live));
    expect(find.byKey(const Key('send_purchase_request')), findsOneWidget);

    await _pump(tester, _listing(status: ProduceListingStatus.underReview));
    expect(find.byKey(const Key('send_purchase_request')), findsNothing);
    expect(
      find.byKey(const Key('farmer_purchase_unavailable')),
      findsOneWidget,
    );
  });

  testWidgets('details use crop visual and exact wholesale values', (
    tester,
  ) async {
    await _pump(tester, _listing(status: ProduceListingStatus.live));
    final image = tester.widget<Image>(find.byType(Image).first);
    expect(
      (image.image as AssetImage).assetName,
      cropAssetPath(CropKind.paddy),
    );
    expect(find.text('₹2300 / quintal'), findsOneWidget);
    expect(find.text('20 quintal available'), findsOneWidget);
    expect(find.text('Hooghly collection point'), findsOneWidget);
  });

  testWidgets('quantity is capped and estimate updates', (tester) async {
    await _pump(tester, _listing(status: ProduceListingStatus.live));
    expect(find.text('₹2300'), findsOneWidget);
    for (var index = 0; index < 25; index++) {
      await tester.tap(find.byKey(const Key('produce_quantity_increase')));
      await tester.pump();
    }
    expect(find.text('20 quintal'), findsWidgets);
    expect(find.text('₹46000'), findsOneWidget);
    final increaseButton = find.descendant(
      of: find.byKey(const Key('produce_quantity_increase')),
      matching: find.byType(IconButton),
    );
    expect(tester.widget<IconButton>(increaseButton).onPressed, isNull);
  });

  testWidgets('delivery preference stays truthful and shows setup warning', (
    tester,
  ) async {
    await _reachRequest(tester);
    await tester.ensureVisible(
      find.byKey(const Key('produce_delivery_preference')),
    );
    await tester.tap(find.byKey(const Key('produce_delivery_preference')));
    await tester.pump();
    expect(
      find.textContaining('Delivery setup is not available yet'),
      findsOneWidget,
    );
  });

  testWidgets('form validates then reaches review and truthful ready state', (
    tester,
  ) async {
    await _reachRequest(tester);
    await _tapVisible(tester, const Key('review_purchase_request'));
    expect(find.text('This field is required.'), findsWidgets);

    await tester.enterText(
      find.byKey(const Key('produce_buyer_name')),
      'Bengal Wholesale',
    );
    await tester.enterText(
      find.byKey(const Key('produce_contact_person')),
      'Rahul',
    );
    await tester.enterText(
      find.byKey(const Key('produce_mobile')),
      '9999999999',
    );
    await tester.enterText(
      find.byKey(const Key('produce_locality')),
      'Chinsurah',
    );
    await tester.enterText(
      find.byKey(const Key('produce_district')),
      'Hooghly',
    );
    await tester.enterText(
      find.byKey(const Key('produce_state')),
      'West Bengal',
    );
    await tester.enterText(find.byKey(const Key('produce_pin')), '712101');
    await tester.enterText(
      find.byKey(const Key('produce_request_message')),
      'Need collection next week',
    );
    await _tapVisible(tester, const Key('review_purchase_request'));

    expect(find.byKey(const Key('produce_review_request')), findsOneWidget);
    expect(find.text('Bengal Wholesale'), findsOneWidget);
    expect(find.text('Need collection next week'), findsOneWidget);
    expect(find.text('99••••99'), findsOneWidget);

    await _tapVisible(tester, const Key('prepare_purchase_request'));
    expect(find.byKey(const Key('produce_request_ready')), findsOneWidget);
    final disabled = tester.widget<FilledButton>(
      find.byKey(const Key('submission_setup_required')),
    );
    expect(disabled.onPressed, isNull);
    expect(find.textContaining('Order Successful'), findsNothing);
    expect(find.textContaining('Payment Successful'), findsNothing);
  });

  testWidgets('buyer can return from review to edit request details', (
    tester,
  ) async {
    await _reachReview(tester);
    await tester.tap(find.byKey(const Key('edit_produce_buyer_details')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('produce_buyer_name')), findsOneWidget);
    final buyerField = find.descendant(
      of: find.byKey(const Key('produce_buyer_name')),
      matching: find.byType(TextFormField),
    );
    expect(tester.widget<TextFormField>(buyerField).controller!.text, 'Buyer');
  });

  for (final locale in const [Locale('bn'), Locale('hi')]) {
    testWidgets('request form is keyboard-safe at 320x568 in $locale', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 568);
      tester.view.viewInsets = const FakeViewPadding(bottom: 210);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetViewInsets);

      await _pump(
        tester,
        _listing(status: ProduceListingStatus.live),
        locale: locale,
      );
      await _tapVisible(tester, const Key('send_purchase_request'));
      await tester.ensureVisible(find.byKey(const Key('produce_pin')));
      await tester.showKeyboard(find.byKey(const Key('produce_pin')));
      await tester.pump();
      expect(
        find.byKey(const Key('produce_purchase_request_scroll')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  }
}

Future<void> _reachRequest(WidgetTester tester) async {
  await _pump(tester, _listing(status: ProduceListingStatus.live));
  await _tapVisible(tester, const Key('send_purchase_request'));
}

Future<void> _reachReview(WidgetTester tester) async {
  await _reachRequest(tester);
  await tester.enterText(find.byKey(const Key('produce_buyer_name')), 'Buyer');
  await tester.enterText(
    find.byKey(const Key('produce_contact_person')),
    'Ram',
  );
  await tester.enterText(find.byKey(const Key('produce_mobile')), '9999999999');
  await tester.enterText(find.byKey(const Key('produce_locality')), 'Village');
  await tester.enterText(find.byKey(const Key('produce_district')), 'Hooghly');
  await tester.enterText(find.byKey(const Key('produce_state')), 'West Bengal');
  await tester.enterText(find.byKey(const Key('produce_pin')), '712001');
  await _tapVisible(tester, const Key('review_purchase_request'));
}

Future<void> _tapVisible(WidgetTester tester, Key key) async {
  await tester.ensureVisible(find.byKey(key));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(key));
  await tester.pumpAndSettle();
}

Future<void> _pump(
  WidgetTester tester,
  ProduceListing listing, {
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
      home: FarmerProduceDetailsPage(listing: listing),
    ),
  );
  await tester.pumpAndSettle();
}

ProduceListing _listing({required ProduceListingStatus status}) =>
    ProduceListing(
      id: 'listing-1',
      crop: CropKind.paddy,
      quantity: 20,
      quantityUnit: ProduceQuantityUnit.quintal,
      askingPrice: 2300,
      priceUnit: ProduceQuantityUnit.quintal,
      availability: ProduceAvailability.availableNow,
      location: 'Hooghly collection point',
      quality: 'Freshly harvested',
      notes: 'Clean and ready for collection.',
      status: status,
      createdAt: DateTime(2026, 8, 20),
    );
