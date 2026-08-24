import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:krishi_sech/core/notifications/notification_service.dart';
import 'package:krishi_sech/features/my_crop/domain/entities/crop.dart';
import 'package:krishi_sech/features/my_crop/domain/entities/crop_task.dart';
import 'package:krishi_sech/features/my_crop/domain/repositories/crop_task_repository.dart';
import 'package:krishi_sech/features/my_crop/presentation/controllers/crop_controller.dart';
import 'package:krishi_sech/features/my_crop/presentation/controllers/crop_task_controller.dart';

class _TaskRepository implements CropTaskRepository {
  _TaskRepository(Iterable<CropTask> tasks) : tasks = [...tasks];

  final List<CropTask> tasks;
  int reads = 0;

  @override
  Future<CropTask> addTask(CropTask task) async {
    final index = tasks.indexWhere((item) => item.id == task.id);
    if (index == -1) {
      tasks.add(task);
    } else {
      tasks[index] = task;
    }
    return task;
  }

  @override
  Future<void> deleteTask(String id) async {
    tasks.removeWhere((task) => task.id == id);
  }

  @override
  Future<void> deleteTasksForCrop(String cropId) async {
    tasks.removeWhere((task) => task.cropId == cropId);
  }

  @override
  Future<List<CropTask>> getTasks() async {
    reads++;
    return [...tasks];
  }

  @override
  Future<CropTask> updateTask(CropTask task) async {
    final index = tasks.indexWhere((item) => item.id == task.id);
    if (index == -1) {
      tasks.add(task);
    } else {
      tasks[index] = task;
    }
    return task;
  }
}

class _RecordingNotificationService implements NotificationService {
  final List<int> scheduledIds = [];
  final List<int> cancelledIds = [];
  final List<DateTime> scheduledTimes = [];
  Completer<void>? scheduleGate;

  @override
  Future<void> initialize({NotificationTapCallback? onTap}) async {}

  @override
  Future<bool> requestPermission() async => true;

  @override
  Future<void> schedule({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledAt,
    required String payload,
  }) async {
    scheduledIds.add(id);
    scheduledTimes.add(scheduledAt);
    await scheduleGate?.future;
  }

  @override
  Future<void> cancel(int id) async {
    cancelledIds.add(id);
  }
}

void main() {
  setUpAll(() => initializeDateFormatting('en'));

  Crop crop() => Crop(
    id: 'crop-1',
    kind: CropKind.wheat,
    variety: 'HD 2967',
    sowingDate: DateTime.now().subtract(const Duration(days: 20)),
    landArea: 1,
    landAreaUnit: LandAreaUnit.acre,
    growthStage: GrowthStage.vegetative,
    irrigationType: IrrigationType.drip,
  );

  CropTask task({DateTime? dueDate, int notificationId = 4101}) {
    final now = DateTime.now();
    return CropTask(
      id: 'task-1',
      cropId: 'crop-1',
      type: CropTaskReminderType.irrigation,
      dueDate: dueDate ?? now.add(const Duration(days: 2)),
      reminderTime: TaskReminderTime.oneHourBefore,
      notificationId: notificationId,
      createdAt: now,
      updatedAt: now,
    );
  }

  test(
    'repeated refresh schedules each unchanged reminder only once',
    () async {
      final repository = _TaskRepository([task()]);
      final notifications = _RecordingNotificationService();
      final crops = CropController.inMemory(crops: [crop()], samples: false);
      final controller = await CropTaskController.load(
        repository: repository,
        cropController: crops,
        notificationService: notifications,
      );

      expect(
        notifications.scheduledIds.where((id) => id == 4101),
        hasLength(1),
      );
      await Future.wait([controller.refresh(), controller.refresh()]);

      expect(repository.reads, 2);
      expect(
        notifications.scheduledIds.where((id) => id == 4101),
        hasLength(1),
      );
    },
  );

  test('task update cancels and replaces exactly one reminder', () async {
    final notifications = _RecordingNotificationService();
    final crops = CropController.inMemory(crops: [crop()], samples: false);
    final controller = CropTaskController.inMemory(
      cropController: crops,
      tasks: [task()],
      generateTasks: false,
      notificationService: notifications,
    );
    await controller.reschedulePendingNotifications();
    final newDueDate = DateTime.now().add(const Duration(days: 4));

    await controller.updateTask(task(dueDate: newDueDate));

    expect(notifications.cancelledIds, [4101]);
    expect(notifications.scheduledIds, [4101, 4101]);
    expect(
      notifications.scheduledTimes.last,
      newDueDate.subtract(const Duration(hours: 1)),
    );
  });

  test('task deletion cancels once and cannot be rescheduled', () async {
    final notifications = _RecordingNotificationService();
    final crops = CropController.inMemory(crops: [crop()], samples: false);
    final controller = CropTaskController.inMemory(
      cropController: crops,
      tasks: [task()],
      generateTasks: false,
      notificationService: notifications,
    );
    await controller.reschedulePendingNotifications();

    await controller.deleteTask('task-1');
    await controller.reschedulePendingNotifications();

    expect(notifications.cancelledIds, [4101]);
    expect(notifications.scheduledIds, [4101]);
    expect(controller.taskById('task-1'), isNull);
  });

  test(
    'concurrent reschedule calls share one deterministic operation',
    () async {
      final notifications = _RecordingNotificationService()
        ..scheduleGate = Completer<void>();
      final crops = CropController.inMemory(crops: [crop()], samples: false);
      final controller = CropTaskController.inMemory(
        cropController: crops,
        tasks: [task()],
        generateTasks: false,
        notificationService: notifications,
      );

      final first = controller.reschedulePendingNotifications();
      final second = controller.reschedulePendingNotifications();
      await Future<void>.delayed(Duration.zero);
      expect(notifications.scheduledIds, [4101]);

      notifications.scheduleGate!.complete();
      await Future.wait([first, second]);
      await controller.reschedulePendingNotifications();

      expect(notifications.scheduledIds, [4101]);
    },
  );
}
