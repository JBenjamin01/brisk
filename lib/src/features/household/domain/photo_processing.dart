import 'dart:typed_data';

import 'package:brisk/src/features/household/domain/photo_repository.dart';
import 'package:image/image.dart' as img;

/// Turns a picked picture into a small square JPEG.
abstract final class PhotoProcessing {
  /// Side of the stored photo, in pixels: sharp in avatars up to ~120 dp.
  static const size = 320;

  /// Crops the center square of [input], scales it to [size] and encodes it
  /// as a JPEG under [PhotoRepository.maxBytes]. Returns `null` when [input]
  /// is not a picture.
  static Uint8List? squareJpeg(Uint8List input) {
    final decoded = img.decodeImage(input);
    if (decoded == null) return null;
    final square = img.copyResizeCropSquare(
      img.bakeOrientation(decoded),
      size: size,
      interpolation: img.Interpolation.average,
    );
    for (var quality = 85; quality >= 40; quality -= 15) {
      final jpeg = img.encodeJpg(square, quality: quality);
      if (jpeg.length <= PhotoRepository.maxBytes) return jpeg;
    }
    return null;
  }
}
