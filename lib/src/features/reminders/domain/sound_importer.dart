import 'package:brisk/src/features/reminders/domain/reminder_settings.dart';

/// What an imported sound is for; decides the phone folder it goes to.
enum SoundKind { notification, alarm }

/// Lets the person pick an audio file and makes it playable by the system.
abstract interface class SoundImporter {
  /// Imports a file as a [kind] sound; `null` when cancelled.
  ///
  /// Throws [SoundImportUnsupported] on Android 9 and older.
  Future<CustomSound?> importSound(SoundKind kind);
}

/// Importing sounds needs Android 10 or newer.
final class SoundImportUnsupported implements Exception {
  const new();
}
