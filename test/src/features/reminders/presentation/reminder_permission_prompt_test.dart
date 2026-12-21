import 'package:brisk/src/features/reminders/presentation/reminder_permission_prompt.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/fake_reminders.dart';
import '../../../../helpers/pump_app.dart';

void main() {
  late FakeNotificationPermissions permissions;

  Future<void> pump(WidgetTester tester) async {
    await tester.pumpApp(
      const ReminderPermissionPrompt(child: Text('contenido')),
      permissions: permissions,
    );
    await tester.pumpAndSettle();
  }

  testWidgets('explains reminders before asking for the permission', (
    tester,
  ) async {
    permissions = FakeNotificationPermissions(ask: true);
    await pump(tester);

    expect(find.text('¿Activar recordatorios?'), findsOneWidget);

    await tester.tap(find.text('Activar'));
    await tester.pumpAndSettle();

    expect(permissions.requested, 1);
    expect(find.text('¿Activar recordatorios?'), findsNothing);
  });

  testWidgets('"Not now" remembers the answer without prompting', (
    tester,
  ) async {
    permissions = FakeNotificationPermissions(ask: true);
    await pump(tester);

    await tester.tap(find.text('Ahora no'));
    await tester.pumpAndSettle();

    expect(permissions.requested, 0);
    expect(permissions.dismissed, 1);
  });

  testWidgets('stays quiet when there is nothing to ask', (tester) async {
    permissions = FakeNotificationPermissions();
    await pump(tester);

    expect(find.text('¿Activar recordatorios?'), findsNothing);
    expect(find.text('contenido'), findsOneWidget);
  });
}
