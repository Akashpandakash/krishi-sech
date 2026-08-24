import 'package:flutter/foundation.dart';
import 'package:krishi_sech/features/login/domain/entities/auth_session.dart';
import 'package:krishi_sech/features/login/domain/repositories/auth_repository.dart';

class AuthController extends ChangeNotifier {
  AuthController(this.repository, {this.developmentDemoRepository})
    : _activeRepository = repository;

  final AuthRepository repository;
  final AuthRepository? developmentDemoRepository;
  AuthRepository _activeRepository;
  AuthSession? _session;
  bool _isLoading = false;
  AuthFailure? _failure;

  AuthSession? get session => _session;
  bool get isAuthenticated => _session != null;
  bool get isLoading => _isLoading;
  AuthFailure? get failure => _failure;

  Future<void> initialize() async {
    await _run(() async {
      _session = await repository.restoreSession();
      _activeRepository = repository;
    });
  }

  Future<OtpDispatch?> sendOtp(String phone) async {
    OtpDispatch? dispatch;
    await _run(() async => dispatch = await repository.sendOtp(phone));
    return dispatch;
  }

  Future<bool> verifyOtp(String phone, String otp) async {
    await _run(() async {
      _session = await repository.verifyOtp(phone, otp);
      _activeRepository = repository;
    });
    return _session != null && _failure == null;
  }

  Future<bool> verifyDemoOtp(String otp) async {
    await _run(() async {
      if (otp != '123456') {
        throw const AuthFailure(AuthFailureType.validation, 'Invalid OTP');
      }
      _session = await repository.createDemoSession();
      _activeRepository = repository;
    });
    return _session != null && _failure == null;
  }

  Future<bool> createDevelopmentDemoSession() async {
    final demoRepository = developmentDemoRepository;
    if (demoRepository == null) return false;
    await _run(() async {
      try {
        _session = await repository.createDemoSession();
        _activeRepository = repository;
      } catch (_) {
        _session = await demoRepository.createDemoSession();
        _activeRepository = demoRepository;
      }
    });
    return _session != null && _failure == null;
  }

  Future<String?> getAccessToken({bool forceRefresh = false}) =>
      _activeRepository.getAccessToken(forceRefresh: forceRefresh);

  Future<void> logout() async {
    await _run(_activeRepository.logout);
    _session = null;
    _activeRepository = repository;
    notifyListeners();
  }

  Future<void> _run(Future<void> Function() operation) async {
    if (_isLoading) return;
    _isLoading = true;
    _failure = null;
    notifyListeners();
    try {
      await operation();
    } on AuthFailure catch (failure) {
      _failure = failure;
    } catch (_) {
      _failure = const AuthFailure(AuthFailureType.server);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
