import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:krishi_sech/app/router/app_router.dart';
import 'package:krishi_sech/features/disease_scan/data/datasources/local_disease_diagnosis_store.dart';
import 'package:krishi_sech/features/my_crop/domain/entities/crop.dart';
import 'package:krishi_sech/features/smart_dashboard/data/datasources/remote_smart_recommendation_data_source.dart';
import 'package:krishi_sech/features/smart_dashboard/data/datasources/smart_recommendation_cache.dart';
import 'package:krishi_sech/features/smart_dashboard/data/repositories/smart_recommendation_repository.dart';
import 'package:krishi_sech/features/smart_dashboard/domain/entities/smart_recommendation_snapshot.dart';
import 'package:krishi_sech/features/smart_dashboard/presentation/controllers/smart_recommendation_controller.dart';
import 'package:krishi_sech/features/smart_dashboard/presentation/pages/smart_recommendation_detail_page.dart';
import 'package:krishi_sech/features/smart_dashboard/presentation/widgets/smart_farming_dashboard.dart';
import 'package:krishi_sech/features/weather/domain/entities/current_weather.dart';
import 'package:krishi_sech/l10n/generated/app_localizations.dart';

void main() {
  testWidgets('irrigation card opens its populated recommendation details', (
    tester,
  ) async {
    final controller = SmartRecommendationController(_TestRepository(_data))
      ..snapshot = _data;
    await tester.pumpWidget(_dashboardApp(controller));

    await tester.tap(find.byKey(const Key('smart_irrigation_card')));
    await tester.pumpAndSettle();

    expect(find.text('Recommendation Details'), findsOneWidget);
    expect(find.text('Irrigation Recommendation'), findsOneWidget);
    expect(find.text('Irrigate with 320 L/acre'), findsOneWidget);
    expect(find.text('Drip'), findsOneWidget);
  });

  testWidgets('fertilizer details render only existing model values', (
    tester,
  ) async {
    await tester.pumpWidget(
      _detailApp(SmartRecommendationDetailType.fertilizer),
    );
    await tester.pumpAndSettle();

    expect(find.text('Fertilizer Recommendation'), findsOneWidget);
    expect(find.text('Urea'), findsOneWidget);
    expect(find.text('20 kg/acre'), findsOneWidget);
    expect(find.text('82%'), findsOneWidget);
  });

  testWidgets('disease risk remains a risk indicator, not a diagnosis', (
    tester,
  ) async {
    await tester.pumpWidget(
      _detailApp(
        SmartRecommendationDetailType.diseaseRisk,
        diseaseSeverity: 'high',
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('High risk'), findsWidgets);
    expect(
      find.textContaining('not a confirmed disease diagnosis'),
      findsOneWidget,
    );
  });

  testWidgets('unavailable recommendation uses a truthful empty state', (
    tester,
  ) async {
    await tester.pumpWidget(
      _detailApp(
        SmartRecommendationDetailType.irrigation,
        snapshot: const SmartRecommendationSnapshot(),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const Key('smart_recommendation_unavailable')),
      findsOneWidget,
    );
    expect(find.text('Data unavailable'), findsWidgets);
  });

  testWidgets('unavailable dashboard card preserves its retry behavior', (
    tester,
  ) async {
    final repository = _TestRepository(const SmartRecommendationSnapshot());
    final controller = SmartRecommendationController(repository)
      ..snapshot = const SmartRecommendationSnapshot();
    await tester.pumpWidget(_dashboardApp(controller));

    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('smart_irrigation_card')),
        matching: find.text('Retry'),
      ),
    );
    await tester.pumpAndSettle();

    expect(repository.calls, 1);
    expect(find.text('Recommendation Details'), findsNothing);
  });

  for (final layoutCase in const [
    (Locale('en'), Size(360, 800)),
    (Locale('bn'), Size(360, 800)),
    (Locale('hi'), Size(360, 800)),
    (Locale('en'), Size(320, 568)),
    (Locale('bn'), Size(320, 568)),
    (Locale('hi'), Size(320, 568)),
  ]) {
    testWidgets('${layoutCase.$1.languageCode} Home recommendations fit '
        '${layoutCase.$2.width.toInt()}px cards', (tester) async {
      tester.view.physicalSize = layoutCase.$2;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final controller = SmartRecommendationController(_TestRepository(_data))
        ..snapshot = _data;

      await tester.pumpWidget(_dashboardApp(controller, locale: layoutCase.$1));
      await tester.pumpAndSettle();

      for (final cardKey in const [
        'smart_irrigation_card',
        'smart_fertilizer_card',
        'smart_tasks_card',
        'smart_disease_card',
      ]) {
        expect(find.byKey(Key(cardKey)), findsOneWidget);
      }
      final l10n = AppLocalizations.of(
        tester.element(find.byType(SmartFarmingDashboard)),
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('smart_irrigation_card')),
          matching: find.text(l10n.smartReady),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('English recommendation titles wrap without ellipsis', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final controller = SmartRecommendationController(_TestRepository(_data))
      ..snapshot = _data;

    await tester.pumpWidget(_dashboardApp(controller));
    await tester.pumpAndSettle();

    for (final title in const [
      'Irrigation Recommendation',
      'Fertilizer Recommendation',
      "Today's Crop Tasks",
      'Disease Risk',
    ]) {
      final text = tester.widget<Text>(find.text(title));
      expect(text.maxLines, 2);
      expect(text.overflow, isNull);
    }
    expect(find.text('Ready'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  for (final locale in const [Locale('bn'), Locale('hi')]) {
    testWidgets('${locale.languageCode} detail fits a 320x568 screen', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        _detailApp(SmartRecommendationDetailType.irrigation, locale: locale),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(SingleChildScrollView), findsOneWidget);
    });
  }

  testWidgets('detail reuses the shared crop asset mapping', (tester) async {
    await tester.pumpWidget(
      _detailApp(SmartRecommendationDetailType.irrigation),
    );
    await tester.pumpAndSettle();

    final image = tester.widget<Image>(find.byType(Image).first);
    expect(
      (image.image as AssetImage).assetName,
      'assets/images/crops/crop_paddy_3d.png',
    );
  });
}

final _data = SmartRecommendationSnapshot(
  irrigation: IrrigationSummary(
    required: true,
    quantityLiters: 320,
    method: 'Drip',
    nextDate: DateTime(2026, 8, 24),
    confidence: 0.86,
  ),
  fertilizer: FertilizerSummary(
    name: 'Urea',
    quantity: '20 kg/acre',
    nextDate: DateTime(2026, 8, 26),
    confidence: 0.82,
  ),
  diseaseSeverity: 'medium',
);

final _crop = Crop(
  id: 'crop-1',
  kind: CropKind.paddy,
  variety: 'Swarna',
  sowingDate: DateTime(2026, 7, 1),
  landArea: 1,
  landAreaUnit: LandAreaUnit.acre,
  growthStage: GrowthStage.vegetative,
  irrigationType: IrrigationType.drip,
);

const _weather = CurrentWeather(
  temperatureCelsius: 29,
  weatherCode: 2,
  humidityPercent: 78,
  windSpeedKmh: 8,
  rainProbabilityPercent: 35,
);

Widget _dashboardApp(
  SmartRecommendationController controller, {
  Locale locale = const Locale('en'),
}) => MaterialApp(
  locale: locale,
  localizationsDelegates: _delegates,
  supportedLocales: AppLocalizations.supportedLocales,
  onGenerateRoute: AppRouter.onGenerateRoute,
  home: Scaffold(
    body: SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18),
        child: SmartFarmingDashboard(
          controller: controller,
          weather: _weather,
          tasks: const [],
          currentCrop: _crop,
        ),
      ),
    ),
  ),
);

