import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:brisk/src/features/settings/domain/app_preferences.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';

/// [StartSoundPlayer] using the platform media player.
final class AudioStartSoundPlayer implements StartSoundPlayer {
  new();

  /// Bundled engine start, relative to `assets/`.
  static const engineAsset = 'sounds/engine_start.ogg';

  /// Long custom files are cut here: the sound only confirms the tap.
  static const maxLength = Duration(seconds: 5);

  /// Plays at media volume next to whatever else is playing, without
  /// pausing music or taking audio focus.
  static final _context = AudioContext(
    android: const AudioContextAndroid(
      contentType: AndroidContentType.sonification,
      usageType: AndroidUsageType.game,
      audioFocus: AndroidAudioFocus.none,
    ),
  );

  // Created on first use so merely building the app touches no plugin.
  late final AudioPlayer _player = AudioPlayer(playerId: 'brisk.start');
  Timer? _cut;

  @override
  Future<void> play(AppPreferences preferences) async {
    final Source source;
    final PlayerMode mode;
    switch (preferences.effectiveStartSound) {
      case StartSound.off:
        return;
      case StartSound.engine:
        // Short and bundled: the low-latency player starts it right away.
        source = AssetSource(engineAsset);
        mode = PlayerMode.lowLatency;
      case StartSound.custom:
        source = DeviceFileSource(preferences.customStartSound!.path);
        mode = PlayerMode.mediaPlayer;
    }
    _cut?.cancel();
    await _player.stop();
    await _player.play(source, ctx: _context, mode: mode);
    _cut = Timer(maxLength, () => unawaited(_player.stop()));
  }
}

/// [StartSoundImporter] that copies the picked file into the app's support
/// folder, so it keeps working after the original is moved or deleted.
final class FileStartSoundImporter implements StartSoundImporter {
  const new();

  @override
  Future<CustomStartSound?> importSound() async {
    final picked = await FilePicker.pickFile(type: FileType.audio);
    final path = picked?.path;
    if (picked == null || path == null) return null;

    final folder = Directory(
      '${(await getApplicationSupportDirectory()).path}/start_sound',
    );
    if (folder.existsSync()) await folder.delete(recursive: true);
    await folder.create(recursive: true);
    final copy = await File(path).copy('${folder.path}/${picked.name}');

    final dot = picked.name.lastIndexOf('.');
    return CustomStartSound(
      path: copy.path,
      name: dot > 0 ? picked.name.substring(0, dot) : picked.name,
    );
  }
}
