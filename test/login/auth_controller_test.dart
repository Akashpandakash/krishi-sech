import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:krishi_sech/features/login/domain/entities/auth_session.dart';
import 'package:krishi_sech/features/login/domain/repositories/auth_repository.dart';
import 'package:krishi_sech/features/login/presentation/controllers/auth_controller.dart';

class _AuthRepositoryStub implements AuthRepository {
  _AuthRepositoryStub(
    this.sendOtpResult, {
    this.demoSessionResult,
    this.accessToken,
  });

  final Future<OtpDispatch> Function() sendOtpResult;
  final Future<AuthSession> Function()? demoSessionResult;
  final String? accessToken;
  int demoSessionCalls = 0;

  @override
  Future<OtpDispatch> sendOtp(String phone) => sendOtpResult();

  @override
  Future<String?> getAccessToken({bool forceRefresh = false}) async =>
      accessToken;

  @override
  Future<void> logout() async {}

  @override
  Future<AuthSession?> restoreSession() async => null;

  @override
  Future<AuthSession> verifyOtp(String phone, String otp) =>
      throw UnimplementedError();

  @override
  Future<AuthSession> createDemoSession() {
    demoSessionCalls++;
    return demoSessionResult?.call() ?? Future.error(UnimplementedError());
  }
}

const _demoSession = AuthSession(
  user: AuthUser(
    id: 'demo-farmer',
    phone: '+919999999999',
    name: 'Demo Farmer',
    preferredLanguage: 'en',
    isActive: true,
  ),
  accessToken: 'session-access-token',
  refreshToken: 'session-refresh-token',
);

void main() {
  test('sendOtp clears loading after success', () async {
    final pending = Completer<OtpDispatch>();
    final controller = AuthController(
      _AuthRepositoryStub(() => pending.future),
    );

    final request = controller.sendOtp('+919123456789');
    expect(controller.isLoading, isTrue);

    pending.complete(const OtpDispatch(debugOtp: '123456'));
    expect(await request, isNotNull);
    expect(controller.isLoading, isFalse);
    expect(controller.failure, isNull);
  });

  test('sendOtp clears loading and records failure after error', () async {
    final pending = Completer<OtpDispatch>();
    final controller = AuthController(
      _AuthRepositoryStub(() => pending.future),
    );

    final request = controller.sendOtp('+919123456789');
    expect(controller.isLoading, isTrue);

    pending.completeError(const AuthFailure(AuthFailureType.server));
    expect(await request, isNull);
    expect(controller.isLoading, isFalse);
    expect(controller.failure?.type, AuthFailureType.server);
  });

  test(
    'online development demo session keeps backend access token active',
    () async {
      final primary = _AuthRepositoryStub(
        () async => const OtpDispatch(),
        demoSessionResult: () async => _demoSession,
        accessToken: 'backend-demo-jwt',
      );
      final fallback = _AuthRepositoryStub(
        () async => const OtpDispatch(),
        demoSessionResult: () async => _demoSession,
        accessToken: 'local-demo-token',
      );
      final controller = AuthController(
        primary,
        developmentDemoRepository: fallback,
      );

      expect(await controller.createDevelopmentDemoSession(), isTrue);
      expect(await controller.getAccessToken(), 'backend-demo-jwt');
      expect(primary.demoSessionCalls, 1);
      expect(fallback.demoSessionCalls, 0);
    },
  );

  test('offline development demo session uses local token fallback', () async {
    final primary = _AuthRepositoryStub(
      () async => const OtpDispatch(),
      demoSessionResult: () async =>
          throw const AuthFailure(AuthFailureType.offline),
      accessToken: 'unavailable-primary-token',
    );
    final fallback = _AuthRepositoryStub(
      () async => const OtpDispatch(),
      demoSessionResult: () async => _demoSession,
      accessToken: 'local-demo-token',
    );
    final controller = AuthController(
      primary,
      developmentDemoRepository: fallback,
    );

    expect(await controller.createDevelopmentDemoSession(), isTrue);
    expect(await controller.getAccessToken(), 'local-demo-token');
    expect(primary.demoSessionCalls, 1);
    expect(fallback.demoSessionCalls, 1);
  });
}