Widget _detailApp(
  SmartRecommendationDetailType type, {
  SmartRecommendationSnapshot? snapshot,
  String diseaseSeverity = 'medium',
  Locale locale = const Locale('en'),
}) => MaterialApp(
  locale: locale,
  localizationsDelegates: _delegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: SmartRecommendationDetailPage(
    arguments: SmartRecommendationDetailArguments(
      type: type,
      snapshot: snapshot ?? _data,
      diseaseSeverity: diseaseSeverity,
      crop: _crop,
      weather: _weather,
    ),
  ),
);

const _delegates = [
  AppLocalizations.delegate,
  GlobalMaterialLocalizations.delegate,
  GlobalWidgetsLocalizations.delegate,
  GlobalCupertinoLocalizations.delegate,
];

class _TestRepository extends SmartRecommendationRepository {
  _TestRepository(this.value)
    : super(_remote, SmartRecommendationCache(), LocalDiseaseDiagnosisStore());

  final SmartRecommendationSnapshot value;
  int calls = 0;

  @override
  Future<SmartRecommendationSnapshot> load(String language) async {
    calls++;
    return value;
  }
}

final _remote = RemoteSmartRecommendationDataSource(
  baseUrl: 'http://unused.test',
  accessTokenProvider: ({bool forceRefresh = false}) async => null,
);
