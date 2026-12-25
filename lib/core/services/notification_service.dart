import 'dart:convert';

import 'package:daily_focus_app/features/tasks/data/models/task_model.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Interface for task reminders; callers can substitute a fake implementation.
abstract interface class NotificationService {
  Future<void> init({void Function(String taskId)? onNotificationTap});
  Future<bool> requestPermissions();
  Future<void> scheduleTaskReminder(TaskModel task);
  Future<void> cancelTaskReminder(String taskId);
  Future<void> cancelAll();
  Future<void> rescheduleActiveTasks(
    Iterable<TaskModel> tasks, {
    bool notificationsEnabled = true,
  });
}

class NoopNotificationService implements NotificationService {
  const NoopNotificationService();
  @override
  Future<void> init({void Function(String taskId)? onNotificationTap}) async {}
  @override
  Future<bool> requestPermissions() async => false;
  @override
  Future<void> scheduleTaskReminder(TaskModel task) async {}
  @override
  Future<void> cancelTaskReminder(String taskId) async {}
  @override
  Future<void> cancelAll() async {}
  @override
  Future<void> rescheduleActiveTasks(
    Iterable<TaskModel> tasks, {
    bool notificationsEnabled = true,
  }) async {}
}

/// Stable FNV-1a over UTF-8, reduced to a positive Android-compatible ID.
/// Like every 31-bit hash, this may collide for different task IDs.
int notificationIdForTask(String taskId) {
  var hash = 0x811c9dc5;
  for (final byte in utf8.encode(taskId)) {
    hash = ((hash ^ byte) * 0x01000193) & 0xffffffff;
  }
  final id = hash & 0x7fffffff;
  return id == 0 ? 1 : id;
}

/// A due date already contains the date and time; the display string is ignored.
DateTime? reminderTimeForTask(TaskModel task, {DateTime? now}) {
  final due = task.dueDate;
  if (!task.isReminderEnabled ||
      task.isCompleted ||
      task.deletedAt != null ||
      due == null ||
      !due.isAfter(now ?? DateTime.now())) {
    return null;
  }
  return due;
}

class LocalNotificationService implements NotificationService {
  LocalNotificationService({
    FlutterLocalNotificationsPlugin? plugin,
    DateTime Function()? clock,
  }) : _plugin = plugin ?? FlutterLocalNotificationsPlugin(),
       _clock = clock ?? DateTime.now;
  final FlutterLocalNotificationsPlugin _plugin;
  final DateTime Function() _clock;
  bool _initialized = false;
  bool get _supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  Future<void> init({void Function(String taskId)? onNotificationTap}) async {
    tzdata.initializeTimeZones();
    try {
      final zone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(zone.identifier));
    } catch (_) {
      tz.setLocalLocation(tz.UTC);
    }
    if (!_supported) return;
    try {
      final result = await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
        onDidReceiveNotificationResponse: (response) {
          final payload = response.payload;
          if (payload != null && payload.isNotEmpty) {
            onNotificationTap?.call(payload);
          }
        },
      );
      // On iOS, false can mean no permissions were requested during initialization,
      // not that plugin initialization failed.
      _initialized =
          defaultTargetPlatform == TargetPlatform.iOS || result == true;
      if (_initialized) {
        try {
          final launch = await _plugin.getNotificationAppLaunchDetails();
          final payload = launch?.notificationResponse?.payload;
          if (launch?.didNotificationLaunchApp == true &&
              payload != null &&
              payload.isNotEmpty) {
            onNotificationTap?.call(payload);
          }
        } on MissingPluginException {
          // Launch details are unavailable.
        } on PlatformException {
          // Launch details are unavailable.
        } on UnimplementedError {
          // Launch details are unavailable.
        }
      }
    } on MissingPluginException {
      _initialized = false;
    } on PlatformException {
      _initialized = false;
    } on UnimplementedError {
      _initialized = false;
    }
  }

  @override
  Future<bool> requestPermissions() async {
    if (!_supported || !_initialized) return false;
    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        final android = _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        if (android == null) return false;
        final granted = await android.requestNotificationsPermission() ?? false;
        // Exact-alarm access is checked without prompting; scheduling falls back.
        try {
          await android.canScheduleExactNotifications();
        } on PlatformException {
          // Use inexact scheduling.
        } on MissingPluginException {
          // Use inexact scheduling.
        }
        return granted;
      }
      final ios = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      final result = await ios?.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
      return result ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    } on UnimplementedError {
      return false;
    }
  }

  Future<bool> _canScheduleExact() async {
    if (defaultTargetPlatform != TargetPlatform.android) return false;
    try {
      return await _plugin
              .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin
              >()
              ?.canScheduleExactNotifications() ??
          false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    } on UnimplementedError {
      return false;
    }
  }

  @override
  Future<void> scheduleTaskReminder(TaskModel task) async {
    if (!_supported || !_initialized) return;
    final due = reminderTimeForTask(task, now: _clock());
    if (due == null) {
      await cancelTaskReminder(task.id);
      return;
    }
    final id = notificationIdForTask(task.id);
    final when = tz.TZDateTime.from(due, tz.local);
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'task_reminders',
        'Task reminders',
        channelDescription: 'Reminders for scheduled tasks',
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(),
    );
    final exact = await _canScheduleExact();
    Future<void> schedule(AndroidScheduleMode mode) => _plugin.zonedSchedule(
      id: id,
      title: task.title,
      body: task.subtitle.isEmpty ? 'Task reminder' : task.subtitle,
      scheduledDate: when,
      notificationDetails: details,
      androidScheduleMode: mode,
      payload: task.id,
    );
    try {
      await schedule(
        exact
            ? AndroidScheduleMode.exactAllowWhileIdle
            : AndroidScheduleMode.inexactAllowWhileIdle,
      );
    } on PlatformException {
      if (!exact) rethrow;
      await schedule(AndroidScheduleMode.inexactAllowWhileIdle);
    } on MissingPluginException {
      return;
    } on UnimplementedError {
      return;
    }
  }

  @override
  Future<void> cancelTaskReminder(String taskId) async {
    if (!_supported || !_initialized) return;
    try {
      await _plugin.cancel(id: notificationIdForTask(taskId));
    } on MissingPluginException {
      return;
    } on UnimplementedError {
      return;
    }
  }

  @override
  Future<void> cancelAll() async {
    if (!_supported || !_initialized) return;
    try {
      await _plugin.cancelAll();
    } on MissingPluginException {
      return;
    } on UnimplementedError {
      return;
    }
  }

  @override
  Future<void> rescheduleActiveTasks(
    Iterable<TaskModel> tasks, {
    bool notificationsEnabled = true,
  }) async {
    if (!_supported || !_initialized) return;
    final all = tasks.toList();
    final activeIds = <String>{};
    if (notificationsEnabled) {
      for (final task in all) {
        if (reminderTimeForTask(task, now: _clock()) != null) {
          activeIds.add(task.id);
        }
      }
    }
    try {
      final pending = await _plugin.pendingNotificationRequests();
      for (final request in pending) {
        final payload = request.payload;
        if (payload != null &&
            request.id == notificationIdForTask(payload) &&
            !activeIds.contains(payload)) {
          await _plugin.cancel(id: request.id);
        }
      }
    } on MissingPluginException {
      return;
    } on UnimplementedError {
      return;
    }
    for (final task in all) {
      if (activeIds.contains(task.id)) {
        await scheduleTaskReminder(task);
      } else {
        await cancelTaskReminder(task.id);
      }
    }
  }
}
