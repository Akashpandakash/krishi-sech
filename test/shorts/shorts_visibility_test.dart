import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:krishi_sech/app/app.dart';
import 'package:krishi_sech/app/router/app_router.dart';
import 'package:krishi_sech/app/router/app_routes.dart';
import 'package:krishi_sech/core/config/app_environment.dart';
import 'package:krishi_sech/core/localization/app_localization_config.dart';
import 'package:krishi_sech/core/localization/locale_controller.dart';
import 'package:krishi_sech/features/shorts/presentation/pages/shorts_page.dart';
import 'package:krishi_sech/l10n/generated/app_localizations.dart';

void main() {
  test('Shorts preview is restricted to development debug builds', () {
    expect(
      AppEnvironment.shortsPreviewFor(
        environment: 'development',
        debug: true,
        profile: false,
        release: false,
      ),
      isTrue,
    );

    for (final build in [
      (environment: 'staging', debug: true, profile: false, release: false),
      (environment: 'production', debug: true, profile: false, release: false),
      (environment: 'development', debug: false, profile: true, release: false),
      (environment: 'development', debug: false, profile: false, release: true),
    ]) {
      expect(
        AppEnvironment.shortsPreviewFor(
          environment: build.environment,
          debug: build.debug,
          profile: build.profile,
          release: build.release,
        ),
        isFalse,
      );
    }
  });

  testWidgets('Shorts route follows the current environment guard', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizationConfig.delegates,
        initialRoute: AppRoutes.shorts,
        onGenerateRoute: AppRouter.onGenerateRoute,
      ),
    );
    await tester.pumpAndSettle();

    if (AppEnvironment.shortsPreviewEnabled) {
      expect(find.byType(ShortsPage), findsOneWidget);
      expect(find.text('Shorts'), findsOneWidget);
    } else {
      expect(find.byType(ShortsPage), findsNothing);
      expect(find.text('Page not found'), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('normal Home, menu, Profile, and five tabs expose no Shorts', (
    tester,
  ) async {
    final localeController = LocaleController.inMemory(
      locale: const Locale('en'),
      hasSavedLocale: true,
    );
    addTearDown(localeController.dispose);
    await tester.pumpWidget(KrishiSechApp(localeController: localeController));
    await tester.pump();
    AppRouter.navigatorKey.currentState!.pushNamedAndRemoveUntil(
      AppRoutes.home,
      (_) => false,
    );
    await tester.pumpAndSettle();

    expect(find.byType(NavigationDestination), findsNWidgets(5));
    final navigation = find.byType(NavigationBar);
    for (final label in const [
      'Home',
      'My Crops',
      'AI Assistant',
      'Market',
      'Profile',
    ]) {
      expect(
        find.descendant(of: navigation, matching: find.text(label)),
        findsOneWidget,
      );
    }
    expect(find.text('Shorts'), findsNothing);

    await tester.tap(find.byKey(const Key('home_menu_button')));
    await tester.pumpAndSettle();
    expect(find.text('Shorts'), findsNothing);
    await tester.tapAt(const Offset(8, 8));
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(of: navigation, matching: find.text('Profile')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Shorts'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
