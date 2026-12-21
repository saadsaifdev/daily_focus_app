enum TaskPriority {
  high,
  medium,
  low;

  static TaskPriority fromStoredString(String? value) {
    switch (value?.trim().toUpperCase()) {
      case 'HIGH':
        return TaskPriority.high;
      case 'LOW':
        return TaskPriority.low;
      case 'MEDIUM':
      default:
        return TaskPriority.medium;
    }
  }

  String get storedValue => name.toUpperCase();
}

enum TaskStatusFilter {
  all,
  pending,
  completed;

  static TaskStatusFilter fromStoredString(String? value) =>
      TaskStatusFilter.values
          .where((option) => option.name == value?.trim().toLowerCase())
          .firstOrNull ??
      TaskStatusFilter.all;
}

enum TaskSortOption {
  newest,
  oldest,
  dueDate,
  priority;

  static TaskSortOption fromStoredString(String? value) =>
      TaskSortOption.values
          .where(
            (option) =>
                option.name.toLowerCase() == value?.trim().toLowerCase(),
          )
          .firstOrNull ??
      TaskSortOption.newest;
}
