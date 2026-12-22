import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

/// Opens the system share sheet (WhatsApp, messages, email...) with a text.
abstract interface class TextSharer {
  Future<void> share(String text, {String? subject});
}

/// [TextSharer] backed by the platform share sheet.
final class PlatformTextSharer implements TextSharer {
  const new();

  @override
  Future<void> share(String text, {String? subject}) async {
    await SharePlus.instance.share(ShareParams(text: text, subject: subject));
  }
}

final textSharerProvider = Provider<TextSharer>(
  (ref) => const PlatformTextSharer(),
);
