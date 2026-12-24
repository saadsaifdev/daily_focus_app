import 'package:daily_focus_app/features/tasks/logic/tasks_cubit/tasks_cubit.dart';
import 'package:daily_focus_app/features/tasks/presentation/widgets/task_extra_fields.dart';
import 'package:daily_focus_app/core/constants/constants.dart';
import 'package:daily_focus_app/features/tasks/logic/add_task_cubit/add_task_cubit.dart';
import 'package:daily_focus_app/features/tasks/data/models/task_model.dart';
import 'package:daily_focus_app/features/tasks/presentation/widgets/category_cards.dart';
import 'package:daily_focus_app/features/tasks/presentation/widgets/custom_text_field.dart';
import 'package:daily_focus_app/features/tasks/presentation/widgets/primary_button.dart';
import 'package:daily_focus_app/features/tasks/presentation/widgets/priority_card.dart';
import 'package:daily_focus_app/features/tasks/presentation/widgets/due_date_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

class AddTaskForm extends StatefulWidget {
  const AddTaskForm({super.key, this.initialDueDate});
  final DateTime? initialDueDate;

  @override
  State<AddTaskForm> createState() => _AddTaskFormState();
}

class _AddTaskFormState extends State<AddTaskForm> {
  final TextEditingController titleController = TextEditingController();
  final TextEditingController subtitleController = TextEditingController();

  DateTime? dueDate;
  bool reminderEnabled = false;
  TaskRepeatRule repeat = TaskRepeatRule.none;
  List<SubtaskItem> subtasks = [];
  String selectedPriority = 'MEDIUM';
  String selectedCategory = 'WORK';

  final GlobalKey<FormState> formKey = GlobalKey();
  AutovalidateMode autovalidateMode = AutovalidateMode.disabled;

  @override
  void initState() {
    super.initState();
    dueDate = widget.initialDueDate;
  }

  @override
  void dispose() {
    titleController.dispose();
    subtitleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: formKey,
      autovalidateMode: autovalidateMode,
      child: BlocBuilder<AddTaskCubit, AddTaskState>(
        builder: (context, state) {
          return AbsorbPointer(
            absorbing: state is AddTaskLoading,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: kPrimaryContainer,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      "New Focus Task",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.08),
                        shape: BoxShape.circle,
                      ),
                      child: IconButton(
                        onPressed: () {
                          Navigator.pop(context);
                        },
                        icon: const Icon(
                          Icons.close,
                          color: kOnSurfaceVariant,
                          size: 18,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 25),
                CustomTextField(
                  controller: titleController,
                  hintText: "Task Title",
                  validator: (value) {
                    if (value?.trim().isEmpty ?? true) {
                      return 'Task title is required';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  controller: subtitleController,
                  hintText: "Task Subtitle / Details",
                  maxLines: 3,
                ),
                const SizedBox(height: 25),
                Row(
                  children: [
                    const Text(
                      "PRIORITY",
                      style: TextStyle(
                        color: Colors.grey,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.1,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      "Required",
                      style: TextStyle(
                        color: kPrimaryContainer,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    PriorityCard(
                      label: "HIGH",
                      dotColor: const Color(0xFFFFB4AB),
                      selectedColor: const Color(0xFF93000A),
                      isSelected: selectedPriority == 'HIGH',
                      onTap: () {
                        setState(() {
                          selectedPriority = 'HIGH';
                        });
                      },
                    ),
                    const SizedBox(width: 8),
                    PriorityCard(
                      label: "MEDIUM",
                      dotColor: const Color(0xFF4EDEA3),
                      selectedColor: const Color(0xFF00A572),
                      isSelected: selectedPriority == 'MEDIUM',
                      onTap: () {
                        setState(() {
                          selectedPriority = 'MEDIUM';
                        });
                      },
                    ),
                    const SizedBox(width: 8),
                    PriorityCard(
                      label: "LOW",
                      dotColor: Colors.grey,
                      selectedColor: Colors.white.withValues(alpha: 0.15),
                      isSelected: selectedPriority == 'LOW',
                      onTap: () {
                        setState(() {
                          selectedPriority = 'LOW';
                        });
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Text(
                      "CATEGORY",
                      style: TextStyle(
                        color: Colors.grey,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.1,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      "Single choice",
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      CategoryCard(
                        onTap: () {
                          setState(() {
                            selectedCategory = 'WORK';
                          });
                        },
                        label: "Work",
                        icon: Icons.computer,
                        isSelected: selectedCategory == 'WORK',
                      ),
                      const SizedBox(width: 8),
                      CategoryCard(
                        onTap: () {
                          setState(() {
                            selectedCategory = 'PERSONAL';
                          });
                        },
                        label: "Personal",
                        icon: Icons.person_outline,
                        isSelected: selectedCategory == 'PERSONAL',
                      ),
                      const SizedBox(width: 8),
                      CategoryCard(
                        onTap: () {
                          setState(() {
                            selectedCategory = 'DESIGN';
                          });
                        },
                        label: "Design",
                        icon: Icons.palette_outlined,
                        isSelected: selectedCategory == 'DESIGN',
                      ),
                      const SizedBox(width: 8),
                      CategoryCard(
                        onTap: () {
                          setState(() {
                            selectedCategory = 'HEALTH';
                          });
                        },
                        label: "Health",
                        icon: Icons.favorite_border,
                        isSelected: selectedCategory == 'HEALTH',
                      ),
                      const SizedBox(width: 8),
                      CategoryCard(
                        onTap: () {
                          setState(() {
                            selectedCategory = 'READING';
                          });
                        },
                        label: "Reading",
                        icon: Icons.menu_book_outlined,
                        isSelected: selectedCategory == 'READING',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                DueDateSelector(
                  value: dueDate,
                  onChanged: (value) => setState(() {
                    dueDate = value;
                    if (value == null) {
                      repeat = TaskRepeatRule.none;
                      reminderEnabled = false;
                    }
                  }),
                ),
                TaskExtraFields(
                  dueDate: dueDate,
                  reminderEnabled: reminderEnabled,
                  onReminderChanged: (value) =>
                      setState(() => reminderEnabled = value),
                  requestReminderPermission: context
                      .read<TasksCubit>()
                      .notifications
                      .requestPermissions,
                  repeat: repeat,
                  subtasks: subtasks,
                  onRepeatChanged: (value) => setState(() => repeat = value),
                  onSubtasksChanged: (value) =>
                      setState(() => subtasks = value),
                ),
                const SizedBox(height: 30),
                PrimaryButton(
                  isLoading: state is AddTaskLoading,
                  title: "Task Scheduled",
                  icon: Icons.arrow_forward,
                  onTap: () {
                    if (formKey.currentState!.validate()) {
                      TaskModel newTask = TaskModel(
                        id: DateTime.now().millisecondsSinceEpoch.toString(),
                        title: titleController.text.trim(),
                        subtitle: subtitleController.text.trim(),
                        priority: selectedPriority,
                        category: selectedCategory,
                        time: DateFormat(
                          'h:mm a',
                          'en_US',
                        ).format(dueDate ?? DateTime.now()),
                        dueDate: dueDate,
                        reminderEnabled: reminderEnabled,
                        repeatRule: repeat.storedValue,
                        encodedSubtasks: SubtaskItem.encode(subtasks),
                        createdAt: DateTime.now(),
                      );
                      context.read<AddTaskCubit>().addTask(newTask);
                    } else {
                      setState(() {
                        autovalidateMode = AutovalidateMode.always;
                      });
                    }
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
