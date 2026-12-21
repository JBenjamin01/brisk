import 'package:brisk/src/features/reminders/application/reminder_providers.dart';
import 'package:brisk/src/features/reminders/domain/reminder_settings.dart';
import 'package:brisk/src/features/reminders/domain/sound_importer.dart';
import 'package:brisk/src/features/reminders/presentation/reminders_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/fake_reminders.dart';
import '../../../../helpers/pump_app.dart';

void main() {
  late FakeNotificationPermissions permissions;

  setUp(() => permissions = FakeNotificationPermissions());

  late FakeSoundImporter importer;

  setUp(() => importer = FakeSoundImporter());

  Future<ProviderContainer> pump(WidgetTester tester) async {
    await tester.pumpApp(
      const RemindersScreen(),
      permissions: permissions,
      overrides: [soundImporterProvider.overrideWithValue(importer)],
    );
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

  group('sound', () {
    Future<void> openSounds(WidgetTester tester) async {
      await tester.tap(find.text('Sonido'));
      await tester.pumpAndSettle();
    }

    testWidgets('defaults to the car key', (tester) async {
      await pump(tester);

      expect(find.text('Llave del auto'), findsOneWidget);
    });

    testWidgets('picking a bundled sound saves it and plays a sample', (
      tester,
    ) async {
      final container = await pump(tester);
      final scheduler =
          container.read(reminderSchedulerProvider) as FakeReminderScheduler;

      await openSounds(tester);
      await tester.tap(find.text('Campanita'));
      await tester.pumpAndSettle();

      expect(
        container.read(reminderSettingsProvider).value?.sound,
        ReminderSound.bell,
      );
      expect(scheduler.previews, 1);
    });

    testWidgets('imports a sound from the files', (tester) async {
      importer.result = const CustomSound(uri: 'content://m/1', name: 'Bocina');
      final container = await pump(tester);

      await openSounds(tester);
      await tester.tap(find.text('Desde mis archivos…'));
      await tester.pumpAndSettle();

      final settings = container.read(reminderSettingsProvider).value!;
      expect(settings.sound, ReminderSound.custom);
      expect(settings.customSound?.name, 'Bocina');
      expect(importer.lastKind, SoundKind.notification);
      expect(find.text('Bocina'), findsOneWidget);
    });

    testWidgets('cancelling the file picker changes nothing', (tester) async {
      final container = await pump(tester);

      await openSounds(tester);
      await tester.tap(find.text('Desde mis archivos…'));
      await tester.pumpAndSettle();

      expect(importer.imports, 1);
      expect(
        container.read(reminderSettingsProvider).value?.sound,
        ReminderSound.carKey,
      );
    });

    testWidgets('explains when the phone is too old', (tester) async {
      importer.error = const SoundImportUnsupported();
      await pump(tester);

      await openSounds(tester);
      await tester.tap(find.text('Desde mis archivos…'));
      await tester.pumpAndSettle();

      expect(
        find.text('Los sonidos propios necesitan Android 10 o superior.'),
        findsOneWidget,
      );
    });
  });

  group('alarm mode', () {
    Finder alarmSwitch() => find.widgetWithText(SwitchListTile, 'Modo alarma');

    Future<void> turnOn(WidgetTester tester) async {
      await tester.scrollUntilVisible(alarmSwitch(), 100);
      await tester.tap(alarmSwitch());
      await tester.pumpAndSettle();
    }

    testWidgets('is off by default and hides the alarm sound', (tester) async {
      await pump(tester);
      await tester.scrollUntilVisible(alarmSwitch(), 100);

      expect(tester.widget<SwitchListTile>(alarmSwitch()).value, isFalse);
      expect(find.text('Sonido de alarma'), findsNothing);
    });

    testWidgets('turning it on saves it and rings a sample alarm', (
      tester,
    ) async {
      final container = await pump(tester);
      final scheduler =
          container.read(reminderSchedulerProvider) as FakeReminderScheduler;

      await turnOn(tester);

      expect(container.read(reminderSettingsProvider).value?.alarmMode, isTrue);
      expect(scheduler.previews, 1);
      expect(scheduler.lastPreviewAlarm, isTrue);
      expect(find.text('Despertador'), findsOneWidget);
    });

    testWidgets('picking an alarm sound saves it', (tester) async {
      final container = await pump(tester);
      await turnOn(tester);

      await tester.tap(find.text('Sonido de alarma'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Digital'));
      await tester.pumpAndSettle();

      expect(
        container.read(reminderSettingsProvider).value?.alarmSound,
        AlarmSound.digital,
      );
    });

    testWidgets('imports an alarm from the files', (tester) async {
      importer.result = const CustomSound(uri: 'content://m/2', name: 'Sirena');
      final container = await pump(tester);
      await turnOn(tester);

      await tester.tap(find.text('Sonido de alarma'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Desde mis archivos…'));
      await tester.pumpAndSettle();

      final settings = container.read(reminderSettingsProvider).value!;
      expect(importer.lastKind, SoundKind.alarm);
      expect(settings.alarmSound, AlarmSound.custom);
      expect(settings.customAlarm?.name, 'Sirena');
      expect(settings.customSound, isNull);
    });

    testWidgets('"Try a reminder" rings as an alarm while it is on', (
      tester,
    ) async {
      final container = await pump(tester);
      final scheduler =
          container.read(reminderSchedulerProvider) as FakeReminderScheduler;
      await turnOn(tester);

      await tester.scrollUntilVisible(find.text('Probar aviso'), 100);
      await tester.tap(find.text('Probar aviso'));
      await tester.pump();

      expect(scheduler.previews, 2);
      expect(scheduler.lastPreviewAlarm, isTrue);
    });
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

    await tester.scrollUntilVisible(find.text('Permitir'), 100);
    await tester.ensureVisible(find.text('Permitir'));
    await tester.pumpAndSettle();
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
