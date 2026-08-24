import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:krishi_sech/app/router/app_router.dart';
import 'package:krishi_sech/core/localization/app_localization_config.dart';
import 'package:krishi_sech/core/localization/app_language.dart';
import 'package:krishi_sech/features/disease_scan/domain/models/disease_scan_result.dart';
import 'package:krishi_sech/features/disease_scan/presentation/expert_support/expert_support_models.dart';
import 'package:krishi_sech/features/disease_scan/presentation/pages/disease_result_page.dart';
import 'package:krishi_sech/features/disease_scan/presentation/pages/expert_support_page.dart';

void main() {
  testWidgets('disease result opens expert support with existing context', (
    tester,
  ) async {
    await tester.pumpWidget(_app(DiseaseResultPage(arguments: _resultArgs)));

    await tester.scrollUntilVisible(
      find.byKey(const Key('consult_disease_expert')),
      240,
    );
    await tester.tap(find.byKey(const Key('consult_disease_expert')));
    await tester.pumpAndSettle();

    expect(find.text('Expert Support'), findsOneWidget);
    expect(find.byKey(const Key('expert_support_crop')), findsOneWidget);
    expect(find.text('Mustard'), findsOneWidget);
    expect(find.byKey(const Key('expert_support_issue')), findsOneWidget);
    expect(find.text('Leaf spot risk'), findsOneWidget);
    expect(find.text('Coming soon'), findsNWidgets(3));
  });

  testWidgets('missing context stays truthful and can prepare a request', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(const ExpertSupportPage(arguments: ExpertSupportContext())),
    );

    expect(
      find.textContaining('Crop scan details are not available'),
      findsOneWidget,
    );
    await _tapVisible(tester, find.byKey(const Key('prepare_support_request')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('expert_problem_description')), findsOneWidget);
  });

  testWidgets(
    'request validates, selects language, and opens review-only state',
    (tester) async {
      await tester.pumpWidget(
        _app(
          const ExpertSupportPage(
            arguments: ExpertSupportContext(
              cropName: 'Mustard',
              issue: 'Leaf spot risk',
              severity: 'medium',
            ),
          ),
        ),
      );
      await _tapVisible(
        tester,
        find.byKey(const Key('prepare_support_request')),
      );
      await tester.pumpAndSettle();

      await _tapVisible(
        tester,
        find.byKey(const Key('review_support_request')),
      );
      await tester.pump();
      expect(find.text('Please describe the crop problem.'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('expert_problem_description')),
        'Brown spots are spreading on the lower leaves.',
      );
      await tester.tap(find.text('Hindi'));
      await _tapVisible(
        tester,
        find.byKey(const Key('review_support_request')),
      );

      expect(find.text('Review Support Request'), findsOneWidget);
      expect(
        find.text('Brown spots are spreading on the lower leaves.'),
        findsOneWidget,
      );
      expect(find.text('Hindi'), findsOneWidget);
      final button = tester.widget<FilledButton>(
        find.byKey(const Key('support_setup_required')),
      );
      expect(button.onPressed, isNull);
      expect(
        find.textContaining('No request will be submitted'),
        findsOneWidget,
      );
    },
  );

  testWidgets('optional photo chooser can be cancelled safely', (tester) async {
    await tester.pumpWidget(
      _app(
        const ExpertSupportPage(
          arguments: ExpertSupportContext(cropName: 'Mustard'),
        ),
      ),
    );
    await _tapVisible(tester, find.byKey(const Key('prepare_support_request')));
    await tester.pumpAndSettle();
    await _tapVisible(tester, find.byKey(const Key('expert_add_photo')));
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('expert_optional_photo')), findsNothing);
  });

  for (final locale in const [Locale('bn'), Locale('hi')]) {
    testWidgets('${locale.languageCode} support flow fits 320x568', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        _app(
          const ExpertSupportPage(
            arguments: ExpertSupportContext(
              cropName: 'Mustard',
              issue: 'Leaf spot risk',
              severity: 'medium',
            ),
          ),
          locale: locale,
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(SingleChildScrollView), findsOneWidget);
    });
  }

  testWidgets('back navigation returns through each support step', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const ExpertSupportPage(
          arguments: ExpertSupportContext(cropName: 'Mustard'),
        ),
      ),
    );
    await _tapVisible(tester, find.byKey(const Key('prepare_support_request')));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Expert Support'), findsOneWidget);
  });
}

Widget _app(Widget home, {Locale locale = const Locale('en')}) => MaterialApp(
  locale: locale,
  supportedLocales: AppLanguageCatalog.languages.map((item) => item.locale),
  localizationsDelegates: AppLocalizationConfig.delegates,
  onGenerateRoute: AppRouter.onGenerateRoute,
  home: home,
);

final _resultArgs = DiseaseResultArguments(
  imagePath: '/missing-image.jpg',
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
    followUpQuestions: const [],
    treatment: const [],
    medicine: const [],
    organicAlternative: const [],
    prevention: const [],
    createdAt: DateTime(2026, 8, 22),
  ),
);

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}
