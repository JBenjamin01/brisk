import 'package:brisk/src/features/reminders/application/reminder_providers.dart';
import 'package:brisk/src/features/reminders/domain/reminder_settings.dart';
import 'package:brisk/src/features/reminders/presentation/reminders_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/fake_reminders.dart';
import '../../../../helpers/pump_app.dart';

void main() {
  late FakeNotificationPermissions permissions;

  setUp(() => permissions = FakeNotificationPermissions());

  Future<ProviderContainer> pump(WidgetTester tester) async {
    await tester.pumpApp(const RemindersScreen(), permissions: permissions);
    await tester.pumpAndSettle();
    return ProviderScope.containerOf(
      tester.element(find.byType(RemindersScreen)),
    );
  }

  testWidgets('shows the defaults', (tester) async {
    await pump(tester);

    expect(
      tester.widget<SwitchListTile>(find.byType(SwitchListTile).first).value,
      isTrue,
    );
    expect(find.text('8:00'), findsOneWidget);
    expect(
      find.text('Sin este permiso, Android puede retrasarlos hasta una hora.'),
      findsOneWidget,
    );
  });

  testWidgets('turning reminders off is saved', (tester) async {
    final container = await pump(tester);

    await tester.tap(find.byType(SwitchListTile).first);
    await tester.pumpAndSettle();

    expect(container.read(reminderSettingsProvider).value?.enabled, isFalse);
  });

  testWidgets(
    'the day-before reminder is off by default and can be turned on',
    (tester) async {
      final container = await pump(tester);
      final dayBefore = find.widgetWithText(
        SwitchListTile,
        'Avisar también un día antes',
      );
      expect(tester.widget<SwitchListTile>(dayBefore).value, isFalse);

      await tester.tap(dayBefore);
      await tester.pumpAndSettle();

      expect(container.read(reminderSettingsProvider).value?.dayBefore, isTrue);
    },
  );

  testWidgets('picking a vibration saves it and shows a sample', (
    tester,
  ) async {
    final container = await pump(tester);
    final scheduler =
        container.read(reminderSchedulerProvider) as FakeReminderScheduler;
    expect(find.text('La del celular'), findsOneWidget);

    await tester.tap(find.text('Vibración'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Insistente'));
    await tester.pumpAndSettle();

    expect(
      container.read(reminderSettingsProvider).value?.vibration,
      ReminderVibration.insistent,
    );
    expect(find.text('Insistente'), findsOneWidget);
    expect(scheduler.previews, 1);
  });

  testWidgets('"Try a reminder" shows a sample', (tester) async {
    final container = await pump(tester);
    final scheduler =
        container.read(reminderSchedulerProvider) as FakeReminderScheduler;

    await tester.scrollUntilVisible(find.text('Probar aviso'), 100);
    await tester.tap(find.text('Probar aviso'));
    await tester.pump();

    expect(scheduler.previews, 1);
  });

  testWidgets('asks for exact alarms from the "Allow" button', (tester) async {
    await pump(tester);

    await tester.tap(find.text('Permitir'));
    await tester.pump();

    expect(permissions.exactRequests, 1);
  });

  testWidgets('hides the button once exact alarms are allowed', (tester) async {
    permissions.current = (notifications: true, exactAlarms: true);
    await pump(tester);

    expect(find.text('Permitir'), findsNothing);
    expect(find.text('Los avisos llegan a la hora exacta.'), findsOneWidget);
  });

  testWidgets('warns when notifications are off and opens settings', (
    tester,
  ) async {
    permissions.current = (notifications: false, exactAlarms: false);
    await pump(tester);

    expect(
      find.text(
        'Las notificaciones de Brisk están desactivadas en este celular.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Abrir ajustes'));
    await tester.pump();

    expect(permissions.settingsOpened, 1);
  });

  testWidgets('picking a time saves it', (tester) async {
    final container = await pump(tester);

    await tester.tap(find.text('Hora del aviso'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byTooltip('Cambiar al modo de introducción de texto'),
    );
    await tester.pumpAndSettle();
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), '7');
    await tester.enterText(fields.at(1), '30');
    await tester.tap(find.text('ACEPTAR'));
    await tester.pumpAndSettle();

    final saved = container.read(reminderSettingsProvider).value!;
    expect((saved.hour, saved.minute), (7, 30));
  });
}
