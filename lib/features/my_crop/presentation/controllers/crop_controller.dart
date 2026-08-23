import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:krishi_sech/core/config/app_environment.dart';
import 'package:krishi_sech/features/my_crop/domain/entities/crop.dart';
import 'package:krishi_sech/features/my_crop/domain/repositories/crop_repository.dart';

class CropController extends ChangeNotifier {
  CropController._({required this.repository, required this.operationTimeout});

  final CropRepository? repository;
  final Duration? operationTimeout;
  Duration get _effectiveOperationTimeout =>
      operationTimeout ?? AppEnvironment.requestTimeout;
  List<Crop> _crops = [];
  bool _hasUserCrops = false;
  bool _isLoading = false;
  bool _isMutationInProgress = false;
  Future<void>? _refreshInFlight;
  Object? _error;

  List<Crop> get crops => List.unmodifiable(_crops);
  List<Crop> get savedCrops =>
      _hasUserCrops ? List.unmodifiable(_crops) : const [];
  bool get hasUserCrops => _hasUserCrops;
  bool get isLoading => _isLoading;
  Object? get error => _error;
  CropSyncIssue? get syncIssue => repository is CropSyncAwareRepository
      ? (repository! as CropSyncAwareRepository).lastSyncIssue
      : null;
  bool get hasPendingChanges =>
      repository is CropSyncAwareRepository &&
      (repository! as CropSyncAwareRepository).hasPendingChanges;
  int get totalCount => _crops.length;
  int get healthyCount =>
      _crops.where((crop) => crop.health == CropHealth.healthy).length;
  int get attentionCount =>
      _crops.where((crop) => crop.health == CropHealth.needsAttention).length;
  int get upcomingTaskCount =>
      _crops.where((crop) => crop.nextTask != CropTaskType.completed).length;

  static Future<CropController> load(
    CropRepository repository, {
    Duration? operationTimeout,
  }) async {
    final resolvedTimeout = operationTimeout ?? AppEnvironment.requestTimeout;
    final controller = CropController._(
      repository: repository,
      operationTimeout: resolvedTimeout,
    );
    final crops = await repository.getCrops().timeout(resolvedTimeout);
    controller._hasUserCrops = await repository.hasUserCrops().timeout(
      resolvedTimeout,
    );
    controller._crops = controller._hasUserCrops ? crops : _samples();
    return controller;
  }

  factory CropController.inMemory({List<Crop>? crops, bool samples = true}) {
    final controller = CropController._(
      repository: null,
      operationTimeout: AppEnvironment.requestTimeout,
    );
    controller._hasUserCrops = crops != null || !samples;
    controller._crops = crops ?? (samples ? _samples() : []);
    return controller;
  }

  Crop? cropById(String id) {
    for (final crop in _crops) {
      if (crop.id == id) return crop;
    }
    return null;
  }

  Future<void> refresh() {
    if (repository == null) return Future<void>.value();
    final inFlight = _refreshInFlight;
    if (inFlight != null) return inFlight;
    late final Future<void> operation;
    operation = _refresh().whenComplete(() {
      if (identical(_refreshInFlight, operation)) _refreshInFlight = null;
    });
    _refreshInFlight = operation;
    return operation;
  }

  Future<void> _refresh() async {
    _isLoading = true;
    _error = null;
    _logRefresh('loading');
    notifyListeners();
    try {
      final saved = await repository!.getCrops().timeout(
        _effectiveOperationTimeout,
      );
      _hasUserCrops = await repository!.hasUserCrops().timeout(
        _effectiveOperationTimeout,
      );
      _crops = _hasUserCrops ? saved : _samples();
      _logRefresh('success count=${saved.length}');
    } catch (error, stackTrace) {
      _error = error;
      _logRefresh('error type=${error.runtimeType}');
      if (kDebugMode) {
        debugPrint('CropController.refresh error: $error');
        debugPrintStack(stackTrace: stackTrace);
      }
    } finally {
      _isLoading = false;
      _logRefresh('complete loading=false');
      notifyListeners();
    }
  }

  void _logRefresh(String transition) {
    if (kDebugMode) debugPrint('CropController.refresh: $transition');
  }

  Future<bool> addCrop(Crop crop) async {
    if (_isMutationInProgress) return false;
    _isMutationInProgress = true;
    _startMutation();
    try {
      final created = await repository?.addCrop(crop) ?? crop;
      if (!_hasUserCrops) _crops = [];
      _hasUserCrops = true;
      _crops.add(created);
      return true;
    } catch (error) {
      _error = error;
      return false;
    } finally {
      _isMutationInProgress = false;
      _finishMutation();
    }
  }

  Future<bool> updateCrop(Crop crop) async {
    if (_isMutationInProgress) return false;
    final index = _crops.indexWhere((item) => item.id == crop.id);
    if (index == -1) return false;
    final existing = _crops[index];
    final updated = crop.copyWith(
      createdAt: existing.createdAt,
      updatedAt: DateTime.now(),
    );
    _isMutationInProgress = true;
    _startMutation();
    try {
      final result = await repository?.updateCrop(updated) ?? updated;
      final currentIndex = _crops.indexWhere((item) => item.id == crop.id);
      if (currentIndex == -1) return false;
      _crops[currentIndex] = result;
      _hasUserCrops = true;
      return true;
    } catch (error) {
      _error = error;
      return false;
    } finally {
      _isMutationInProgress = false;
      _finishMutation();
    }
  }

  Future<bool> deleteCrop(String id) async {
    if (_isMutationInProgress || cropById(id) == null) return false;
    _isMutationInProgress = true;
    _startMutation();
    try {
      await repository?.deleteCrop(id);
      _crops.removeWhere((crop) => crop.id == id);
      _hasUserCrops = true;
      return true;
    } catch (error) {
      _error = error;
      return false;
    } finally {
      _isMutationInProgress = false;
      _finishMutation();
    }
  }

  Future<void> setHealth(String id, CropHealth health) async {
    final crop = cropById(id);
    if (crop != null) await updateCrop(crop.copyWith(health: health));
  }

  Future<void> setGrowthStage(String id, GrowthStage stage) async {
    final crop = cropById(id);
    if (crop != null) await updateCrop(crop.copyWith(growthStage: stage));
  }

  void _startMutation() {
    _isLoading = true;
    _error = null;
    notifyListeners();
  }

  void _finishMutation() {
    _isLoading = false;
    notifyListeners();
  }

  static List<Crop> _samples() {
    final now = DateTime.now();
    return [
      Crop(
        id: 'sample-wheat',
        kind: CropKind.wheat,
        variety: 'HD 2967',
        sowingDate: now.subtract(const Duration(days: 45)),
        landArea: 2,
        landAreaUnit: LandAreaUnit.acre,
        growthStage: GrowthStage.vegetative,
        irrigationType: IrrigationType.flood,
      ),
      Crop(
        id: 'sample-mustard',
        kind: CropKind.mustard,
        variety: 'Pusa Bold',
        sowingDate: now.subtract(const Duration(days: 28)),
        landArea: 1.5,
        landAreaUnit: LandAreaUnit.acre,
        growthStage: GrowthStage.flowering,
        irrigationType: IrrigationType.rainFed,
        health: CropHealth.needsAttention,
      ),
      Crop(
        id: 'sample-tomato',
        kind: CropKind.tomato,
        variety: 'Pusa Ruby',
        sowingDate: now.subtract(const Duration(days: 62)),
        landArea: 0.75,
        landAreaUnit: LandAreaUnit.acre,
        growthStage: GrowthStage.fruiting,
        irrigationType: IrrigationType.drip,
      ),
    ];
  }
}
