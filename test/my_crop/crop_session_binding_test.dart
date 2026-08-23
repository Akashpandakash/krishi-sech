import 'package:flutter_test/flutter_test.dart';
import 'package:krishi_sech/features/login/domain/entities/auth_session.dart';
import 'package:krishi_sech/features/my_crop/domain/entities/crop.dart';
import 'package:krishi_sech/features/my_crop/presentation/controllers/crop_controller.dart';
import 'package:krishi_sech/features/my_crop/presentation/controllers/crop_session_binding.dart';
import 'package:krishi_sech/features/my_crop/presentation/controllers/crop_task_controller.dart';

void main() {
  late CropController productionCrops;
  late CropTaskController productionTasks;
  late CropSessionBinding binding;

  const demoUser = AuthUser(
    id: 'demo-farmer',
    phone: '+919999999999',
    preferredLanguage: 'en',
    isActive: true,
  );

  setUp(() {
    productionCrops = CropController.inMemory(samples: false);
    productionTasks = CropTaskController.inMemory(
      cropController: productionCrops,
    );
    binding = CropSessionBinding(
      production: CropSessionControllers(
        crops: productionCrops,
        tasks: productionTasks,
      ),
    );
  });

  tearDown(() {
    binding.dispose();
    productionTasks.dispose();
    productionCrops.dispose();
  });

  test(
    'development demo session uses one reusable in-memory crop store',
    () async {
      final first = binding.select(
        user: demoUser,
        developmentDemoLoginEnabled: true,
      );
      final second = binding.select(
        user: demoUser,
        developmentDemoLoginEnabled: true,
      );

      expect(first.crops, same(second.crops));
      expect(first.tasks, same(second.tasks));
      expect(first.crops.repository, isNull);

      final crop = Crop(
        id: 'demo-crop-1',
        kind: CropKind.mustard,
        variety: 'Pusa Bold',
        sowingDate: DateTime(2026, 8, 1),
        landArea: 1,
        landAreaUnit: LandAreaUnit.acre,
        growthStage: GrowthStage.seedling,
        irrigationType: IrrigationType.manual,
      );
      expect(await first.crops.addCrop(crop), isTrue);
      expect(second.crops.cropById(crop.id), same(crop));
      expect(second.tasks.tasksForCrop(crop.id), isNotEmpty);

      expect(
        await second.crops.updateCrop(crop.copyWith(variety: 'Varuna')),
        isTrue,
      );
      expect(first.crops.cropById(crop.id)?.variety, 'Varuna');

      expect(await first.crops.deleteCrop(crop.id), isTrue);
      expect(second.crops.cropById(crop.id), isNull);
      expect(second.tasks.tasksForCrop(crop.id), isEmpty);
    },
  );

  test('demo-like user cannot select demo store outside development', () {
    final staging = binding.select(
      user: demoUser,
      developmentDemoLoginEnabled: false,
    );
    final production = binding.select(
      user: null,
      developmentDemoLoginEnabled: false,
    );

    expect(staging.crops, same(productionCrops));
    expect(staging.tasks, same(productionTasks));
    expect(production.crops, same(productionCrops));
    expect(production.tasks, same(productionTasks));
  });

  test('non-demo user keeps production controllers in development', () {
    const realUser = AuthUser(
      id: 'real-user',
      phone: '+919876543210',
      preferredLanguage: 'en',
      isActive: true,
    );

    final selected = binding.select(
      user: realUser,
      developmentDemoLoginEnabled: true,
    );

    expect(selected.crops, same(productionCrops));
    expect(selected.tasks, same(productionTasks));
  });
}
