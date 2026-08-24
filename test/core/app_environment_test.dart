import 'package:flutter_test/flutter_test.dart';
import 'package:krishi_sech/core/config/app_environment.dart';

void main() {
  group('development demo login action', () {
    test('is enabled only for requested development debug builds', () {
      expect(
        AppEnvironment.developmentDemoLoginFor(
          requested: true,
          debug: true,
          profile: false,
          release: false,
          environment: 'development',
        ),
        isTrue,
      );

      for (final values in [
        (environment: 'staging', debug: true, profile: false, release: false),
        (
          environment: 'production',
          debug: true,
          profile: false,
          release: false,
        ),
        (
          environment: 'development',
          debug: false,
          profile: true,
          release: false,
        ),
        (
          environment: 'development',
          debug: false,
          profile: false,
          release: true,
        ),
      ]) {
        expect(
          AppEnvironment.developmentDemoLoginFor(
            requested: true,
            debug: values.debug,
            profile: values.profile,
            release: values.release,
            environment: values.environment,
          ),
          isFalse,
        );
      }
    });
  });

  group('force onboarding for debug', () {
    test('is enabled only for requested development debug builds', () {
      expect(
        AppEnvironment.forceOnboardingFor(
          requested: true,
          environment: 'development',
          debug: true,
          profile: false,
          release: false,
        ),
        isTrue,
      );
    });

    test('is disabled outside development debug builds', () {
      for (final values in [
        (environment: 'staging', debug: true, profile: false, release: false),
        (
          environment: 'production',
          debug: true,
          profile: false,
          release: false,
        ),
        (
          environment: 'development',
          debug: false,
          profile: true,
          release: false,
        ),
        (
          environment: 'development',
          debug: false,
          profile: false,
          release: true,
        ),
      ]) {
        expect(
          AppEnvironment.forceOnboardingFor(
            requested: true,
            environment: values.environment,
            debug: values.debug,
            profile: values.profile,
            release: values.release,
          ),
          isFalse,
        );
      }
    });

    test('is disabled when it is not requested', () {
      expect(
        AppEnvironment.forceOnboardingFor(
          requested: false,
          environment: 'development',
          debug: true,
          profile: false,
          release: false,
        ),
        isFalse,
      );
    });
  });

  group('location debug visibility', () {
    test('is visible in development', () {
      expect(AppEnvironment.locationDebugEnabledFor('development'), isTrue);
    });

    test('is hidden in staging', () {
      expect(AppEnvironment.locationDebugEnabledFor('staging'), isFalse);
    });

    test('is hidden in production', () {
      expect(AppEnvironment.locationDebugEnabledFor('production'), isFalse);
    });
  });

  group('disease expert preview visibility', () {
    test('is enabled only in development debug builds', () {
      expect(
        AppEnvironment.diseaseExpertPreviewFor(
          environment: 'development',
          debug: true,
          profile: false,
          release: false,
        ),
        isTrue,
      );
    });

    test('is absent from staging, production, profile, and release', () {
      for (final values in [
        (environment: 'staging', debug: true, profile: false, release: false),
        (
          environment: 'production',
          debug: true,
          profile: false,
          release: false,
        ),
        (
          environment: 'development',
          debug: false,
          profile: true,
          release: false,
        ),
        (
          environment: 'development',
          debug: false,
          profile: false,
          release: true,
        ),
      ]) {
        expect(
          AppEnvironment.diseaseExpertPreviewFor(
            environment: values.environment,
            debug: values.debug,
            profile: values.profile,
            release: values.release,
          ),
          isFalse,
        );
      }
    });
  });

  group('production Flutter environment validation', () {
    void validate({
      String apiUrl = 'https://api.krishisech.example',
      bool demoLoginEnabled = false,
      bool debugOtpEnabled = false,
    }) => AppEnvironment.validateValues(
      environment: 'production',
      apiUrl: apiUrl,
      requestTimeoutMs: 25000,
      demoLoginEnabled: demoLoginEnabled,
      debugOtpEnabled: debugOtpEnabled,
    );

    test('accepts a public HTTPS API URL with production flags disabled', () {
      expect(validate, returnsNormally);
    });

    test('rejects HTTP, localhost, emulator, and private LAN URLs', () {
      for (final url in [
        'http://api.krishisech.example',
        'https://localhost:3000',
        'https://10.0.2.2:3000',
        'https://192.168.1.10:3000',
        'https://10.20.30.40:3000',
        'https://172.16.5.4:3000',
      ]) {
        expect(() => validate(apiUrl: url), throwsStateError, reason: url);
      }
    });

    test('rejects production demo login and debug OTP', () {
      expect(() => validate(demoLoginEnabled: true), throwsStateError);
      expect(() => validate(debugOtpEnabled: true), throwsStateError);
    });

    test('allows explicit staging demo login and debug OTP', () {
      for (final values in [
        (demo: true, debugOtp: false),
        (demo: false, debugOtp: true),
      ]) {
        expect(
          () => AppEnvironment.validateValues(
            environment: 'staging',
            apiUrl: 'https://staging.krishisech.example',
            requestTimeoutMs: 25000,
            demoLoginEnabled: values.demo,
            debugOtpEnabled: values.debugOtp,
          ),
          returnsNormally,
        );
      }
    });

    test('allows local HTTP only in development', () {
      expect(
        () => AppEnvironment.validateValues(
          environment: 'development',
          apiUrl: 'http://192.168.1.10:3000',
          requestTimeoutMs: 25000,
          demoLoginEnabled: true,
          debugOtpEnabled: true,
        ),
        returnsNormally,
      );
    });

    test('allows implicit development only for debug builds', () {
      expect(
        () => AppEnvironment.validateValues(
          environment: 'development',
          environmentWasExplicit: false,
          apiUrl: 'http://10.0.2.2:3000',
          requestTimeoutMs: 25000,
          demoLoginEnabled: true,
          debugOtpEnabled: true,
        ),
        returnsNormally,
      );
    });

    test('requires an explicit environment for profile and release builds', () {
      for (final build in [
        (profile: true, release: false),
        (profile: false, release: true),
      ]) {
        expect(
          () => AppEnvironment.validateValues(
            environment: 'development',
            environmentWasExplicit: false,
            profileBuild: build.profile,
            releaseBuild: build.release,
            apiUrl: 'http://10.0.2.2:3000',
            requestTimeoutMs: 25000,
            demoLoginEnabled: true,
            debugOtpEnabled: true,
          ),
          throwsStateError,
        );
      }
    });

    test('rejects explicitly selected development for release builds', () {
      expect(
        () => AppEnvironment.validateValues(
          environment: 'development',
          releaseBuild: true,
          apiUrl: 'http://10.0.2.2:3000',
          requestTimeoutMs: 25000,
          demoLoginEnabled: true,
          debugOtpEnabled: true,
        ),
        throwsStateError,
      );
    });

    test('accepts explicit staging and production release configuration', () {
      for (final environment in ['staging', 'production']) {
        expect(
          () => AppEnvironment.validateValues(
            environment: environment,
            releaseBuild: true,
            apiUrl: 'https://api.krishisech.example',
            requestTimeoutMs: 25000,
            demoLoginEnabled: false,
            debugOtpEnabled: false,
          ),
          returnsNormally,
        );
      }
    });

    test('rejects malformed environment values before startup', () {
      expect(
        () => AppEnvironment.validateValues(
          environment: 'prod',
          apiUrl: 'https://api.krishisech.example',
          requestTimeoutMs: 25000,
          demoLoginEnabled: false,
          debugOtpEnabled: false,
        ),
        throwsStateError,
      );
    });
  });
}
