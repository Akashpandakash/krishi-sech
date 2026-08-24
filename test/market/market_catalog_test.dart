import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:krishi_sech/app/router/app_router.dart';
import 'package:krishi_sech/app/theme/app_colors.dart';
import 'package:krishi_sech/features/disease_scan/domain/repositories/image_repository.dart';
import 'package:krishi_sech/features/location/presentation/controllers/location_controller.dart';
import 'package:krishi_sech/features/location/presentation/location_scope.dart';
import 'package:krishi_sech/features/market/data/datasources/local_mandi_price_data_source.dart';
import 'package:krishi_sech/features/market/domain/entities/mandi_price.dart';
import 'package:krishi_sech/features/market/domain/entities/market_product.dart';
import 'package:krishi_sech/features/market/domain/entities/produce_listing.dart';
import 'package:krishi_sech/features/market/domain/repositories/mandi_price_repository.dart';
import 'package:krishi_sech/features/market/domain/repositories/market_repository.dart';
import 'package:krishi_sech/features/market/domain/repositories/produce_listing_repository.dart';
import 'package:krishi_sech/features/market/presentation/pages/market_page.dart';
import 'package:krishi_sech/features/market/presentation/pages/product_details_page.dart';
import 'package:krishi_sech/features/my_crop/domain/entities/crop.dart';
import 'package:krishi_sech/features/my_crop/presentation/crop_asset.dart';
import 'package:krishi_sech/l10n/generated/app_localizations.dart';

