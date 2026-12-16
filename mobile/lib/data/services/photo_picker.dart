import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

final photoPickerProvider = Provider<PhotoPicker>(
  (ref) => PhotoPicker(ImagePicker()),
);

enum PhotoSource { camera, gallery }

/// The user did not let the application use the camera or the photos.
class PhotoAccessDenied implements Exception {
  const PhotoAccessDenied();
}

/// Takes or chooses a photo on the device.
class PhotoPicker {
  const PhotoPicker(this._picker);

  final ImagePicker _picker;

  /// Null when the user changed their mind. The photo is made smaller: the
  /// server keeps 1200 px, and phone photos are often over its 5 MB limit.
  Future<Uint8List?> pick(PhotoSource source) async {
    try {
      final file = await _picker.pickImage(
        source: switch (source) {
          PhotoSource.camera => ImageSource.camera,
          PhotoSource.gallery => ImageSource.gallery,
        },
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
      );
      return await file?.readAsBytes();
    } on PlatformException catch (error) {
      // camera_access_denied, photo_access_denied
      if (error.code.contains('access')) throw const PhotoAccessDenied();
      rethrow;
    }
  }
}
