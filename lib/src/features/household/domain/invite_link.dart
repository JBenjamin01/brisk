import 'package:brisk/src/features/household/domain/join_code.dart';

/// Shareable invitation links: `https://brisk-7a0e7.web.app/join/<code>`.
///
/// Android opens them in Brisk when it is installed (verified App Links);
/// otherwise the page explains how to install it and shows the code.
abstract final class InviteLink {
  static const host = 'brisk-7a0e7.web.app';

  /// Link inviting to the household with [code].
  static Uri forCode(String code) =>
      Uri.https(host, '/join/${JoinCode.normalize(code)}');

  /// The join code in an invitation [link], or `null` when it is not one.
  ///
  /// Also accepts a bare code, so a QR code or pasted text holding only the
  /// code works too.
  static String? codeFrom(String link) {
    final text = link.trim();
    if (JoinCode.isValid(text) && !text.contains('/')) {
      return JoinCode.normalize(text);
    }
    final uri = Uri.tryParse(text);
    if (uri == null || uri.host != host) return null;
    final segments = uri.pathSegments;
    if (segments.length != 2 || segments.first != 'join') return null;
    return JoinCode.isValid(segments[1])
        ? JoinCode.normalize(segments[1])
        : null;
  }
}
