import 'package:brisk/src/features/reminders/domain/reminder_settings.dart';
import 'package:brisk/src/features/reminders/domain/sound_importer.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';

/// [SoundImporter] that copies the picked file into the phone's
/// `Notifications/Brisk` folder, where the notification system can play it.
final class PlatformSoundImporter implements SoundImporter {
  const new();

  static const _channel = MethodChannel('brisk/sounds');

  @override
  Future<CustomSound?> importNotificationSound() async {
    final file = await FilePicker.pickFile(type: FileType.audio);
    final path = file?.path;
    if (file == null || path == null) return null;

    final dot = file.name.lastIndexOf('.');
    final name = dot > 0 ? file.name.substring(0, dot) : file.name;
    final uri = await _channel.invokeMethod<String>('importNotificationSound', {
      'path': path,
      'name': file.name,
    });
    if (uri == null) throw const SoundImportUnsupported();
    return CustomSound(uri: uri, name: name);
  }
}
