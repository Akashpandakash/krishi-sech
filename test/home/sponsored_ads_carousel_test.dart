import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:krishi_sech/features/home/presentation/widgets/home_hero_carousel.dart';
import 'package:krishi_sech/features/home/presentation/widgets/sponsored_ads_carousel.dart';

void main() {
  const ads = [
    SponsoredAdvertisement(
      id: 'one',
      advertiserName: 'Seeds advertisement preview',
      accessibilityLabel: 'Seeds advertisement preview',
      priority: 30,
    ),
    SponsoredAdvertisement(
      id: 'two',
      advertiserName: 'Fertilizer advertisement preview',
      accessibilityLabel: 'Fertilizer advertisement preview',
      priority: 20,
    ),
    SponsoredAdvertisement(
      id: 'three',
      advertiserName: 'Equipment advertisement preview',
      accessibilityLabel: 'Equipment advertisement preview',
      priority: 10,
    ),
  ];

  Widget subject({
    List<SponsoredAdvertisement> advertisements = ads,
    Duration interval = const Duration(hours: 1),
    bool reduceMotion = false,
    ValueChanged<SponsoredAdvertisement>? onTap,
    Size size = const Size(360, 720),
  }) => MediaQuery(
    data: MediaQueryData(size: size, disableAnimations: reduceMotion),
    child: MaterialApp(
      home: Scaffold(
        body: SponsoredAdsCarousel(
          advertisements: advertisements,
          sponsoredLabel: 'Sponsored',
          autoSlideInterval: interval,
          onAdvertisementTap: onTap,
        ),
      ),
    ),
  );

  Future<void> swipe(WidgetTester tester, Offset offset) async {
    await tester.fling(
      find.byKey(const Key('sponsored_ads_page_view')),
      offset,
      1200,
    );
    await tester.pumpAndSettle();
  }

  testWidgets('preserves 1536 by 518 artwork ratio and three logical dots', (
    tester,
  ) async {
    await tester.pumpWidget(subject());

    final size = tester.getSize(
      find.byKey(const Key('sponsored_ads_page_view')),
    );
    expect(size.width / size.height, closeTo(1536 / 518, 0.01));
    expect(find.byKey(const Key('sponsored_ad_dot_0')), findsOneWidget);
    expect(find.byKey(const Key('sponsored_ad_dot_1')), findsOneWidget);
    expect(find.byKey(const Key('sponsored_ad_dot_2')), findsOneWidget);
    expect(find.text('Sponsored'), findsOneWidget);
  });

  testWidgets('loops forward from last logical ad to first', (tester) async {
    await tester.pumpWidget(subject());

    for (final expected in [
      ads[1].advertiserName,
      ads[2].advertiserName,
      ads[0].advertiserName,
    ]) {
      await swipe(tester, const Offset(-320, 0));
      expect(find.text(expected), findsOneWidget);
    }
    expect(
      tester.getSize(find.byKey(const Key('sponsored_ad_dot_0'))).width,
      22,
    );
  });

  testWidgets('loops backward from first logical ad to last', (tester) async {
    await tester.pumpWidget(subject());
    await swipe(tester, const Offset(320, 0));

    expect(find.text(ads[2].advertiserName), findsOneWidget);
    expect(
      tester.getSize(find.byKey(const Key('sponsored_ad_dot_2'))).width,
      22,
    );
  });

  testWidgets('supports ten consecutive manual transitions', (tester) async {
    await tester.pumpWidget(subject());
    final expected = [ads[1], ads[2], ads[0]];

    for (var index = 0; index < 10; index++) {
      await swipe(tester, const Offset(-320, 0));
      expect(find.text(expected[index % 3].advertiserName), findsOneWidget);
    }
  });

  testWidgets('auto-slide loops for multiple complete cycles', (tester) async {
    await tester.pumpWidget(subject(interval: const Duration(seconds: 1)));
    final expected = [ads[1], ads[2], ads[0]];

    for (var index = 0; index < 7; index++) {
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text(expected[index % 3].advertiserName), findsOneWidget);
    }
  });

  testWidgets('manual swipe restarts a single timer', (tester) async {
    await tester.pumpWidget(subject(interval: const Duration(seconds: 5)));
    await tester.pump(const Duration(seconds: 3));
    await swipe(tester, const Offset(-320, 0));

    await tester.pump(const Duration(milliseconds: 2200));
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text(ads[1].advertiserName), findsOneWidget);
  });

  testWidgets('single ad is stable without pagination', (tester) async {
    await tester.pumpWidget(
      subject(
        advertisements: [ads.first],
        interval: const Duration(seconds: 1),
      ),
    );
    await tester.pump(const Duration(seconds: 3));

    expect(find.text(ads.first.advertiserName), findsOneWidget);
    expect(find.byKey(const Key('sponsored_ad_dot_0')), findsNothing);
  });

  testWidgets('reduced motion disables automatic movement', (tester) async {
    await tester.pumpWidget(
      subject(interval: const Duration(seconds: 1), reduceMotion: true),
    );
    await tester.pump(const Duration(seconds: 3));

    expect(find.text(ads.first.advertiserName), findsOneWidget);
    await swipe(tester, const Offset(-320, 0));
    expect(find.text(ads[1].advertiserName), findsOneWidget);
  });

  testWidgets('missing artwork uses stable branded fallback at 320px', (
    tester,
  ) async {
    const missing = SponsoredAdvertisement(
      id: 'missing',
      advertiserName: 'Advertisement preview',
      accessibilityLabel: 'Advertisement preview',
      imageAsset: 'assets/images/advertisement_missing.png',
    );
    await tester.pumpWidget(
      subject(advertisements: const [missing], size: const Size(320, 568)),
    );
    await tester.pump();

    expect(
      find.byKey(const Key('sponsored_ad_fallback_missing')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'tap is safe without a destination and routes only when supplied',
    (tester) async {
      SponsoredAdvertisement? tapped;
      await tester.pumpWidget(subject(onTap: (ad) => tapped = ad));
      await tester.tap(find.byKey(const Key('sponsored_ad_one')));
      expect(tapped, isNull);

      final linked = SponsoredAdvertisement(
        id: 'linked',
        advertiserName: 'Linked advertisement',
        accessibilityLabel: 'Linked advertisement',
        destination: '/supported',
      );
      await tester.pumpWidget(
        subject(advertisements: [linked], onTap: (ad) => tapped = ad),
      );
      await tester.tap(find.byKey(const Key('sponsored_ad_linked')));
      expect(tapped?.id, 'linked');
    },
  );

  testWidgets('Hero and Sponsored carousel timers remain independent', (
    tester,
  ) async {
    const heroCampaigns = [
      HomeHeroCampaign(
        id: 'hero_one',
        title: 'Hero one',
        subtitle: 'First hero',
        label: 'Hero',
        ctaLabel: 'View',
        destination: '/hero-one',
      ),
      HomeHeroCampaign(
        id: 'hero_two',
        title: 'Hero two',
        subtitle: 'Second hero',
        label: 'Hero',
        ctaLabel: 'View',
        destination: '/hero-two',
      ),
    ];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: [
                HomeHeroCarousel(
                  campaigns: heroCampaigns,
                  sponsoredLabel: 'Sponsored',
                  autoSlideInterval: const Duration(seconds: 10),
                  onCampaignTap: (_) {},
                ),
                SponsoredAdsCarousel(
                  advertisements: ads,
                  sponsoredLabel: 'Sponsored',
                  autoSlideInterval: const Duration(seconds: 1),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Hero one'), findsOneWidget);
    expect(find.text(ads[1].advertiserName), findsOneWidget);
  });
}
