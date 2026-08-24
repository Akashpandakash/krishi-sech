import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:krishi_sech/core/localization/locale_controller.dart';
import 'package:krishi_sech/core/localization/locale_scope.dart';
import 'package:krishi_sech/features/profile/domain/entities/farm_profile.dart';
import 'package:krishi_sech/features/profile/domain/entities/user_profile.dart';
import 'package:krishi_sech/features/profile/domain/repositories/profile_repository.dart';
import 'package:krishi_sech/features/profile/presentation/controllers/profile_controller.dart';
import 'package:krishi_sech/features/profile/presentation/pages/profile_page.dart';
import 'package:krishi_sech/features/profile/presentation/profile_scope.dart';
import 'package:krishi_sech/l10n/generated/app_localizations.dart';

void main() {
  for (final languageCode in const ['en', 'bn', 'hi']) {
    testWidgets(
      '$languageCode profile and edit dialogs fit a small Android phone',
      (tester) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 1.15;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetViewInsets);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

        final profileController = ProfileController(_LongProfileRepository());
        final localeController = LocaleController.inMemory(
          locale: Locale(languageCode),
          hasSavedLocale: true,
        );
        addTearDown(profileController.dispose);
        addTearDown(localeController.dispose);
        await profileController.load();
        await tester.pumpWidget(
          _ProfileLayoutApp(
            profileController: profileController,
            localeController: localeController,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('profile_identity_card')), findsOneWidget);
        expect(find.byKey(const Key('profile_header_name')), findsOneWidget);
        expect(find.byKey(const Key('profile_mobile_value')), findsOneWidget);
        expect(find.byKey(const Key('profile_location_value')), findsOneWidget);
        expect(find.byKey(const Key('profile_photo_fallback')), findsOneWidget);
        expect(tester.takeException(), isNull);

        final personalTile = find.byKey(const Key('personal_details_tile'));
        await tester.scrollUntilVisible(
          personalTile,
          240,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(personalTile);
        await tester.pumpAndSettle();
        tester.view.viewInsets = const FakeViewPadding(bottom: 240);
        await tester.pumpAndSettle();
        final personalSave = find.byKey(const Key('personal_details_save'));
        await tester.ensureVisible(personalSave);
        expect(personalSave, findsOneWidget);
        expect(tester.takeException(), isNull);
        tester.view.viewInsets = FakeViewPadding.zero;
        await tester.tap(find.byKey(const Key('personal_details_cancel')));
        await tester.pumpAndSettle();

        final farmTile = find.byKey(const Key('farm_details_tile'));
        await tester.scrollUntilVisible(
          farmTile,
          180,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(farmTile);
        await tester.pumpAndSettle();
        tester.view.viewInsets = const FakeViewPadding(bottom: 240);
        await tester.pumpAndSettle();
        final farmSave = find.byKey(const Key('farm_details_save'));
        await tester.ensureVisible(farmSave);
        expect(farmSave, findsOneWidget);
        expect(tester.takeException(), isNull);
        tester.view.viewInsets = FakeViewPadding.zero;
        await tester.tap(find.byKey(const Key('farm_details_cancel')));
        await tester.pumpAndSettle();

        final logout = find.byKey(const Key('profile_logout_button'));
        await tester.scrollUntilVisible(
          logout,
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        final navigation = find.byKey(const Key('test_bottom_navigation'));
        expect(
          tester.getBottomRight(logout).dy,
          lessThanOrEqualTo(tester.getTopLeft(navigation).dy),
        );
        expect(find.byKey(const Key('farm_summary_card')), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('profile follows a replacement bootstrap controller', (
    tester,
  ) async {
    final firstRepository = _LongProfileRepository();
    final secondRepository = _LongProfileRepository();
    final firstController = ProfileController(firstRepository);
    final secondController = ProfileController(secondRepository);
    final localeController = LocaleController.inMemory(
      locale: const Locale('en'),
      hasSavedLocale: true,
    );
    addTearDown(secondController.dispose);
    addTearDown(localeController.dispose);
    await firstController.load();
    await secondController.load();

    await tester.pumpWidget(
      _ProfileLayoutApp(
        profileController: firstController,
        localeController: localeController,
      ),
    );
    await tester.pumpAndSettle();
    await tester.pumpWidget(
      _ProfileLayoutApp(
        profileController: secondController,
        localeController: localeController,
      ),
    );
    await tester.pumpAndSettle();
    firstController.dispose();

    final previousLoads = secondRepository.loadUserCalls;
    await tester.tap(find.byTooltip('Retry'));
    await tester.pumpAndSettle();

    expect(secondRepository.loadUserCalls, previousLoads + 1);
    expect(tester.takeException(), isNull);
  });
}

class _ProfileLayoutApp extends StatelessWidget {
  const _ProfileLayoutApp({
    required this.profileController,
    required this.localeController,
  });

  final ProfileController profileController;
  final LocaleController localeController;

  @override
  Widget build(BuildContext context) => ProfileScope(
    controller: profileController,
    child: LocaleScope(
      controller: localeController,
      child: MaterialApp(
        locale: localeController.locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Scaffold(
          body: const ProfilePage(),
          bottomNavigationBar: NavigationBar(
            key: const Key('test_bottom_navigation'),
            selectedIndex: 1,
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                label: 'Home',
              ),
              NavigationDestination(
                icon: Icon(Icons.person_outline),
                label: 'Profile',
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _LongProfileRepository implements ProfileRepository {
  int loadUserCalls = 0;
  int loadFarmCalls = 0;

  final user = const UserProfile(
    id: 'farmer-1',
    phone: '+919876543210',
    fullName: 'A Very Long Farmer Name That Must Remain Fully Readable',
    preferredLanguage: 'en',
    village: 'A Very Long Village Name Near the Eastern Irrigation Canal',
    district: 'A District With an Intentionally Long Administrative Name',
    state: 'A State With a Long Regional Name',
  );

  final farm = FarmProfile(
    farmName: 'A Very Long Multi Village Sustainable Family Farm Name',
    farmerType: 'Small and marginal farmer',
    totalLandArea: 2.75,
    landUnit: 'acre',
    soilType: 'Loamy alluvial soil',
    irrigationSource: 'Canal and drip irrigation',
    mainCrops: const ['Paddy', 'Wheat', 'Mustard', 'Vegetables'],
    coarseLocation: 'Long village, long district, long state',
    updatedAt: DateTime(2026, 8, 14),
  );

  @override
  Future<FarmProfile?> loadFarm() async {
    loadFarmCalls++;
    return farm;
  }

  @override
  Future<UserProfile?> loadUser() async {
    loadUserCalls++;
    return user;
  }

  @override
  Future<FarmProfile> saveFarm(FarmProfile profile) async => profile;

  @override
  Future<UserProfile> saveUser(UserProfile profile) async => profile;
}
