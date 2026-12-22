import 'dart:async';
import 'dart:typed_data';

import 'package:brisk/src/features/household/application/photo_providers.dart';
import 'package:brisk/src/features/household/data/photo_picker.dart';
import 'package:brisk/src/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Round photo with [placeholder] (initials or an icon) when there is none.
class ProfileAvatar extends StatelessWidget {
  const new({
    required this.photo,
    required this.placeholder,
    this.radius = 20,
    super.key,
  });

  final Uint8List? photo;
  final Widget placeholder;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final photo = this.photo;
    return CircleAvatar(
      radius: radius,
      foregroundImage: photo == null ? null : MemoryImage(photo),
      // A damaged photo falls back to the placeholder.
      onForegroundImageError: photo == null ? null : (_, _) {},
      child: placeholder,
    );
  }
}

/// [ProfileAvatar] of the stored photo [photoId], which the person can tap
/// to change when [editable].
class EditablePhoto extends ConsumerWidget {
  const new({
    required this.photoId,
    required this.placeholder,
    required this.semanticLabel,
    this.editable = true,
    this.radius = 20,
    super.key,
  });

  final String photoId;
  final Widget placeholder;
  final String semanticLabel;
  final bool editable;
  final double radius;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final photo = ref.watch(householdPhotosProvider).value?[photoId];
    final avatar = ProfileAvatar(
      photo: photo,
      placeholder: placeholder,
      radius: radius,
    );
    if (!editable) return Semantics(label: semanticLabel, child: avatar);

    return Semantics(
      button: true,
      label: semanticLabel,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () => unawaited(_change(context, ref, hasPhoto: photo != null)),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            avatar,
            PositionedDirectional(
              end: -2,
              bottom: -2,
              child: CircleAvatar(
                radius: radius * 0.36 + 4,
                backgroundColor: Theme.of(context).colorScheme.surface,
                child: CircleAvatar(
                  radius: radius * 0.36,
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  child: Icon(
                    Icons.photo_camera,
                    size: radius * 0.4,
                    color: Theme.of(context).colorScheme.onPrimary,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _change(
    BuildContext context,
    WidgetRef ref, {
    required bool hasPhoto,
  }) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final choice = await showModalBottomSheet<_PhotoChoice>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(l10n.photoFromGallery),
              onTap: () => Navigator.of(context).pop(_PhotoChoice.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: Text(l10n.photoFromCamera),
              onTap: () => Navigator.of(context).pop(_PhotoChoice.camera),
            ),
            if (hasPhoto)
              ListTile(
                leading: const Icon(Icons.delete_outline),
                title: Text(l10n.photoRemove),
                onTap: () => Navigator.of(context).pop(_PhotoChoice.remove),
              ),
          ],
        ),
      ),
    );
    if (choice == null) return;

    final repository = ref.read(photoRepositoryProvider);
    try {
      if (choice == _PhotoChoice.remove) {
        await repository.removePhoto(photoId);
        return;
      }
      final jpeg = await ref
          .read(photoPickerProvider)
          .pick(
            choice == _PhotoChoice.camera
                ? PhotoSource.camera
                : PhotoSource.gallery,
          );
      if (jpeg != null) await repository.setPhoto(photoId, jpeg);
    } on CameraDenied {
      messenger.showSnackBar(SnackBar(content: Text(l10n.photoCameraDenied)));
    } on Exception {
      messenger.showSnackBar(SnackBar(content: Text(l10n.photoFailed)));
    }
  }
}

enum _PhotoChoice { gallery, camera, remove }
