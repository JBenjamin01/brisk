import 'package:brisk/src/app/router.dart';
import 'package:brisk/src/app/theme.dart';
import 'package:brisk/src/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class BriskApp extends ConsumerWidget {
  const new({super.key, this.locale});

  /// Forces a locale (tests, previews). Defaults to the device language.
  final Locale? locale;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      onGenerateTitle: (context) => context.l10n.appTitle,
      debugShowCheckedModeBanner: false,
      theme: BriskTheme.light(),
      darkTheme: BriskTheme.dark(),
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: briskLocales,
      routerConfig: ref.watch(routerProvider),
    );
  }
}
