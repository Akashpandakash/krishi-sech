import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:krishi_sech/core/localization/app_language.dart';
import 'package:krishi_sech/core/localization/app_localization_config.dart';
import 'package:krishi_sech/features/location/domain/entities/farm_location.dart';
import 'package:krishi_sech/features/location/presentation/controllers/location_controller.dart';
import 'package:krishi_sech/features/location/presentation/location_scope.dart';
import 'package:krishi_sech/features/seasonal_advice/domain/entities/seasonal_advice.dart';
import 'package:krishi_sech/features/seasonal_advice/presentation/controllers/seasonal_advice_controller.dart';
import 'package:krishi_sech/features/seasonal_advice/presentation/pages/seasonal_advice_details_page.dart';
import 'package:krishi_sech/features/seasonal_advice/presentation/seasonal_advice_scope.dart';
import 'package:krishi_sech/features/weather/domain/entities/current_weather.dart';
import 'package:krishi_sech/features/weather/presentation/controllers/weather_controller.dart';
import 'package:krishi_sech/features/weather/presentation/weather_scope.dart';

void main() {
  testWidgets('presents existing advice, context, reason, and action', (
    tester,
  ) async {
    final harness = _AdviceHarness.loaded();
    addTearDown(harness.dispose);
    await tester.pumpWidget(harness.app());

    expect(find.byKey(const Key('seasonal_advice_summary')), findsOneWidget);
    expect(find.byKey(const Key('seasonal_advice_context')), findsOneWidget);
    expect(find.byKey(const Key('seasonal_advice_action')), findsOneWidget);
    expect(find.byKey(const Key('seasonal_advice_reason')), findsOneWidget);
    expect(find.byKey(const Key('seasonal_advice_warning')), findsOneWidget);
    expect(find.text('Rain expected today'), findsOneWidget);
    expect(
      find.text('Rain is expected today. Avoid irrigation.'),
      findsOneWidget,
    );
    expect(find.textContaining('Hooghly'), findsOneWidget);
    expect(find.textContaining('29°C'), findsOneWidget);
    expect(find.textContaining('High'), findsWidgets);
  });

  testWidgets('missing context uses truthful unavailable state and retry', (
    tester,
  ) async {
    final harness = _AdviceHarness.empty();
    addTearDown(harness.dispose);
    await tester.pumpWidget(harness.app());

    expect(
      find.byKey(const Key('seasonal_advice_unavailable')),
      findsOneWidget,
    );
    expect(find.text('Select a location for seasonal advice'), findsOneWidget);
    expect(find.byKey(const Key('seasonal_advice_retry')), findsOneWidget);
    expect(find.byKey(const Key('seasonal_advice_summary')), findsNothing);
  });

  for (final locale in const [Locale('en'), Locale('bn'), Locale('hi')]) {
    testWidgets('${locale.languageCode} advice safely fits 320x568', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final harness = _AdviceHarness.loaded();
      addTearDown(harness.dispose);
      await tester.pumpWidget(harness.app(locale: locale));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(
        find.byKey(const Key('seasonal_advice_details_scroll')),
        findsOneWidget,
      );
      await tester.scrollUntilVisible(
        find.byKey(const Key('seasonal_advice_refresh')),
        240,
      );
      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('seasonal_advice_refresh')), findsOneWidget);
    });
  }
}

class _AdviceHarness {
  _AdviceHarness({
    required this.location,
    required this.weather,
    required this.advice,
  });

  factory _AdviceHarness.loaded() => _AdviceHarness(
    location: LocationController.inMemory(
      location: const FarmLocation(
        city: 'Chinsurah',
        district: 'Hooghly',
        state: 'West Bengal',
      ),
    ),
    weather: WeatherController.inMemory(
      weather: const CurrentWeather(
        temperatureCelsius: 29,
        weatherCode: 61,
        humidityPercent: 82,
        windSpeedKmh: 14,
        rainProbabilityPercent: 75,
      ),
    ),
    advice: SeasonalAdviceController.inMemory(
      advice: SeasonalAdvice(
        type: SeasonalAdviceType.rain,
        warningLevel: AdviceWarningLevel.high,
        updatedAt: DateTime(2026, 8, 23, 8, 30),
      ),
    ),
  );

  factory _AdviceHarness.empty() => _AdviceHarness(
    location: LocationController.inMemory(),
    weather: WeatherController.inMemory(),
    advice: SeasonalAdviceController.inMemory(),
  );

  final LocationController location;
  final WeatherController weather;
  final SeasonalAdviceController advice;

  Widget app({Locale locale = const Locale('en')}) => MaterialApp(
    locale: locale,
    supportedLocales: AppLanguageCatalog.languages.map(
      (language) => language.locale,
    ),
    localizationsDelegates: AppLocalizationConfig.delegates,
    home: LocationScope(
      controller: location,
      child: WeatherScope(
        controller: weather,
        child: SeasonalAdviceScope(
          controller: advice,
          child: const SeasonalAdviceDetailsPage(),
        ),
      ),
    ),
  );

  void dispose() {
    advice.dispose();
    weather.dispose();
    location.dispose();
  }
}
