import 'package:brisk/src/app/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('app boots in Spanish and renders the home route', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(child: BriskApp(locale: Locale('es'))),
    );
    await tester.pumpAndSettle();

    expect(find.text('Brisk'), findsOneWidget);
  });
}
