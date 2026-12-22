import 'package:brisk/src/features/household/domain/photo_processing.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

/// Where a new photo comes from.
enum PhotoSource { gallery, camera }

/// Thrown when the person did not allow the camera.
final class CameraDenied implements Exception {
  const new();
}

/// Lets the person pick or take a picture and prepares it for storage.
abstract interface class PhotoPicker {
  /// A square JPEG ready for `PhotoRepository.setPhoto`, or `null` when the
  /// person cancels. Throws [CameraDenied], or [FormatException] when the
  /// file is not a usable picture.
  Future<Uint8List?> pick(PhotoSource source);
}

/// [PhotoPicker] using the system photo picker or camera.
final class SystemPhotoPicker implements PhotoPicker {
  const new();

  @override
  Future<Uint8List?> pick(PhotoSource source) async {
    final XFile? file;
    try {
      file = await ImagePicker().pickImage(
        source: source == PhotoSource.camera
            ? ImageSource.camera
            : ImageSource.gallery,
        // Scaled natively first, so decoding stays quick.
        maxWidth: 1024,
        maxHeight: 1024,
        preferredCameraDevice: CameraDevice.front,
      );
    } on PlatformException catch (error) {
      if (error.code == 'camera_access_denied') throw const CameraDenied();
      rethrow;
    }
    if (file == null) return null;
    final jpeg = await compute(
      PhotoProcessing.squareJpeg,
      await file.readAsBytes(),
    );
    if (jpeg == null) throw const FormatException('Not a usable picture');
    return jpeg;
  }
}
