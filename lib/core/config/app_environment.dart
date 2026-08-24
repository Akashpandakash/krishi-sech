import 'package:flutter/foundation.dart';

abstract final class AppEnvironment {
  static const _explicitAppEnv = String.fromEnvironment('APP_ENV');
  static const hasExplicitAppEnv = _explicitAppEnv != '';
  static const appEnv = hasExplicitAppEnv ? _explicitAppEnv : 'development';
  static const apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:3000',
  );
  static const requestTimeoutMs = int.fromEnvironment(
    'REQUEST_TIMEOUT_MS',
    defaultValue: 25000,
  );
  static const _loggingRequested = bool.fromEnvironment(
    'LOGGING_ENABLED',
    defaultValue: true,
  );
  static const _demoLoginRequested = bool.fromEnvironment(
    'DEMO_LOGIN_ENABLED',
    defaultValue: true,
  );
  static const debugOtpEnabled = bool.fromEnvironment(
    'DEBUG_OTP_ENABLED',
    defaultValue: true,
  );
  static const openAiEnabled = bool.fromEnvironment(
    'OPENAI_ENABLED',
    defaultValue: true,
  );
  /// Telemetry is off in debug builds so local runs and hot reloads do not
  /// pollute the Firebase dashboards. Pass the dart-define explicitly to
  /// exercise Crashlytics or the Analytics DebugView from a debug build.
  static const crashReportingEnabled = bool.fromEnvironment(
    'CRASH_REPORTING_ENABLED',
    defaultValue: !kDebugMode,
  );
  static const analyticsEnabled = bool.fromEnvironment(
    'ANALYTICS_ENABLED',
    defaultValue: !kDebugMode,
  );
  /// Web OAuth client ID. Android only mints an ID token with the audience the
  /// backend expects when this is supplied as `serverClientId`. Empty hides the
  /// Google sign-in button rather than offering one that cannot work.
  static const googleServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
  );
  static const _forceOnboardingRequested = bool.fromEnvironment(
    'FORCE_ONBOARDING_FOR_DEBUG',
    defaultValue: false,
  );

  static const isDevelopment = appEnv == 'development';
  static const isStaging = appEnv == 'staging';
  static const isProduction = appEnv == 'production';
  static const loggingEnabled = !isProduction && _loggingRequested;
  static const developmentDemoLoginEnabled =
      _demoLoginRequested &&
      isDevelopment &&
      kDebugMode &&
      !kProfileMode &&
      !kReleaseMode;
  static const demoModeEnabled =
      _demoLoginRequested && (developmentDemoLoginEnabled || isStaging);
  static const forceOnboardingForDebug =
      _forceOnboardingRequested &&
      isDevelopment &&
      kDebugMode &&
      !kProfileMode &&
      !kReleaseMode;
  static const diseaseExpertPreviewEnabled =
      isDevelopment && kDebugMode && !kProfileMode && !kReleaseMode;
  static const shortsPreviewEnabled =
      isDevelopment && kDebugMode && !kProfileMode && !kReleaseMode;

  static Duration get requestTimeout =>
      Duration(milliseconds: requestTimeoutMs > 0 ? requestTimeoutMs : 25000);

  static void validate() => validateValues(
    environment: appEnv,
    environmentWasExplicit: hasExplicitAppEnv,
    profileBuild: kProfileMode,
    releaseBuild: kReleaseMode,
    apiUrl: apiBaseUrl,
    requestTimeoutMs: requestTimeoutMs,
    demoLoginEnabled: _demoLoginRequested,
    debugOtpEnabled: debugOtpEnabled,
  );

  @visibleForTesting
  static void validateValues({
    required String environment,
    required String apiUrl,
    required int requestTimeoutMs,
    required bool demoLoginEnabled,
    required bool debugOtpEnabled,
    bool environmentWasExplicit = true,
    bool profileBuild = false,
    bool releaseBuild = false,
  }) {
    if (!const {'development', 'staging', 'production'}.contains(environment)) {
      throw StateError('APP_ENV must be development, staging, or production');
    }
    if (requestTimeoutMs <= 0) {
      throw StateError('REQUEST_TIMEOUT_MS must be greater than zero');
    }
    if (profileBuild || releaseBuild) {
      if (!environmentWasExplicit) {
        throw StateError(
          'APP_ENV must be explicitly selected for profile and release builds',
        );
      }
      if (environment == 'development') {
        throw StateError(
          'Profile and release builds cannot use the development environment',
        );
      }
    }
    final uri = Uri.tryParse(apiUrl);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
      throw StateError('API_BASE_URL must be an absolute URL');
    }
    if (environment == 'development') return;
    if (environment == 'production' && demoLoginEnabled) {
      throw StateError('Demo login must be disabled in production');
    }
    if (environment == 'production' && debugOtpEnabled) {
      throw StateError('Debug OTP must be disabled in production');
    }
    if (uri.scheme != 'https') {
      throw StateError('$environment API_BASE_URL must use HTTPS');
    }
    if (environment == 'production') {
      final host = uri.host.toLowerCase();
      if (_isLocalOrPrivateHost(host)) {
        throw StateError('Production API_BASE_URL cannot use a local host');
      }
    }
  }

  static bool _isLocalOrPrivateHost(String host) {
    if (host == 'localhost' || host == '10.0.2.2' || host == '::1') return true;
    final parts = host.split('.').map(int.tryParse).toList();
    if (parts.length != 4 || parts.any((part) => part == null)) return false;
    final first = parts[0]!;
    final second = parts[1]!;
    return first == 10 ||
        first == 127 ||
        first == 0 ||
        (first == 169 && second == 254) ||
        (first == 172 && second >= 16 && second <= 31) ||
        (first == 192 && second == 168);
  }

  static bool demoModeFor({
    required bool debug,
    required bool profile,
    required bool release,
    required String environment,
  }) =>
      (environment == 'development' && debug && !profile && !release) ||
      environment == 'staging';

  @visibleForTesting
  static bool developmentDemoLoginFor({
    required bool requested,
    required bool debug,
    required bool profile,
    required bool release,
    required String environment,
  }) =>
      requested &&
      environment == 'development' &&
      debug &&
      !profile &&
      !release;

  @visibleForTesting
  static bool diseaseExpertPreviewFor({
    required String environment,
    required bool debug,
    required bool profile,
    required bool release,
  }) => environment == 'development' && debug && !profile && !release;

  @visibleForTesting
  static bool shortsPreviewFor({
    required String environment,
    required bool debug,
    required bool profile,
    required bool release,
  }) => environment == 'development' && debug && !profile && !release;

  static bool locationDebugEnabledFor(String environment) =>
      environment == 'development';

  @visibleForTesting
  static bool forceOnboardingFor({
    required bool requested,
    required String environment,
    required bool debug,
    required bool profile,
    required bool release,
  }) =>
      requested &&
      environment == 'development' &&
      debug &&
      !profile &&
      !release;
}
