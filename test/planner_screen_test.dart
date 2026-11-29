import 'package:dayby/features/planner/data/planner_models.dart';
import 'package:dayby/features/planner/data/planner_repository.dart';
import 'package:dayby/features/planner/planner_view_model.dart';
import 'package:dayby/features/planner/ui/planner_screen.dart';
import 'package:dayby/l10n/generated/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fakes.dart';

void main() {
  testWidgets('Create and complete tasks, then reload the saved list', (
    tester,
  ) async {
    final values = MemoryValues();
    final repository = LocalPlannerRepository(values);

    Future<PlannerViewModel> openPlanner() async {
      final planner = PlannerViewModel(repository);
      addTearDown(planner.dispose);
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('ru'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: Scaffold(
            body: ListenableBuilder(
              listenable: planner,
              builder: (_, _) => PlannerScreen(planner: planner),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return planner;
    }

    Future<void> addTitle(String title, String button) async {
      await tester.enterText(find.byType(TextFormField), title);
      await tester.tap(find.widgetWithText(FilledButton, button));
      await tester.pumpAndSettle();
    }

    final original = await openPlanner();
    expect(find.text('Пока нет списков'), findsOneWidget);
    await tester.tap(find.text('Создать список'));
    await tester.pumpAndSettle();
    await addTitle('Учёба', 'Создать');

    await tester.tap(find.text('Добавить задачу'));
    await tester.pumpAndSettle();
    await addTitle('   ', 'Добавить');
    expect(find.text('Введи название'), findsOneWidget);
    await addTitle('Прочитать главу', 'Добавить');

    await tester.tap(find.text('Добавить задачу'));
    await tester.pumpAndSettle();
    await addTitle('Написать конспект', 'Добавить');
    await tester.tap(find.text('Прочитать главу'));
    await tester.pumpAndSettle();
    expect(original.progress.percent, 50);
    expect(find.text('1 из 2'), findsOneWidget);

    final reloaded = await openPlanner();
    expect(find.text('Учёба'), findsOneWidget);
    expect(
      find.widgetWithText(CheckboxListTile, 'Написать конспект'),
      findsOneWidget,
    );
    expect(reloaded.progress.percent, 50);
    await tester.tap(find.text('Прочитать главу'));
    await tester.pumpAndSettle();
    expect(reloaded.progress.percent, 0);
  });

  test('Loads v1 without altering it and serializes pending edits', () async {
    const v1 =
        '[{"id":1,"title":"Work","tasks":[{"id":1,"title":"Old","completed":true}]}]';
    final values = MemoryValues()..records['dayby.planner.v1'] = v1;
    final date = DateTime(2026, 11, 28);
    final repository = LocalPlannerRepository(values);
    final planner = PlannerViewModel(repository, now: () => date);
    addTearDown(planner.dispose);
    await planner.reload();

    expect(planner.progress.percent, 100);
    expect(planner.tasks.single.completedOn, isNull);
    final created = await Future.wait([
      planner.addTask(1, 'Today', due: date),
      planner.addHabit('Read'),
      planner.addTask(1, 'Next'),
    ]);
    expect(created, everyElement(isTrue));
    expect(planner.tasks.map((task) => task.id), [1, 2, 3]);
    expect(planner.tasksOn(date).single.title, 'Today');

    expect(
      await planner.editTask(
        1,
        2,
        title: 'Updated',
        priority: TaskPriority.high,
        status: TaskStatus.doing,
        due: date,
      ),
      isTrue,
    );
    expect(await planner.setTaskCompleted(1, 2, true), isTrue);
    expect(
      await planner.setHabitCompleted(1, DateTime(2026, 11, 27), true),
      isTrue,
    );
    expect(await planner.setHabitCompleted(1, date, true), isTrue);
    expect(planner.habits.single.streak(date), 2);

    values.failWrites = true;
    expect(await planner.deleteTask(1, 2), isFalse);
    expect(planner.tasksOn(date).single.title, 'Updated');
    values.failWrites = false;
    expect(await planner.deleteTask(1, 3), isTrue);
    final reloaded = await repository.load();
    expect(reloaded.lists.single.tasks.last.completedOn, date);
    expect(reloaded.lists.single.tasks.last.priority, TaskPriority.high);
    expect(reloaded.habits.single.streak(date), 2);
    expect(values.records['dayby.planner.v1'], v1);
    values.failWrites = true;
    expect(await planner.deleteList(1), isFalse);
    expect(await planner.deleteHabit(1), isFalse);
    expect(planner.habits, hasLength(1));
    expect(planner.lists, hasLength(1));
    values.failWrites = false;
    await Future.wait([planner.deleteList(1), planner.deleteHabit(1)]);
    final cleared = await repository.load();
    expect(cleared.lists, isEmpty);
    expect(cleared.habits, isEmpty);
  });
}
