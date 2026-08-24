import 'package:krishi_sech/features/login/domain/entities/auth_session.dart';
import 'package:krishi_sech/features/login/domain/services/demo_session_policy.dart';
import 'package:krishi_sech/features/my_crop/presentation/controllers/crop_controller.dart';
import 'package:krishi_sech/features/my_crop/presentation/controllers/crop_task_controller.dart';

class CropSessionControllers {
  const CropSessionControllers({required this.crops, required this.tasks});

  final CropController crops;
  final CropTaskController tasks;
}

class CropSessionBinding {
  CropSessionBinding({required this.production});

  final CropSessionControllers production;
  CropSessionControllers? _demo;

  CropSessionControllers select({
    required AuthUser? user,
    required bool developmentDemoLoginEnabled,
  }) {
    final useDemo =
        developmentDemoLoginEnabled &&
        DemoSessionPolicy.matches(user, demoModeEnabled: true);
    if (!useDemo) return production;

    return _demo ??= _createDemoControllers();
  }

  bool isDemo(CropSessionControllers controllers) {
    final demo = _demo;
    return demo != null &&
        identical(controllers.crops, demo.crops) &&
        identical(controllers.tasks, demo.tasks);
  }

  void dispose() {
    _demo?.tasks.dispose();
    _demo?.crops.dispose();
  }

  static CropSessionControllers _createDemoControllers() {
    final crops = CropController.inMemory(samples: false);
    return CropSessionControllers(
      crops: crops,
      tasks: CropTaskController.inMemory(cropController: crops),
    );
  }
}
