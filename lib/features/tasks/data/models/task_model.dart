import 'package:hive/hive.dart';

part 'task_model.g.dart';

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
  });
}