void main() {
  testWidgets('Mandi Prices is the default Market tab', (tester) async {
    await _pumpMarket(tester);

    expect(find.byKey(const Key('mandi_prices_list')), findsOneWidget);
    expect(find.text('Wheat'), findsOneWidget);
    expect(find.text('Burdwan Krishak Bazar'), findsOneWidget);
    expect(find.text('Premium Wheat Seeds'), findsNothing);
    expect(find.byKey(const Key('mandi_reference_notice')), findsOneWidget);
    expect(find.byKey(const Key('mandi_trend_unverified')), findsWidgets);
    expect(find.textContaining('Reference price'), findsWidgets);
  });

  testWidgets('unknown Mandi provenance never claims current freshness', (
    tester,
  ) async {
    await _pumpMarket(
      tester,
      mandiRepository: const _LongNameMandiPriceRepository(),
    );

    expect(find.text('Price freshness is unavailable'), findsOneWidget);
    expect(find.byKey(const Key('mandi_trend_unverified')), findsOneWidget);
    expect(find.textContaining('Last updated:'), findsNothing);
  });

  testWidgets('verified live Mandi metadata retains update time and trend', (
    tester,
  ) async {
    await _pumpMarket(tester, mandiRepository: const _AllCropsRepository());

    expect(find.textContaining('Last updated:'), findsWidgets);
    expect(find.byKey(const Key('mandi_trend_up')), findsWidgets);
    expect(find.byKey(const Key('mandi_reference_notice')), findsNothing);
  });

  testWidgets('Market switches between Mandi Prices and Shop', (tester) async {
    await _pumpMarket(tester);

    await _openShopLanding(tester);
    expect(find.byKey(const Key('farmer_produce_empty')), findsOneWidget);
    await tester.tap(find.byKey(const Key('shop_agri_supplies_tab')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('market_product_premium-wheat-seeds')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('market_reference_catalog_notice')),
      findsOneWidget,
    );
    expect(
      find.text(
        'Reference catalog only. Inventory and purchasing are not confirmed live.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('market_mandi_tab')));
    await tester.pumpAndSettle();
    expect(find.text('Burdwan Krishak Bazar'), findsOneWidget);
  });

  testWidgets('Shop defaults to Farmer Produce and hides Under Review', (
    tester,
  ) async {
    await _pumpMarket(
      tester,
      listingRepository: _ListingRepositoryStub([_listing()]),
    );

    await _openShopLanding(tester);
    expect(find.byKey(const Key('farmer_produce_view')), findsOneWidget);
    expect(find.byKey(const Key('farmer_produce_empty')), findsOneWidget);
    expect(find.byKey(const Key('farmer_produce_listing-1')), findsNothing);
  });

  testWidgets('live Farmer Produce renders and opens buyer-safe details', (
    tester,
  ) async {
    await _pumpMarket(
      tester,
      listingRepository: _ListingRepositoryStub([
        _listing(status: ProduceListingStatus.live),
      ]),
    );

    await _openShopLanding(tester);
    expect(find.byKey(const Key('farmer_produce_listing-1')), findsOneWidget);
    expect(find.text('₹2300 / quintal'), findsOneWidget);
    expect(find.text('20 quintal available'), findsOneWidget);

    await tester.tap(find.byKey(const Key('farmer_produce_listing-1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('farmer_produce_details')), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const Key('send_purchase_request')),
      220,
    );
    expect(find.byKey(const Key('send_purchase_request')), findsOneWidget);
  });

  testWidgets('Farmer Produce crop filter keeps only matching live listings', (
    tester,
  ) async {
    await _pumpMarket(
      tester,
      listingRepository: _ListingRepositoryStub([
        _listing(status: ProduceListingStatus.live),
        _listing(
          id: 'listing-2',
          crop: CropKind.wheat,
          status: ProduceListingStatus.live,
        ),
      ]),
    );

    await _openShopLanding(tester);
    await tester.tap(find.byKey(const Key('farmer_produce_crop_filter')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Wheat').last);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('farmer_produce_listing-1')), findsNothing);
    expect(find.byKey(const Key('farmer_produce_listing-2')), findsOneWidget);
  });

  testWidgets('Farmer Produce and Agri Supplies fit 320x568', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await _pumpMarket(
      tester,
      locale: const Locale('bn'),
      listingRepository: _ListingRepositoryStub([
        _listing(status: ProduceListingStatus.live),
      ]),
    );

    await _openShopLanding(tester);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byKey(const Key('shop_agri_supplies_tab')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('market_product_premium-wheat-seeds')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Farmer Produce filters fit Hindi at 360 logical pixels', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 720));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await _pumpMarket(
      tester,
      locale: const Locale('hi'),
      listingRepository: _ListingRepositoryStub([
        _listing(status: ProduceListingStatus.live),
      ]),
    );

    await _openShopLanding(tester);
    expect(find.byKey(const Key('farmer_produce_crop_filter')), findsOneWidget);
    expect(
      find.byKey(const Key('farmer_produce_location_filter')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('farmer_produce_availability_filter')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Market returns from Shop to Mandi Prices', (tester) async {
    await _pumpMarket(tester);
    await _openShop(tester);
    expect(find.text('Premium Wheat Seeds'), findsOneWidget);

    await tester.tap(find.byKey(const Key('market_mandi_tab')));
    await tester.pumpAndSettle();
    expect(find.text('Burdwan Krishak Bazar'), findsOneWidget);
  });

  testWidgets('Market opens the new Sell tab without changing adjacent tabs', (
    tester,
  ) async {
    await _pumpMarket(tester);

    await _openSell(tester);
    expect(find.byKey(const Key('sell_market_view')), findsOneWidget);
    expect(find.byKey(const Key('sell_empty_state')), findsOneWidget);

    await _openShop(tester);
    expect(find.text('Premium Wheat Seeds'), findsOneWidget);
  });

  testWidgets('Sell form validates and submits a local Under Review listing', (
    tester,
  ) async {
    await _pumpMarket(tester);
    await _openSell(tester);
    await tester.tap(find.byKey(const Key('sell_add_product_top')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('sell_product_form')), findsOneWidget);
    await _scrollTo(tester, const Key('sell_submit'));
    await tester.tap(find.byKey(const Key('sell_submit')));
    await tester.pump();
    expect(find.byKey(const Key('sell_product_form')), findsOneWidget);

    await _scrollTo(tester, const Key('sell_crop_paddy'), delta: -350);
    await tester.tap(find.byKey(const Key('sell_crop_paddy')));
    await _scrollTo(tester, const Key('sell_quantity'));
    await tester.enterText(find.byKey(const Key('sell_quantity')), '12');
    await _scrollTo(tester, const Key('sell_price'));
    await tester.enterText(find.byKey(const Key('sell_price')), '2300');
    await _scrollTo(tester, const Key('sell_location'));
    await tester.enterText(
      find.byKey(const Key('sell_location')),
      'Hooghly farm collection point',
    );
    await _scrollTo(tester, const Key('sell_submit'));
    await tester.tap(find.byKey(const Key('sell_submit')));
    await tester.pumpAndSettle();

    expect(find.text('Under Review'), findsOneWidget);
    expect(find.byKey(const Key('sell_empty_state')), findsNothing);
    expect(find.textContaining('₹2300 / quintal'), findsOneWidget);
  });

  testWidgets('Sell photo actions reuse the existing picker abstraction', (
    tester,
  ) async {
    final picker = _ImageRepositoryStub();
    await _pumpMarket(tester, sellImageRepository: picker);
    await _openSell(tester);
    await tester.tap(find.byKey(const Key('sell_add_product_top')));
    await tester.pumpAndSettle();

    await _scrollTo(tester, const Key('sell_take_photo'));
    await tester.tap(find.byKey(const Key('sell_take_photo')));
    await tester.pumpAndSettle();
    expect(picker.cameraCalls, 1);
    expect(find.byKey(const Key('sell_photo_preview')), findsOneWidget);
    expect(find.text('Photo added'), findsOneWidget);

    await tester.tap(find.byKey(const Key('sell_replace_photo')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sell_replace_gallery')));
    await tester.pumpAndSettle();
    expect(picker.galleryCalls, 1);

    await tester.tap(find.byKey(const Key('sell_remove_photo')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('sell_photo_preview')), findsNothing);
    expect(find.byKey(const Key('sell_take_photo')), findsOneWidget);
    expect(find.byKey(const Key('sell_choose_gallery')), findsOneWidget);
  });

  testWidgets('Sell crop cards use every shared 3D crop asset mapping', (
    tester,
  ) async {
    await _pumpMarket(tester);
    await _openSell(tester);
    await tester.tap(find.byKey(const Key('sell_add_product_top')));
    await tester.pumpAndSettle();

    for (final crop in CropKind.values) {
      final card = find.byKey(Key('sell_crop_${crop.name}'));
      expect(card, findsOneWidget);
      final image = tester.widget<Image>(
        find.descendant(of: card, matching: find.byType(Image)),
      );
      expect((image.image as AssetImage).assetName, cropAssetPath(crop));
    }

    await tester.tap(find.byKey(const Key('sell_crop_paddy')));
    await tester.pump();
    final selectedCard = tester.widget<Container>(
      find.byKey(const Key('sell_crop_paddy')),
    );
    final decoration = selectedCard.decoration! as BoxDecoration;
    expect(decoration.color, AppColors.lightGreen);
    expect(decoration.border, isNotNull);
    expect(
      find.descendant(
        of: find.byKey(const Key('sell_crop_paddy')),
        matching: find.byIcon(Icons.check_circle),
      ),
      findsOneWidget,
    );
  });

  testWidgets('Sell availability reveals the date layout when selected', (
    tester,
  ) async {
    await _pumpMarket(tester);
    await _openSell(tester);
    await tester.tap(find.byKey(const Key('sell_add_product_top')));
    await tester.pumpAndSettle();

    await _scrollTo(tester, const Key('sell_available_from_option'));
    await tester.tap(find.byKey(const Key('sell_available_from_option')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('sell_availability_date')), findsOneWidget);

    await tester.tap(find.byKey(const Key('sell_available_now_option')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('sell_availability_date')), findsNothing);
  });

  testWidgets('Sell listing opens details and supports local edit and delete', (
    tester,
  ) async {
    await _pumpMarket(tester);
    await _createListing(tester);

    await tester.tap(find.text('Paddy').last);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('sell_listing_details')), findsOneWidget);

    await tester.tap(find.byKey(const Key('sell_edit_listing')));
    await tester.pumpAndSettle();
    await _scrollTo(tester, const Key('sell_price'));
    await tester.enterText(find.byKey(const Key('sell_price')), '2450');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    await _scrollTo(tester, const Key('sell_submit'));
    await tester.tap(find.byKey(const Key('sell_submit')));
    await tester.pumpAndSettle();
    expect(find.text('₹2450 / quintal'), findsOneWidget);

    await tester.tap(find.byKey(const Key('sell_delete_listing')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('sell_empty_state')), findsOneWidget);
  });

  testWidgets('Sell form remains scrollable with keyboard on 320x568', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await _pumpMarket(tester, locale: const Locale('hi'));
    await _openSell(tester);
    await tester.tap(find.byKey(const Key('sell_add_product_top')));
    await tester.pumpAndSettle();

    await _scrollTo(tester, const Key('sell_notes'));
    await tester.tap(find.byKey(const Key('sell_notes')));
    await tester.showKeyboard(find.byKey(const Key('sell_notes')));
    await tester.pump();
    expect(find.byKey(const Key('sell_product_form')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('crop filter narrows mandi prices', (tester) async {
    await _pumpMarket(tester);

    await tester.tap(find.byKey(const Key('mandi_crop_filter')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Wheat').last);
    await tester.pumpAndSettle();

    expect(find.text('Burdwan Krishak Bazar'), findsOneWidget);
    expect(find.text('Koley Market'), findsNothing);
  });

  testWidgets('district filter narrows mandi prices', (tester) async {
    await _pumpMarket(tester);

    await tester.tap(find.byKey(const Key('mandi_district_filter')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kolkata').last);
    await tester.pumpAndSettle();

    expect(find.text('Koley Market'), findsNWidgets(2));
    expect(find.text('Burdwan Krishak Bazar'), findsNothing);
  });

  testWidgets('market and combined filters preserve existing filter logic', (
    tester,
  ) async {
    await _pumpMarket(tester);

    await tester.tap(find.byKey(const Key('mandi_market_filter')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Koley Market').last);
    await tester.pumpAndSettle();
    expect(find.text('Koley Market'), findsNWidgets(3));

    await tester.tap(find.byKey(const Key('mandi_crop_filter')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Paddy').last);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('mandi_price_paddy-koley')), findsOneWidget);
    expect(find.text('Potato'), findsNothing);
  });

  testWidgets('all mandi crops use shared 3D asset mappings', (tester) async {
    await _pumpMarket(tester, mandiRepository: const _AllCropsRepository());

    const labels = [
      'Paddy',
      'Wheat',
      'Maize',
      'Mustard',
      'Tomato',
      'Potato',
      'Onion',
    ];
    for (var index = 0; index < MandiCrop.values.length; index++) {
      final crop = MandiCrop.values[index];
      await tester.tap(find.byKey(const Key('mandi_crop_filter')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(labels[index]).last);
      await tester.pumpAndSettle();
      expect(find.byKey(Key('mandi_crop_asset_${crop.name}')), findsOneWidget);
      expect(
        find.byKey(Key('mandi_trend_${PriceTrend.values[index % 3].name}')),
        findsOneWidget,
      );
    }
  });

  testWidgets('mandi error retries and resolves to populated prices', (
    tester,
  ) async {
    final repository = _RetryMandiPriceRepository();
    await _pumpMarket(tester, mandiRepository: repository);

    expect(
      find.text('Mandi prices could not be loaded. Please retry.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(repository.calls, 2);
    expect(find.text('Burdwan Krishak Bazar'), findsOneWidget);
  });

  testWidgets('empty mandi state is shown', (tester) async {
    await _pumpMarket(
      tester,
      mandiRepository: const _EmptyMandiPriceRepository(),
    );

    expect(find.byKey(const Key('mandi_empty_state')), findsOneWidget);
    expect(find.text('No mandi prices match these filters.'), findsOneWidget);
  });

  testWidgets('Mandi Prices fits a small physical-phone layout', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await _pumpMarket(tester);

    expect(find.byKey(const Key('mandi_prices_list')), findsOneWidget);
    expect(find.byKey(const Key('mandi_crop_filter')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('long market names and translated filters fit compact layouts', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    for (final locale in const [Locale('bn'), Locale('hi')]) {
      await _pumpMarket(
        tester,
        locale: locale,
        mandiRepository: const _LongNameMandiPriceRepository(),
      );
      expect(find.byKey(const Key('mandi_prices_list')), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('product card opens Product Details and back returns to Market', (
    tester,
  ) async {
    await _pumpMarket(tester);
    await _openShop(tester);

    await tester.tap(
      find.byKey(const Key('market_product_premium-wheat-seeds')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Product Details'), findsOneWidget);
    expect(find.text('Premium Wheat Seeds'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Krishi Market'), findsOneWidget);
  });

  testWidgets('Product Details renders complete catalog information', (
    tester,
  ) async {
    await _pumpMarket(tester);
    await _openShop(tester);
    await tester.tap(
      find.byKey(const Key('market_product_premium-wheat-seeds')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Seeds'), findsOneWidget);
    expect(find.text('₹1250 / bag'), findsWidgets);
    expect(find.text('About this product'), findsOneWidget);
    expect(
      find.text(
        'Clean, high-quality wheat seed suitable for timely sowing and dependable field establishment.',
      ),
      findsOneWidget,
    );
    expect(
      find.text('Catalog quantity: 48 (not live inventory)'),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('market_product_reference_notice')),
      findsOneWidget,
    );
    expect(find.text('Krishi Sech Seeds Cooperative'), findsOneWidget);
    expect(
      find.byKey(const Key('market_product_image_placeholder')),
      findsOneWidget,
    );
    expect(find.text('Review purchase'), findsOneWidget);
    expect(find.text('Total ₹1250'), findsOneWidget);
  });

  testWidgets('Product Details reuses Wheat and Tomato list visuals', (
    tester,
  ) async {
    await _pumpMarket(tester);
    await _openShop(tester);

    await tester.tap(
      find.byKey(const Key('market_product_premium-wheat-seeds')),
    );
    await tester.pumpAndSettle();
    final wheat = tester.widget<Image>(
      find.byKey(const Key('market_product_detail_asset_premium-wheat-seeds')),
    );
    expect(
      (wheat.image as AssetImage).assetName,
      cropAssetPath(CropKind.wheat),
    );

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('market_search_field')),
      'tomato',
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('market_product_tomato-seeds')));
    await tester.pumpAndSettle();
    final tomato = tester.widget<Image>(
      find.byKey(const Key('market_product_detail_asset_tomato-seeds')),
    );
    expect(
      (tomato.image as AssetImage).assetName,
      cropAssetPath(CropKind.tomato),
    );
    expect(find.text('Tomato Seeds'), findsOneWidget);
    expect(find.text('₹320 / pack'), findsWidgets);
    expect(find.text('Currently out of stock'), findsWidgets);
  });

  testWidgets('Product Details retains safe fallback for unmapped products', (
    tester,
  ) async {
    await _pumpProductDetails(
      tester,
      const MarketProduct(
        id: 'organic-fertilizer',
        kind: MarketProductKind.organicFertilizer,
        category: MarketCategory.fertilizers,
        price: 680,
        unit: MarketUnit.pack,
        stockQuantity: 32,
        vendor: 'Green Soil Organics',
      ),
    );

    expect(
      find.byKey(
        const Key('market_product_detail_fallback_organic-fertilizer'),
      ),
      findsOneWidget,
    );
    expect(find.text('₹680 / pack'), findsWidgets);
  });

  for (final locale in const [Locale('bn'), Locale('hi')]) {
    testWidgets('Product Details fits 320x568 in ${locale.languageCode}', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(320, 568));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await _pumpProductDetails(
        tester,
        const MarketProduct(
          id: 'tomato-seeds',
          kind: MarketProductKind.tomatoSeeds,
          category: MarketCategory.seeds,
          price: 320,
          unit: MarketUnit.pack,
          stockQuantity: 0,
          vendor: 'Krishi Sech Seeds Cooperative',
        ),
        locale: locale,
      );

      expect(find.byType(SingleChildScrollView), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Agri Supplies reuses seed assets and safe icon fallbacks', (
    tester,
  ) async {
    await _pumpMarket(tester);
    await _openShop(tester);

    final wheatImage = tester.widget<Image>(
      find.byKey(const Key('market_product_asset_premium-wheat-seeds')),
    );
    expect(
      (wheatImage.image as AssetImage).assetName,
      cropAssetPath(CropKind.wheat),
    );
    expect(
      find.byKey(const Key('market_product_fallback_organic-fertilizer')),
      findsOneWidget,
    );

    await tester.drag(
      find.byKey(const Key('market_scroll_view')),
      const Offset(0, -320),
    );
    await tester.pumpAndSettle();
    final tomatoImage = tester.widget<Image>(
      find.byKey(const Key('market_product_asset_tomato-seeds')),
    );
    expect(
      (tomatoImage.image as AssetImage).assetName,
      cropAssetPath(CropKind.tomato),
    );
    expect(
      find.byKey(const Key('market_product_fallback_garden-sprayer')),
      findsOneWidget,
    );
  });

  testWidgets('search filters the product catalog', (tester) async {
    await _pumpMarket(tester);
    await _openShop(tester);

    await tester.enterText(
      find.byKey(const Key('market_search_field')),
      'tomato',
    );
    await tester.pump();

    expect(find.text('Tomato Seeds'), findsOneWidget);
    expect(find.text('Premium Wheat Seeds'), findsNothing);
    expect(find.text('Garden Sprayer'), findsNothing);
  });

  testWidgets('category chip filters the product catalog', (tester) async {
    await _pumpMarket(tester);
    await _openShop(tester);

    await tester.tap(find.byKey(const Key('market_category_fertilizers')));
    await tester.pump();

    expect(find.text('Organic Fertilizer'), findsOneWidget);
    expect(find.text('Premium Wheat Seeds'), findsNothing);
    expect(find.text('Garden Sprayer'), findsNothing);
  });

  testWidgets('All, Seeds, Fertilizers and Tools filters remain exact', (
    tester,
  ) async {
    await _pumpMarket(tester);
    await _openShop(tester);
    expect(
      find.byKey(const Key('market_product_premium-wheat-seeds')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('market_product_garden-sprayer')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('market_category_seeds')));
    await tester.pump();
    expect(
      find.byKey(const Key('market_product_premium-wheat-seeds')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('market_product_tomato-seeds')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('market_product_organic-fertilizer')),
      findsNothing,
    );

    await tester.tap(find.byKey(const Key('market_category_fertilizers')));
    await tester.pump();
    expect(
      find.byKey(const Key('market_product_organic-fertilizer')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('market_product_premium-wheat-seeds')),
      findsNothing,
    );

    await tester.tap(find.byKey(const Key('market_category_tools')));
    await tester.pump();
    expect(
      find.byKey(const Key('market_product_garden-sprayer')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('market_product_organic-fertilizer')),
      findsNothing,
    );

    await tester.tap(find.widgetWithText(FilterChip, 'All'));
    await tester.pump();
    expect(
      find.byKey(const Key('market_product_premium-wheat-seeds')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('market_product_garden-sprayer')),
      findsOneWidget,
    );
  });

  testWidgets('empty catalog state is shown', (tester) async {
    await _pumpMarket(tester, repository: const _EmptyMarketRepository());
    await _openShop(tester);

    expect(find.byKey(const Key('market_empty_state')), findsOneWidget);
    expect(find.text('No products match your search.'), findsOneWidget);
  });
}

Future<void> _pumpMarket(
  WidgetTester tester, {
  MarketRepository? repository,
  MandiPriceRepository? mandiRepository,
  Locale locale = const Locale('en'),
  ImageRepository? sellImageRepository,
  ProduceListingRepository? listingRepository,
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
      home: LocationScope(
        controller: LocationController.inMemory(),
        child: Scaffold(
          body: MarketPage(
            repository: repository,
            mandiRepository: mandiRepository,
            sellImageRepository: sellImageRepository,
            listingRepository: listingRepository,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _pumpProductDetails(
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
      home: ProductDetailsPage(product: product),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _openShop(WidgetTester tester) async {
  await _openShopLanding(tester);
  await tester.tap(find.byKey(const Key('shop_agri_supplies_tab')));
  await tester.pumpAndSettle();
}

Future<void> _openShopLanding(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('market_shop_tab')));
  await tester.pumpAndSettle();
}

Future<void> _openSell(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('market_sell_tab')));
  await tester.pumpAndSettle();
}

Future<void> _createListing(WidgetTester tester) async {
  await _openSell(tester);
  await tester.tap(find.byKey(const Key('sell_add_product_top')));
  await tester.pumpAndSettle();
  await _scrollTo(tester, const Key('sell_crop_paddy'), delta: -350);
  await tester.tap(find.byKey(const Key('sell_crop_paddy')));
  await _scrollTo(tester, const Key('sell_quantity'));
  await tester.enterText(find.byKey(const Key('sell_quantity')), '10');
  await _scrollTo(tester, const Key('sell_price'));
  await tester.enterText(find.byKey(const Key('sell_price')), '2300');
  await _scrollTo(tester, const Key('sell_location'));
  await tester.enterText(find.byKey(const Key('sell_location')), 'Hooghly');
  await _scrollTo(tester, const Key('sell_submit'));
  await tester.tap(find.byKey(const Key('sell_submit')));
  await tester.pumpAndSettle();
}

Future<void> _scrollTo(
  WidgetTester tester,
  Key key, {
  double delta = 300,
}) async {
  final formScroll = find
      .descendant(
        of: find.byKey(const Key('sell_product_form')),
        matching: find.byType(Scrollable),
      )
      .first;
  final target = find.byKey(key);
  final dragOffset = Offset(0, delta < 0 ? 300 : -300);
  for (var attempt = 0; attempt < 20 && target.evaluate().isEmpty; attempt++) {
    await tester.drag(formScroll, dragOffset);
    await tester.pump();
  }
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
}

class _ImageRepositoryStub implements ImageRepository {
  int cameraCalls = 0;
  int galleryCalls = 0;

  @override
  Future<String?> takePhoto() async {
    cameraCalls++;
    return '/tmp/test-sell-camera.jpg';
  }

  @override
  Future<String?> chooseFromGallery() async {
    galleryCalls++;
    return '/tmp/test-sell-gallery.jpg';
  }
}

ProduceListing _listing({
  String id = 'listing-1',
  CropKind crop = CropKind.paddy,
  ProduceListingStatus status = ProduceListingStatus.underReview,
}) => ProduceListing(
  id: id,
  crop: crop,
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

class _ListingRepositoryStub implements ProduceListingRepository {
  _ListingRepositoryStub(List<ProduceListing> listings)
    : _listings = List.of(listings);

  final List<ProduceListing> _listings;

  @override
  Future<List<ProduceListing>> getListings() async => List.of(_listings);

  @override
  Future<ProduceListing> addListing(ProduceListing listing) async {
    _listings.add(listing);
    return listing;
  }

  @override
  Future<ProduceListing> updateListing(ProduceListing listing) async {
    final index = _listings.indexWhere((item) => item.id == listing.id);
    _listings[index] = listing;
    return listing;
  }

  @override
  Future<void> deleteListing(String id) async {
    _listings.removeWhere((item) => item.id == id);
  }
}

class _EmptyMarketRepository implements MarketRepository {
  const _EmptyMarketRepository();

  @override
  Future<List<MarketProduct>> getProducts() async => const [];
}

class _EmptyMandiPriceRepository implements MandiPriceRepository {
  const _EmptyMandiPriceRepository();

  @override
  Future<List<MandiPrice>> getPrices() async => const [];
}

class _RetryMandiPriceRepository implements MandiPriceRepository {
  int calls = 0;

  @override
  Future<List<MandiPrice>> getPrices() async {
    calls++;
    if (calls == 1) throw StateError('temporary failure');
    return const LocalMandiPriceDataSource().getPrices();
  }
}

class _AllCropsRepository implements MandiPriceRepository {
  const _AllCropsRepository();

  @override
  Future<List<MandiPrice>> getPrices() async => [
    for (var index = 0; index < MandiCrop.values.length; index++)
      MandiPrice(
        id: 'crop-$index',
        // `crop` is derived from the published commodity name now, and every
        // MandiCrop's enum name is exactly the string AGMARKNET publishes.
        commodity: MandiCrop.values[index].name,
        state: 'West Bengal',
        marketName: 'Krishi Market $index',
        district: 'District $index',
        minPrice: 1000 + index,
        maxPrice: 1200 + index,
        modalPrice: 1100 + index,
        unit: 'quintal',
        arrivalDate: DateTime(2026, 8, 6, 8, 30),
        // Cycles the three directional trends only: `unknown` is the absence
        // of a comparison, not a fourth direction to render.
        trend: PriceTrend.values[index % 3],
        provenance: MandiPriceProvenance.live,
      ),
  ];
}

class _LongNameMandiPriceRepository implements MandiPriceRepository {
  const _LongNameMandiPriceRepository();

  @override
  Future<List<MandiPrice>> getPrices() async => [
    MandiPrice(
      id: 'long-name',
      commodity: 'Wheat',
      state: 'West Bengal',
      marketName: 'Burdwan Regional Farmers Agricultural Wholesale Market',
      district: 'Purba Bardhaman Agricultural Administrative District',
      minPrice: 2350,
      maxPrice: 2520,
      modalPrice: 2440,
      unit: 'quintal',
      arrivalDate: DateTime(2026, 8, 6, 8, 30),
      trend: PriceTrend.up,
    ),
  ];
}
