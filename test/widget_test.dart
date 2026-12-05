import 'dart:io';

import 'package:daily_focus_app/constants.dart';
import 'package:daily_focus_app/cubits/add_task_cubit/add_task_cubit.dart';
import 'package:daily_focus_app/main.dart';
import 'package:daily_focus_app/model/task_model.dart';
import 'package:daily_focus_app/widgets/add_task_form.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';

void main() {
  late Box<TaskModel> box;

  setUp(() async {
    final hiveDirectory = await Directory.systemTemp.createTemp('focus_test_');
    addTearDown(() async {
      await Hive.close();
      await hiveDirectory.delete(recursive: true);
    });
    Hive.init(hiveDirectory.path);
    Hive.registerAdapter(TaskModelAdapter());
    box = await Hive.openBox<TaskModel>(kTaskBox);
  });

  testWidgets('Adding a task saves it to Hive and updates the list', (
    tester,
  ) async {
    await tester.pumpWidget(const DailyFocusApp());
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();

    final submit = find.text('Task Scheduled');
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(find.text('Task title is required'), findsOneWidget);
    expect(box.isEmpty, isTrue);

    final titleField = find.byType(TextFormField).first;
    await tester.ensureVisible(titleField);
    await tester.enterText(titleField, 'Review notes');
    await tester.ensureVisible(submit);
    final cubit = tester.element(find.byType(AddTaskForm)).read<AddTaskCubit>();
    await tester.runAsync(() async {
      final saved = cubit.stream.firstWhere((state) => state is AddTaskSuccess);
      await tester.tap(submit);
      await saved.timeout(const Duration(seconds: 5));
    });
    await tester.pumpAndSettle();

    expect(find.byType(AddTaskForm), findsNothing);
    expect(find.text('Review notes'), findsOneWidget);
    expect(box.values.single.title, 'Review notes');
  });
}
