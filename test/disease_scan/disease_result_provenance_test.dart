import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:krishi_sech/core/localization/app_language.dart';
import 'package:krishi_sech/core/localization/app_localization_config.dart';
import 'package:krishi_sech/features/disease_scan/domain/models/disease_scan_result.dart';
import 'package:krishi_sech/features/disease_scan/presentation/pages/disease_result_page.dart';

void main() {
  testWidgets('genuine demo provenance shows Demo Result', (tester) async {
    await tester.pumpWidget(
      _app(_arguments(provenance: DiseaseResultProvenance.demo)),
    );

    expect(find.byKey(const Key('disease_demo_result_badge')), findsOneWidget);
    expect(find.textContaining('Demo result'), findsOneWidget);
  });

  testWidgets('normal non-demo provenance hides Demo Result', (tester) async {
    await tester.pumpWidget(
      _app(_arguments(provenance: DiseaseResultProvenance.nonDemo)),
    );

    expect(find.byKey(const Key('disease_demo_result_badge')), findsNothing);
    expect(find.textContaining('Demo result'), findsNothing);
  });

  testWidgets('unknown provenance hides Demo Result', (tester) async {
    await tester.pumpWidget(_app(_arguments()));

    expect(find.byKey(const Key('disease_demo_result_badge')), findsNothing);
    expect(find.textContaining('Demo result'), findsNothing);
  });

  testWidgets('existing disease result content remains unchanged', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(_arguments(provenance: DiseaseResultProvenance.nonDemo)),
    );

    expect(find.text('Leaf spot risk'), findsOneWidget);
    expect(find.text('Confidence: 78%'), findsOneWidget);
    expect(find.text('Mustard • medium'), findsOneWidget);
    expect(find.text('• Brown spots'), findsOneWidget);
    expect(find.text('• Monitor leaves'), findsOneWidget);
  });

  for (final locale in const [Locale('en'), Locale('bn'), Locale('hi')]) {
    testWidgets('${locale.languageCode} result fits 320x568', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        _app(
          _arguments(provenance: DiseaseResultProvenance.demo),
          locale: locale,
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(SingleChildScrollView), findsOneWidget);
    });
  }
}

Widget _app(
  DiseaseResultArguments arguments, {
  Locale locale = const Locale('en'),
}) => MaterialApp(
  locale: locale,
  supportedLocales: AppLanguageCatalog.languages.map(
    (language) => language.locale,
  ),
  localizationsDelegates: AppLocalizationConfig.delegates,
  home: DiseaseResultPage(arguments: arguments),
);

DiseaseResultArguments _arguments({
  DiseaseResultProvenance provenance = DiseaseResultProvenance.unknown,
}) => DiseaseResultArguments(
  imagePath: '/missing-image.jpg',
  provenance: provenance,
  isLowConfidence: false,
  result: DiseaseScanResult(
    scanId: 'scan-1',
    cropName: 'Mustard',
    possibleDisease: 'Leaf spot risk',
    confidence: 0.78,
    severity: 'medium',
    visibleSymptoms: const ['Brown spots'],
    recommendedActions: const ['Monitor leaves'],
    needsExpertReview: true,
    followUpQuestions: const ['Are new leaves affected?'],
    treatment: const ['Keep leaves dry'],
    medicine: const [],
    organicAlternative: const [],
    prevention: const ['Inspect leaves daily'],
    createdAt: DateTime(2026, 8, 22),
  ),
);
