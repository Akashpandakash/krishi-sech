import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:krishi_sech/core/config/app_environment.dart';
import 'package:krishi_sech/features/disease_scan/domain/entities/disease_scan_failure.dart';
import 'package:krishi_sech/features/disease_scan/domain/models/disease_scan_request.dart';
import 'package:krishi_sech/features/disease_scan/domain/entities/disease_scan_state.dart';
import 'package:krishi_sech/features/disease_scan/domain/repositories/disease_scan_repository.dart';

class DiseaseScanController extends ChangeNotifier {
  DiseaseScanController(
    this._repository, {
    this.lowConfidenceThreshold = 0.65,
    Duration? requestTimeout,
  }) : requestTimeout = requestTimeout ?? AppEnvironment.requestTimeout;

  final DiseaseScanRepository _repository;
  final double lowConfidenceThreshold;
  final Duration requestTimeout;

  int _operation = 0;
  bool _disposed = false;

  DiseaseScanState _state = const DiseaseScanLoading();
  DiseaseScanState get state => _state;

  Future<void> scan(DiseaseScanRequest request) async {
    final operation = ++_operation;
    _state = const DiseaseScanLoading();
    notifyListeners();
    try {
      final result = await _repository
          .scan(
            request.withUploadProgress((progress) {
              if (!_isActive(operation)) return;
              _state = DiseaseScanLoading(uploadProgress: progress.clamp(0, 1));
              notifyListeners();
            }),
          )
          .timeout(requestTimeout);
      if (!_isActive(operation)) return;
      _state = result.confidence < lowConfidenceThreshold
          ? DiseaseScanLowConfidence(result)
          : result.needsExpertReview
          ? DiseaseScanExpertReview(result)
          : DiseaseScanSuccess(result);
    } on TimeoutException {
      if (!_isActive(operation)) return;
      _operation++;
      _state = const DiseaseScanError(DiseaseScanTimeoutFailure());
    } catch (error) {
      if (!_isActive(operation)) return;
      _state = DiseaseScanError(error);
    }
    if (!_disposed) notifyListeners();
  }

  bool _isActive(int operation) => !_disposed && operation == _operation;

  @override
  void dispose() {
    _disposed = true;
    _operation++;
    super.dispose();
  }
}
