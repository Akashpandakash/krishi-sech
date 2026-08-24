import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:krishi_sech/features/home/presentation/widgets/home_hero_carousel.dart';

void main() {
  const first = HomeHeroCampaign(
    id: 'first',
    title: 'Better Farming, Better Future',
    subtitle: 'Everything you need for a successful harvest.',
    label: 'Farm guidance',
    ctaLabel: 'Explore Now',
    destination: '/first',
    priority: 20,
  );
  const second = HomeHeroCampaign(
    id: 'second',
    title: 'Farm with the Weather',
    subtitle: 'Check the weather before heading to the field.',
    label: 'Weather',
    ctaLabel: 'View Weather',
    destination: '/second',
    priority: 10,
  );
  const third = HomeHeroCampaign(
    id: 'third',
    title: 'Keep Every Crop on Track',
    subtitle: 'See crop stages and upcoming tasks in one place.',
    label: 'My Crops',
    ctaLabel: 'View Crops',
    destination: '/third',
  );

  Widget subject({
    List<HomeHeroCampaign> campaigns = const [first, second],
    Duration interval = const Duration(seconds: 5),
    ValueChanged<HomeHeroCampaign>? onTap,
    Size size = const Size(360, 800),
  }) {
    return MediaQuery(
      data: MediaQueryData(size: size),
      child: MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: HomeHeroCarousel(
              campaigns: campaigns,
              sponsoredLabel: 'Sponsored',
              autoSlideInterval: interval,
              onCampaignTap: onTap ?? (_) {},
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('shows active campaigns in priority order with page dots', (
    tester,
  ) async {
    await tester.pumpWidget(subject());

    expect(find.text(first.title), findsOneWidget);
    expect(find.byKey(const Key('home_hero_dot_0')), findsOneWidget);
    expect(find.byKey(const Key('home_hero_dot_1')), findsOneWidget);
  });

  testWidgets('manual swipe changes campaign', (tester) async {
    await tester.pumpWidget(subject(interval: const Duration(seconds: 10)));

    await tester.drag(
      find.byKey(const Key('home_hero_carousel')),
      const Offset(-320, 0),
    );
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text(second.title), findsOneWidget);
  });

  testWidgets('auto slide advances to the next campaign', (tester) async {
    await tester.pumpWidget(subject(interval: const Duration(seconds: 1)));

    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text(second.title), findsOneWidget);
  });

  testWidgets('last logical page loops smoothly to first', (tester) async {
    await tester.pumpWidget(
      subject(
        campaigns: const [first, second, third],
        interval: const Duration(hours: 1),
      ),
    );

    for (final expected in [second.title, third.title, first.title]) {
      await tester.fling(
        find.byKey(const Key('home_hero_carousel')),
        const Offset(-320, 0),
        1200,
      );
      await tester.pumpAndSettle();
      expect(find.text(expected), findsOneWidget);
    }

    expect(tester.getSize(find.byKey(const Key('home_hero_dot_0'))).width, 26);
    expect(tester.getSize(find.byKey(const Key('home_hero_dot_1'))).width, 13);
    expect(tester.getSize(find.byKey(const Key('home_hero_dot_2'))).width, 13);
  });

  testWidgets('first logical page loops backward to last', (tester) async {
    await tester.pumpWidget(
      subject(
        campaigns: const [first, second, third],
        interval: const Duration(hours: 1),
      ),
    );

    await tester.fling(
      find.byKey(const Key('home_hero_carousel')),
      const Offset(320, 0),
      1200,
    );
    await tester.pumpAndSettle();

    expect(find.text(third.title), findsOneWidget);
    expect(tester.getSize(find.byKey(const Key('home_hero_dot_2'))).width, 26);
  });

  testWidgets('supports ten repeated forward transitions', (tester) async {
    await tester.pumpWidget(
      subject(
        campaigns: const [first, second, third],
        interval: const Duration(hours: 1),
      ),
    );
    final expected = [second.title, third.title, first.title];

    for (var index = 0; index < 10; index++) {
      await tester.fling(
        find.byKey(const Key('home_hero_carousel')),
        const Offset(-320, 0),
        1200,
      );
      await tester.pumpAndSettle();
      expect(find.text(expected[index % expected.length]), findsOneWidget);
    }
  });

  testWidgets('auto slide loops through several complete cycles', (
    tester,
  ) async {
    await tester.pumpWidget(
      subject(
        campaigns: const [first, second, third],
        interval: const Duration(seconds: 1),
      ),
    );
    final expected = [second.title, third.title, first.title];

    for (var index = 0; index < 7; index++) {
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text(expected[index % expected.length]), findsOneWidget);
    }
  });

  testWidgets('manual swipe cancels and restarts one auto-slide timer', (
    tester,
  ) async {
    await tester.pumpWidget(subject(interval: const Duration(seconds: 5)));
    await tester.pump(const Duration(seconds: 3));

    await tester.fling(
      find.byKey(const Key('home_hero_carousel')),
      const Offset(-320, 0),
      1200,
    );
    await tester.pumpAndSettle();
    expect(find.text(second.title), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 2200));
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text(second.title), findsOneWidget);
  });

  testWidgets('single banner remains stable without pagination or movement', (
    tester,
  ) async {
    await tester.pumpWidget(
      subject(campaigns: const [first], interval: const Duration(seconds: 1)),
    );

    await tester.drag(
      find.byKey(const Key('home_hero_carousel')),
      const Offset(-320, 0),
    );
    await tester.pump(const Duration(seconds: 3));

    expect(find.text(first.title), findsOneWidget);
    expect(find.byKey(const Key('home_hero_dot_0')), findsNothing);
  });

  testWidgets('CTA invokes the selected campaign once', (tester) async {
    HomeHeroCampaign? tapped;
    await tester.pumpWidget(subject(onTap: (campaign) => tapped = campaign));

    await tester.tap(find.byKey(const Key('home_hero_first')));
    await tester.pump();
    expect(tapped?.id, 'first');
  });

  testWidgets('sponsored label only appears for sponsored campaigns', (
    tester,
  ) async {
    const sponsored = HomeHeroCampaign(
      id: 'sponsored',
      title: 'Partner campaign',
      subtitle: 'Commercial content',
      label: 'Offer',
      ctaLabel: 'Learn More',
      destination: '/partner',
      sponsored: true,
    );
    await tester.pumpWidget(subject(campaigns: const [first, sponsored]));
    expect(find.text('Sponsored'), findsNothing);

    await tester.drag(
      find.byKey(const Key('home_hero_carousel')),
      const Offset(-320, 0),
    );
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Sponsored'), findsOneWidget);
  });

  testWidgets('missing image uses safe fallback without overflow', (
    tester,
  ) async {
    const missingImage = HomeHeroCampaign(
      id: 'missing',
      title: 'ফসলের কাজ সহজে সামলান',
      subtitle: 'ফসলের পর্যায় ও পরবর্তী কাজ এক জায়গায় দেখুন।',
      label: 'আমার ফসল',
      ctaLabel: 'সব দেখুন',
      destination: '/missing',
      imageAsset: 'assets/images/does_not_exist.png',
    );
    await tester.pumpWidget(
      subject(campaigns: const [missingImage], size: const Size(320, 568)),
    );
    await tester.pump();

    expect(find.byKey(const Key('home_hero_fallback_missing')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
