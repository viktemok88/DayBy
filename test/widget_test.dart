import 'package:dayby/app/dayby_app.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fakes.dart';

void main() {
  testWidgets('Shell switches theme and localizes the settings page', (
    tester,
  ) async {
    final values = MemoryValues();
    await tester.pumpWidget(
      DayByApp(values: values, reminders: TestReminders()),
    );
    await tester.pumpAndSettle();
    expect(find.text('Задачи на сегодня'), findsOneWidget);
    await tester.tap(find.byTooltip('Открыть настройки'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Светлая'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.light,
    );

    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Кыргызча').last);
    await tester.pumpAndSettle();
    expect(find.text('Жөндөөлөр'), findsOneWidget);
    expect(find.text('Көрүнүшү'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
