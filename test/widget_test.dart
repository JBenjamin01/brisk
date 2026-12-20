import 'package:brisk/src/app/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('app boots and renders the home route', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: BriskApp()));
    await tester.pumpAndSettle();

    expect(find.text('Brisk'), findsOneWidget);
  });
}
