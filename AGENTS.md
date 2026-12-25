# AGENTS.md — daily_focus_app

## 1. Project Overview
A Flutter daily task management app evolving from a course project into a **Junior Flutter Developer portfolio project**.
Goals: clean state management, safe local persistence, testable business logic, polished UX, and real engineering practices I can explain in interviews.

## 2. Current Tech Stack & Verified State
- **Framework:** Flutter & Dart
- **State Management:** `flutter_bloc` (Cubit)
- **Local Storage:** `hive` / `hive_flutter`
- **Local Notifications:** `flutter_local_notifications`, `timezone`, and `flutter_timezone`
- **Date/Time Formatting:** `intl: ^0.20.2` (`DateFormat('h:mm a', 'en_US')`)
- **Current `TaskModel`** (`lib/features/tasks/data/models/task_model.dart`, `typeId: 0`, extends `HiveObject`):
  - `@HiveField(0) final String id`
  - `@HiveField(1) String title`
  - `@HiveField(2) String subtitle`
  - `@HiveField(3) String priority` (`'HIGH'`, `'MEDIUM'`, `'LOW'`)
  - `@HiveField(4) String category` (`'Work'`, `'Personal'`, `'Design'`, etc.)
  - `@HiveField(5) String time` (formatted string like `"5:20 PM"`)
  - `@HiveField(6) bool isCompleted` (default `false`)
  - `@HiveField(7) DateTime? dueDate`
  - `@HiveField(8) DateTime? createdAt`
  - `@HiveField(9) DateTime? deletedAt`
  - `@HiveField(10) List<String>? encodedSubtasks` (JSON-encoded `SubtaskItem` entries)
  - `@HiveField(11) String? repeatRule` (`null`, `daily`, `weekly`, `monthly`; parsed with `TaskRepeatRule`)
  - `@HiveField(12) bool? reminderEnabled` (`null` defaults to disabled)
- **Task box:** `kTaskBox` in `lib/core/constants/constants.dart`.
- **Settings box:** `settings_box`, managed by `SettingsService`, stores `weekStartDay` (Saturday, Sunday, Monday; default Monday), `calendarMonthView` (default `false`, Week), and `notificationsEnabled` (default `true`).
- **Latest verification baseline:** `flutter analyze` reported no issues and `flutter test` passed 57 tests on the merged code.

> Planned packages (e.g., Firebase) are **not guaranteed installed yet**. Always inspect `pubspec.yaml` before using or assuming any package.

## 3. Current Structure (As-Is)
Inspect actual files before editing; do NOT assume planned folders already exist.
```text
lib/
├── core/
│   ├── constants/constants.dart
│   ├── services/              # settings_service.dart, notification_service.dart
│   └── theme/app_theme.dart
├── features/tasks/
│   ├── data/models/           # task_model.dart, task_model.g.dart, task_options.dart
│   ├── data/repositories/     # task_repository.dart
│   ├── logic/                 # add_task_cubit/, tasks_cubit/
│   └── presentation/
│       ├── views/             # tasks_view.dart, calendar_view.dart,
│       │                      # settings_view.dart, trash_view.dart
│       └── widgets/           # task_card.dart, tasks_view_body.dart,
│                              # add_task_form.dart, add_task_bottom_sheet.dart,
│                              # edit_task_bottom_sheet.dart, task_extra_fields.dart,
│                              # task_sheet_handle.dart, due_date_selector.dart,
│                              # dismissible_task_card.dart, confirm_delete_dialog.dart,
│                              # task_snackbar.dart, and shared UI widgets
├── main.dart
└── simple_bloc_observer.dart
test/
├── notification_service_test.dart
├── notification_wiring_test.dart
├── phase_3a_test.dart
├── phase_3_calendar_settings_test.dart
├── phase_3_subtasks_recurring_test.dart
├── trash_test.dart
├── task_filters_test.dart
├── task_foundation_test.dart
└── widget_test.dart
android/app/                  # build.gradle.kts, src/main/AndroidManifest.xml
ios/                          # Runner/AppDelegate.swift, Runner.xcodeproj/project.pbxproj, Podfile.lock
```

