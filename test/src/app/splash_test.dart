import 'package:brisk/src/app/brisk_mark.dart';
import 'package:brisk/src/app/splash.dart';
import 'package:brisk/src/app/theme.dart';
import 'package:brisk/src/l10n/l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<void> pumpSplash(WidgetTester tester) => tester.pumpWidget(
    const MaterialApp(
      locale: Locale('es'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: briskLocales,
      home: BriskSplash(),
    ),
  );

  testWidgets('continues the native splash: brand orange and the mark', (
    tester,
  ) async {
    await pumpSplash(tester);

    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
    expect(scaffold.backgroundColor, BriskTheme.seed);
    // Same size as the Android 12+ splash icon, so the hand-off is seamless.
    expect(tester.getSize(find.byType(BriskMark)), const Size.square(288));
    expect(
      tester.getCenter(find.byType(BriskMark)),
      tester.getCenter(find.byType(Scaffold)),
    );
  });

  testWidgets('announces that the app is opening', (tester) async {
    await pumpSplash(tester);

    expect(find.bySemanticsLabel('Abriendo Brisk…'), findsOneWidget);
  });
}
