import 'dart:io';

import 'package:brisk/src/features/settings/data/start_sound.dart';
import 'package:brisk/src/features/settings/domain/app_preferences.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the engine sound ships as an asset', () {
    expect(
      File('assets/${AudioStartSoundPlayer.engineAsset}').existsSync(),
      isTrue,
    );
  });

  test('a custom choice without a file falls back to the engine', () {
    const preferences = AppPreferences(startSound: StartSound.custom);
    expect(preferences.effectiveStartSound, StartSound.engine);
  });
}