## 4. Target Architecture (Planned — Migrate Gradually)
Use a lightweight **Feature-first** structure (do NOT introduce heavy multi-layer Clean Architecture boilerplate unless explicitly requested):
```text
lib/
├── core/
│   ├── constants/        # kTaskBox, shared constants
│   ├── theme/            # Centralized colors and ThemeData
│   ├── services/         # Settings and notification services
│   └── utils/            # Planned shared helpers and validators
├── features/
│   ├── tasks/
│   │   ├── data/
│   │   │   ├── models/       # TaskModel (+ .g.dart), enums (priority/sort/status)
│   │   │   └── repositories/ # TaskRepository (single gateway to Hive box)
│   │   ├── logic/
│   │   │   ├── tasks_cubit/
│   │   │   └── add_task_cubit/
│   │   └── presentation/
│   │       ├── views/        # tasks_view, search_tasks_view, calendar_view
│   │       └── widgets/      # Reusable cards, filters, forms, bottom sheets
│   └── auth/                 # Deferred (Firebase Auth)
├── main.dart
└── simple_bloc_observer.dart
```
Do NOT move or reorganize files outside the scope of the current requested step.

## 5. Architecture & Data Flow Rules
- **Single Source of Truth:** Hold `allTasks` (loaded from Hive/Repository) plus active view state (`searchQuery`, `statusFilter`, `categoryFilter`, `priorityFilter`, `sortOption`, `selectedDate`). Derive `visibleTasks` through one pure filtering/sorting function so Search, Filter, Order, and Calendar compose cleanly without conflicting lists.
- **Repository boundary (Phase 1+):** Keep direct `Hive.box` calls inside `TaskRepository` so Cubits manage state/logic and remain easy to unit test.
- **Safe Hive evolution (Backward Compatibility):**
  - Never delete or renumber existing `@HiveField(0..12)`.
  - Add future fields as **nullable** at unused indices.
  - Never sort chronologically or filter dates using the formatted `time` string (`"5:20 PM"`). Keep displaying legacy `time` strings safely when `dueDate` is `null`.
- **CRUD persistence:** Mutate existing `HiveObject` instances in place, call `save()`/`delete()`, and trigger `fetchAllTasks()` **once** per successful change (avoid duplicate refreshes in listeners + callbacks).
- **Type safety:** Prefer enums for priority, status, and sort options with safe fallback mapping from legacy stored strings.

## 6. Project Roadmap (Work One Phase & Branch at a Time)
Do NOT implement future phases proactively. Update `[ ]` -> `[x]` only after a phase is verified and committed.
- **[x] Phase 0 — Baseline Lock:** Confirm `subtitle` displays on `TaskCard`, pass `flutter analyze && flutter test`, commit current baseline, add this `AGENTS.md`.
- **[x] Phase 1 — Foundation:** Fix translucent background on `edit_task_bottom_sheet.dart`; add nullable `dueDate` and `createdAt` to `TaskModel` + regenerate adapter; introduce `TaskRepository` and enums; migrate gradually to the target folder structure.
- **[x] Phase 2 — Search, Filter & Order:** Add status/category/priority filter bar, functional `Order` menu, dedicated `Search` view (reusing `TaskCard`), custom empty states, and unit/widget tests for filter/sort logic.
- **[x] Phase 3 — Calendar & UX Polish:** Calendar, settings, Trash / Undo Delete, centralized `ThemeData`, subtasks, and recurring tasks.
- **[x] Phase 4 — Local Notifications:** `Remind me`, global settings, task lifecycle synchronization, notification tap handling, and native Android/iOS setup. Merged to `main` via `d2479ae` from `feat/local-notifications` (`1cda54f`, `6e7cf81`, `f425d9c`, `7902a29`).
- **[ ] Phase 5 — Authentication (Deferred — Real Firebase Auth):** Login, Register, validation, `authStateChanges`, logout, and per-user task storage isolation. *(Do NOT build fake local password auth pretending to be secure.)*
- **[ ] Phase 6 — Portfolio Polish:** Clean Git history, thorough `README.md` (screenshots/GIF, architecture, features, setup), and interview walkthrough notes.

