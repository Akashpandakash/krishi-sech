import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:krishi_sech/app/router/app_router.dart';
import 'package:krishi_sech/core/localization/app_language.dart';
import 'package:krishi_sech/core/localization/app_localization_config.dart';
import 'package:krishi_sech/features/disease_scan/domain/entities/disease_scan_failure.dart';
import 'package:krishi_sech/features/disease_scan/domain/entities/disease_scan_state.dart';
import 'package:krishi_sech/features/disease_scan/domain/models/disease_scan_request.dart';
import 'package:krishi_sech/features/disease_scan/domain/models/disease_scan_result.dart';
import 'package:krishi_sech/features/disease_scan/domain/repositories/disease_scan_repository.dart';
import 'package:krishi_sech/features/disease_scan/presentation/controllers/disease_scan_controller.dart';
import 'package:krishi_sech/features/disease_scan/presentation/pages/disease_processing_page.dart';
import 'package:krishi_sech/features/disease_scan/presentation/pages/disease_scan_page.dart';
import 'package:krishi_sech/features/location/presentation/controllers/location_controller.dart';
import 'package:krishi_sech/features/location/presentation/location_scope.dart';
import 'package:krishi_sech/features/weather/presentation/controllers/weather_controller.dart';
import 'package:krishi_sech/features/weather/presentation/weather_scope.dart';

void main() {
  const request = DiseaseScanRequest(imagePath: '/leaf.jpg');

  test('an unresolved scan always resolves to a timeout error state', () async {
    final repository = _NeverCompletesRepository();
    final controller = DiseaseScanController(
      repository,
      requestTimeout: const Duration(milliseconds: 20),
    );
    addTearDown(controller.dispose);

    await controller.scan(request);

    expect(controller.state, isA<DiseaseScanError>());
    expect(
      (controller.state as DiseaseScanError).cause,
      isA<DiseaseScanTimeoutFailure>(),
    );

    repository.reportLateProgress();
    expect(controller.state, isA<DiseaseScanError>());
  });

  test('retry starts one new real repository request after timeout', () async {
    final repository = _TimeoutThenSuccessRepository();
    final controller = DiseaseScanController(
      repository,
      requestTimeout: const Duration(milliseconds: 20),
    );
    addTearDown(controller.dispose);

    await controller.scan(request);
    expect(controller.state, isA<DiseaseScanError>());

    await controller.scan(request);

    expect(repository.calls, 2);
    expect(controller.state, isA<DiseaseScanSuccess>());
  });

  test('service failures resolve to the existing error state', () async {
    final controller = DiseaseScanController(
      _UnavailableRepository(),
      requestTimeout: const Duration(milliseconds: 20),
    );
    addTearDown(controller.dispose);

    await controller.scan(request);

    expect(controller.state, isA<DiseaseScanError>());
    expect(
      (controller.state as DiseaseScanError).cause,
      isA<DiseaseScanServerFailure>(),
    );
  });

  test('successful scans preserve the existing success path', () async {
    final controller = DiseaseScanController(
      _SuccessRepository(),
      requestTimeout: const Duration(milliseconds: 20),
    );
    addTearDown(controller.dispose);

    await controller.scan(request);

    expect(controller.state, isA<DiseaseScanSuccess>());
  });

  testWidgets('development error state previews the existing expert flow', (
    tester,
  ) async {
    final location = LocationController.inMemory();
    final weather = WeatherController.inMemory();
    addTearDown(location.dispose);
    addTearDown(weather.dispose);

    await tester.pumpWidget(
      MaterialApp(
        supportedLocales: AppLanguageCatalog.languages.map(
          (language) => language.locale,
        ),
        localizationsDelegates: AppLocalizationConfig.delegates,
        onGenerateRoute: AppRouter.onGenerateRoute,
        home: LocationScope(
          controller: location,
          child: WeatherScope(
            controller: weather,
            child: DiseaseProcessingPage(
              repository: _UnavailableRepository(),
              arguments: const DiseaseScanImageArguments(
                imagePath: '/missing-demo-leaf.jpg',
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('preview_expert_support')), findsOneWidget);
    await tester.tap(find.byKey(const Key('preview_expert_support')));
    await tester.pumpAndSettle();

    expect(find.text('Expert Support'), findsOneWidget);
    expect(find.text('Mustard (Demo)'), findsOneWidget);
    expect(find.text('Demo scan context'), findsOneWidget);
  });
}

class _NeverCompletesRepository implements DiseaseScanRepository {
  void Function(double progress)? _progress;

  @override
  Future<DiseaseScanResult> scan(DiseaseScanRequest request) {
    _progress = request.onUploadProgress;
    return Completer<DiseaseScanResult>().future;
  }

  void reportLateProgress() => _progress?.call(1);
}

class _TimeoutThenSuccessRepository implements DiseaseScanRepository {
  int calls = 0;

  @override
  Future<DiseaseScanResult> scan(DiseaseScanRequest request) {
    calls++;
    if (calls == 1) return Completer<DiseaseScanResult>().future;
    return Future.value(_result);
  }
}

class _UnavailableRepository implements DiseaseScanRepository {
  @override
  Future<DiseaseScanResult> scan(DiseaseScanRequest request) async {
    throw const DiseaseScanServerFailure(503);
  }
}

class _SuccessRepository implements DiseaseScanRepository {
  @override
  Future<DiseaseScanResult> scan(DiseaseScanRequest request) async => _result;
}

final _result = DiseaseScanResult(
  scanId: 'scan-1',
  cropName: 'Mustard',
  possibleDisease: 'Leaf spot risk',
  confidence: 0.9,
  severity: 'low',
  visibleSymptoms: const [],
  recommendedActions: const [],
  needsExpertReview: false,
  followUpQuestions: const [],
  treatment: const [],
  medicine: const [],
  organicAlternative: const [],
  prevention: const [],
  createdAt: DateTime(2026, 8, 22),
);
