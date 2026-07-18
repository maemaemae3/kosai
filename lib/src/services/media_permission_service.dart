import 'package:permission_handler/permission_handler.dart';

/// External boundary for the image read permission.
///
/// [PermissionHandlerMediaPermissionService] in production;
/// Replaced with a stub in tests.
abstract interface class MediaPermissionService {
  /// Checks image access permission and requests it from the user if needed.
  /// True when granted.
  Future<bool> ensurePhotoAccess();
}

/// [MediaPermissionService] implementation backed by permission_handler.
class PermissionHandlerMediaPermissionService
    implements MediaPermissionService {
  const PermissionHandlerMediaPermissionService();

  @override
  Future<bool> ensurePhotoAccess() async {
    // On Android 13+ this maps to READ_MEDIA_IMAGES (photos);
    // on earlier versions, READ_EXTERNAL_STORAGE (storage).
    if (await Permission.photos.request().isGranted) {
      return true;
    }
    return Permission.storage.request().isGranted;
  }
}
