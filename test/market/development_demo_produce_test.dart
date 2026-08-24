import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:krishi_sech/app/router/app_router.dart';
import 'package:krishi_sech/core/config/app_environment.dart';
import 'package:krishi_sech/features/location/presentation/controllers/location_controller.dart';
import 'package:krishi_sech/features/location/presentation/location_scope.dart';
import 'package:krishi_sech/features/login/data/repositories/in_memory_auth_repository.dart';
import 'package:krishi_sech/features/login/domain/entities/auth_session.dart';
import 'package:krishi_sech/features/login/presentation/auth_scope.dart';
import 'package:krishi_sech/features/login/presentation/controllers/auth_controller.dart';
import 'package:krishi_sech/features/market/data/demo/development_demo_produce_listing.dart';
import 'package:krishi_sech/features/market/presentation/pages/market_page.dart';
import 'package:krishi_sech/l10n/generated/app_localizations.dart';

void main() {
  test('demo produce policy requires both development demo and demo user', () {
    const realUser = AuthUser(
      id: 'real-user',
      phone: '+919876543210',
      preferredLanguage: 'en',
      isActive: true,
    );
    const demoUser = AuthUser(
      id: 'demo-user',
      phone: '+919999999999',
      preferredLanguage: 'en',
      isActive: true,
    );

    expect(
      shouldExposeDevelopmentDemoProduce(
        developmentDemoEnabled: true,
        user: demoUser,
      ),
      isTrue,
    );
    expect(
      shouldExposeDevelopmentDemoProduce(
        developmentDemoEnabled: false,
        user: demoUser,
      ),
      isFalse,
    );
    expect(
      shouldExposeDevelopmentDemoProduce(
        developmentDemoEnabled: true,
        user: realUser,
      ),
      isFalse,
    );
  });

  test('production never exposes the development live listing fixture', () {
    const demoUser = AuthUser(
      id: 'demo-user',
      phone: '+919999999999',
      preferredLanguage: 'en',
      isActive: true,
    );

    final productionDemoEnabled = AppEnvironment.developmentDemoLoginFor(
      requested: true,
      debug: false,
      profile: false,
      release: true,
      environment: 'production',
    );

    expect(productionDemoEnabled, isFalse);
    expect(
      shouldExposeDevelopmentDemoProduce(
        developmentDemoEnabled: productionDemoEnabled,
        user: demoUser,
      ),
      isFalse,
    );
  });

  testWidgets('development demo session exposes one live buyer listing', (
    tester,
  ) async {
    final auth = AuthController(
      InMemoryAuthRepository(),
      developmentDemoRepository: InMemoryAuthRepository(),
    );
    await auth.createDevelopmentDemoSession();
    addTearDown(auth.dispose);

    await tester.pumpWidget(
      MaterialApp(
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        onGenerateRoute: AppRouter.onGenerateRoute,
        home: AuthScope(
          controller: auth,
          child: LocationScope(
            controller: LocationController.inMemory(),
            child: const Scaffold(body: MarketPage()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(AppEnvironment.developmentDemoLoginEnabled, isTrue);
    await tester.tap(find.byKey(const Key('market_shop_tab')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('farmer_produce_development-demo-live-mustard')),
      findsOneWidget,
    );
    expect(find.text('Mustard'), findsOneWidget);
    expect(find.text('₹6450 / quintal'), findsOneWidget);

    await tester.tap(
      find.byKey(const Key('farmer_produce_development-demo-live-mustard')),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('farmer_produce_details')), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('send_purchase_request')));
    expect(find.byKey(const Key('send_purchase_request')), findsOneWidget);
  });
}
