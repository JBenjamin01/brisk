import 'dart:typed_data';

import 'package:brisk/src/features/household/domain/photo_processing.dart';
import 'package:brisk/src/features/household/domain/photo_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

void main() {
  test('crops the center square and keeps it small', () {
    // A noisy 1200 × 800 picture compresses badly: the worst case.
    final picture = img.Image(width: 1200, height: 800);
    for (final pixel in picture) {
      final seed = pixel.x * 31 + pixel.y * 17;
      pixel.setRgb(seed % 256, (seed * 7) % 256, (seed * 13) % 256);
    }
    final input = img.encodePng(picture);

    final jpeg = PhotoProcessing.squareJpeg(input)!;
    final output = img.decodeJpg(jpeg)!;

    expect(output.width, PhotoProcessing.size);
    expect(output.height, PhotoProcessing.size);
    expect(jpeg.length, lessThanOrEqualTo(PhotoRepository.maxBytes));
  });

  test('rejects files that are not pictures', () {
    expect(PhotoProcessing.squareJpeg(Uint8List.fromList([1, 2, 3])), isNull);
  });
}
