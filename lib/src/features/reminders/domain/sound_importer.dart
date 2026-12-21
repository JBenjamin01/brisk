import 'package:brisk/src/features/reminders/domain/reminder_settings.dart';

/// Lets the person pick an audio file and makes it playable by the system.
abstract interface class SoundImporter {
  /// Imports a file as a notification sound; `null` when cancelled.
  ///
  /// Throws [SoundImportUnsupported] on Android 9 and older.
  Future<CustomSound?> importNotificationSound();
}

/// Importing sounds needs Android 10 or newer.
final class SoundImportUnsupported implements Exception {
  const new();
}
