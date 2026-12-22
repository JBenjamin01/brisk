import 'dart:typed_data';

import 'package:brisk/src/features/household/data/photo_picker.dart';

/// [PhotoPicker] returning [result] (or throwing [error]) and recording the
/// sources it was asked for.
final class FakePhotoPicker implements PhotoPicker {
  Uint8List? result;
  Exception? error;
  final sources = <PhotoSource>[];

  @override
  Future<Uint8List?> pick(PhotoSource source) async {
    sources.add(source);
    if (error case final error?) throw error;
    return result;
  }
}
