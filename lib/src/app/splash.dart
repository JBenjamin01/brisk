import 'package:brisk/src/app/brisk_mark.dart';
import 'package:brisk/src/app/theme.dart';
import 'package:brisk/src/l10n/l10n.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Shown while the app signs in and restores the session.
///
/// Continues the native launch screen: same orange, same mark at the same
/// size (288dp, like the Android 12+ splash icon), so the hand-off from
/// Android to Flutter is invisible. Only a small progress indicator is added.
class BriskSplash extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) => AnnotatedRegion(
    value: SystemUiOverlayStyle.light,
    child: Scaffold(
      backgroundColor: BriskTheme.seed,
      // Fill the screen so the mark centers on it, like the native splash.
      body: SizedBox.expand(
        child: Stack(
          alignment: Alignment.center,
          children: [
            const BriskMark(size: 288),
            Positioned(
              bottom: 96,
              child: SizedBox.square(
                dimension: 28,
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  color: const Color(0xFFFFFFFF),
                  semanticsLabel: context.l10n.splashLoading,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
