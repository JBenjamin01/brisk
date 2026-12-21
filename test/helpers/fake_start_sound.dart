import 'package:brisk/src/features/settings/domain/app_preferences.dart';

/// [StartSoundPlayer] that records what it was asked to play.
final class FakeStartSoundPlayer implements StartSoundPlayer {
  final played = <StartSound>[];

  @override
  Future<void> play(AppPreferences preferences) async {
    if (preferences.effectiveStartSound != StartSound.off) {
      played.add(preferences.effectiveStartSound);
    }
  }
}

/// [StartSoundImporter] returning [result], or throwing [error].
final class FakeStartSoundImporter implements StartSoundImporter {
  CustomStartSound? result;
  Exception? error;
  int imports = 0;

  @override
  Future<CustomStartSound?> importSound() async {
    imports++;
    if (error case final error?) throw error;
    return result;
  }
}
