import 'package:daily_focus_app/core/services/notification_service.dart';
import 'package:daily_focus_app/features/tasks/data/models/task_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TaskModel task({
    bool? reminderEnabled,
    bool completed = false,
    DateTime? deletedAt,
    DateTime? dueDate,
  }) => TaskModel(
    id: 'task',
    title: 'Focus',
    subtitle: '',
    priority: 'MEDIUM',
    category: 'WORK',
    time: 'legacy display',
    reminderEnabled: reminderEnabled,
    isCompleted: completed,
    deletedAt: deletedAt,
    dueDate: dueDate,
  );
  test('notification IDs are stable, positive and within 32-bit range', () {
    final first = notificationIdForTask('task-a');
    expect(first, notificationIdForTask('task-a'));
    expect(first, isNot(notificationIdForTask('task-b')));
    for (final value in ['', 'task-a', 'task-b', '☀️']) {
      expect(notificationIdForTask(value), inInclusiveRange(1, 0x7fffffff));
    }
  });
  test(
    'legacy null reminder flag defaults to disabled and copyWith can clear it',
    () {
      final legacy = task();
      expect(legacy.reminderEnabled, isNull);
      expect(legacy.isReminderEnabled, isFalse);
      expect(legacy.copyWith(reminderEnabled: true).isReminderEnabled, isTrue);
      expect(
        legacy
            .copyWith(reminderEnabled: true)
            .copyWith(reminderEnabled: null)
            .isReminderEnabled,
        isFalse,
      );
    },
  );
  test('reminder time uses future due date only for active enabled tasks', () {
    final now = DateTime(2026, 1, 1, 12);
    final future = DateTime(2026, 1, 1, 13, 45);
    expect(
      reminderTimeForTask(
        task(reminderEnabled: false, dueDate: future),
        now: now,
      ),
      isNull,
    );
    expect(
      reminderTimeForTask(
        task(reminderEnabled: null, dueDate: future),
        now: now,
      ),
      isNull,
    );
    expect(
      reminderTimeForTask(
        task(reminderEnabled: true, completed: true, dueDate: future),
        now: now,
      ),
      isNull,
    );
    expect(
      reminderTimeForTask(
        task(reminderEnabled: true, deletedAt: now, dueDate: future),
        now: now,
      ),
      isNull,
    );
    expect(reminderTimeForTask(task(reminderEnabled: true), now: now), isNull);
    expect(
      reminderTimeForTask(
        task(
          reminderEnabled: true,
          dueDate: now.subtract(const Duration(seconds: 1)),
        ),
        now: now,
      ),
      isNull,
    );
    expect(
      reminderTimeForTask(task(reminderEnabled: true, dueDate: now), now: now),
      isNull,
    );
    expect(
      reminderTimeForTask(
        task(reminderEnabled: true, dueDate: future),
        now: now,
      ),
      future,
    );
  });
}