### Phase 4 Verification & Follow-up
- **Key files:** `lib/core/services/notification_service.dart`, `lib/core/services/settings_service.dart`, `lib/features/tasks/data/models/task_model.dart` / `task_model.g.dart`, `lib/features/tasks/logic/add_task_cubit/add_task_cubit.dart`, `lib/features/tasks/logic/tasks_cubit/tasks_cubit.dart`, and `lib/main.dart`.
- **UI and native files:** `lib/features/tasks/presentation/views/settings_view.dart`; `lib/features/tasks/presentation/widgets/` (`add_task_bottom_sheet.dart`, `add_task_form.dart`, `edit_task_bottom_sheet.dart`, `task_extra_fields.dart`, `task_card.dart`, `dismissible_task_card.dart`, `tasks_view_body.dart`); `android/app/build.gradle.kts`, `android/app/src/main/AndroidManifest.xml`, `ios/Runner/AppDelegate.swift`, `ios/Runner.xcodeproj/project.pbxproj`, and `ios/Podfile.lock`.
- **Notification tests:** `test/notification_service_test.dart` and `test/notification_wiring_test.dart`.
- **Automated:** `flutter analyze` passed with no issues; all 57 automated tests passed on the merged code.
- **iOS Simulator:** Verified no early permission prompt and preservation of existing tasks; disabled `Remind me` and helper text without `dueDate`; past-time warning; bell without overflow; foreground and background delivery; Cold Tap opening `Edit Focus Task` after fix `7902a29` (iOS initialization succeeds when lazy permissions return `false`); clearing `dueDate` disables `Remind me` and hides the bell.
- **Android Emulator:** Basic check on `Medium_Phone_API_36` (API 36): clean launch without an early permission prompt, and the runtime permission dialog appeared when enabling `Remind me`.
- **Pending:** Physical Android testing (Cold Tap, exact/inexact alarms, Doze, and `--release` smoothness) when a USB Type-C cable is available; show the `Notification permission denied` SnackBar above bottom sheets.
- **Not yet verified individually:** iOS permission-denied flow; background Warm Tap; cancel/reschedule on completion, Trash, Undo and restore; recurring reminder inheritance and active-card bell visibility; and the global Settings `Task Reminders` toggle end-to-end.

## 7. Collaboration & Workflow
- **Focused execution:** You may edit files and write code directly to complete the **explicitly requested task/phase**, keeping changes minimal, clean, and consistent with the project architecture.
- **No destructive or out-of-scope edits:** Do NOT delete files, refactor unrelated code, change UI layouts, or jump into future phases without explicit approval.
- **Explain the *what* and *why*:** After making changes, briefly summarize which files were modified, why the approach was chosen, and any trade-offs or edge cases so I can review and fully understand the code.
- **Plan first for larger changes:** For multi-file tasks or architectural changes, outline a short step-by-step plan before editing.
- **Mentor mode on request:** If I explicitly say `"explain only"` or `"mentor mode"`, switch to hints and code review without editing files.

## 8. Coding Conventions
- Direct declared package imports only (no undeclared transitive imports).
- Use `DateFormat('h:mm a', 'en_US')` for consistent `time` display formatting.
- Use `Color.withValues(alpha: ...)` instead of deprecated `withOpacity`.
- Reuse existing UI widgets (`TaskCard`, `CustomTextField`, `PrimaryButton`) instead of duplicating layouts.
- Keep `TaskModel` edits synchronized with `task_model.g.dart` via `build_runner` (never edit `*.g.dart` by hand).

## 9. Verification Commands
- Install deps: `flutter pub get`
- Format modified files only: `dart format <modified_files>`
- Static analysis: `flutter analyze`
- Run tests: `flutter test`
- Codegen (only when `build_runner` is configured and Hive model changes): `dart run build_runner build --delete-conflicting-outputs`

## 10. Guardrails
- **Inspect first:** Check relevant files, `pubspec.yaml`, `test/`, and `git status` before proposing or applying edits.
- **Ask for approval before:** running terminal commands, adding/removing dependencies, running `build_runner`, moving/deleting files, or changing existing UI layouts (unless explicitly authorized for the current task).
- **Never do:**
  - Do NOT run `git add`, `git commit`, `git push`, `git reset`, or `git checkout`.
  - Do NOT include or modify `devtools_options.yaml` (keep it untracked).
  - Do NOT manually edit `*.g.dart` files.
  - Do NOT replace `Cubit` or `Hive` without explicit approval.
  - Do NOT store secrets, tokens, or private credentials in code, docs, or this file.
