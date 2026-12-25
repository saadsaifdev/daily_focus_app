import 'dart:convert';
import 'dart:math';
import 'package:hive/hive.dart';

part 'task_model.g.dart';

String newTaskItemId() =>
    '${DateTime.now().microsecondsSinceEpoch}-${Random().nextInt(1 << 32)}';

enum TaskRepeatRule {
  none,
  daily,
  weekly,
  monthly;

  static TaskRepeatRule parse(String? value) =>
      TaskRepeatRule.values
          .where((rule) => rule != none && rule.name == value)
          .firstOrNull ??
      none;
  String? get storedValue => this == none ? null : name;
  String get label => name[0].toUpperCase() + name.substring(1);
}

class SubtaskItem {
  const SubtaskItem({
    required this.id,
    required this.title,
    this.isCompleted = false,
  });
  final String id, title;
  final bool isCompleted;
  Map<String, dynamic> toMap() => {
    'id': id,
    'title': title,
    'isCompleted': isCompleted,
  };
  static SubtaskItem? fromMap(dynamic value) {
    if (value is! Map ||
        value['id'] is! String ||
        value['title'] is! String ||
        value['isCompleted'] is! bool) {
      return null;
    }
    return SubtaskItem(
      id: value['id'] as String,
      title: value['title'] as String,
      isCompleted: value['isCompleted'] as bool,
    );
  }

  static List<String> encode(List<SubtaskItem> items) =>
      items.map((item) => jsonEncode(item.toMap())).toList();
  static List<SubtaskItem> decode(List<String>? items) {
    final result = <SubtaskItem>[];
    for (final item in items ?? <String>[]) {
      try {
        final parsed = fromMap(jsonDecode(item));
        if (parsed != null) result.add(parsed);
      } on FormatException {
        continue;
      }
    }
    return result;
  }
}

const _unset = Object();

@HiveType(typeId: 0)
class TaskModel extends HiveObject {
  @HiveField(0)
  final String id;

  @HiveField(1)
  String title;

  @HiveField(2)
  String subtitle;

  @HiveField(3)
  String priority; // 'HIGH', 'MEDIUM', 'LOW'

  @HiveField(4)
  String category; // 'Work', 'Personal', 'Design', etc.

  @HiveField(5)
  String time;

  @HiveField(6)
  bool isCompleted;

  @HiveField(7)
  DateTime? dueDate;

  @HiveField(8)
  DateTime? createdAt;

  @HiveField(9)
  DateTime? deletedAt;

  @HiveField(10)
  List<String>? encodedSubtasks;

  @HiveField(11)
  String? repeatRule;

  @HiveField(12)
  bool? reminderEnabled;

  bool get isReminderEnabled => reminderEnabled ?? false;

  List<SubtaskItem> get subtasks => SubtaskItem.decode(encodedSubtasks);
  TaskRepeatRule get repeat => TaskRepeatRule.parse(repeatRule);

  TaskModel({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.priority,
    required this.category,
    required this.time,
    this.isCompleted = false,
    this.dueDate,
    this.createdAt,
    this.deletedAt,
    this.encodedSubtasks,
    this.repeatRule,
    this.reminderEnabled,
  });

  TaskModel copyWith({
    String? id,
    String? title,
    String? subtitle,
    String? priority,
    String? category,
    String? time,
    bool? isCompleted,
    Object? dueDate = _unset,
    Object? createdAt = _unset,
    Object? deletedAt = _unset,
    Object? encodedSubtasks = _unset,
    Object? repeatRule = _unset,
    Object? reminderEnabled = _unset,
  }) => TaskModel(
    id: id ?? this.id,
    title: title ?? this.title,
    subtitle: subtitle ?? this.subtitle,
    priority: priority ?? this.priority,
    category: category ?? this.category,
    time: time ?? this.time,
    isCompleted: isCompleted ?? this.isCompleted,
    dueDate: identical(dueDate, _unset) ? this.dueDate : dueDate as DateTime?,
    createdAt: identical(createdAt, _unset)
        ? this.createdAt
        : createdAt as DateTime?,
    deletedAt: identical(deletedAt, _unset)
        ? this.deletedAt
        : deletedAt as DateTime?,
    encodedSubtasks: identical(encodedSubtasks, _unset)
        ? this.encodedSubtasks
        : encodedSubtasks as List<String>?,
    repeatRule: identical(repeatRule, _unset)
        ? this.repeatRule
        : repeatRule as String?,
    reminderEnabled: identical(reminderEnabled, _unset)
        ? this.reminderEnabled
        : reminderEnabled as bool?,
  );
}
