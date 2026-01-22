import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

/// Service for managing photo storage and thumbnails.
///
/// Photos are always copied into app storage (never rely on external paths).
/// Thumbnails are generated immediately on import.
class PhotoService {
  static const int thumbnailSize = 300;

  late final Future<Directory> _appDir;
  late final Future<Directory> _photosDir;
  late final Future<Directory> _thumbsDir;
  late final Future<Directory> _doodlesDir;
  late final Future<Directory> _backupsAutoDir;
  late final Future<Directory> _backupsManualDir;

  PhotoService() {
    _appDir = _initAppDir();
    _photosDir = _initSubDir('photos');
    _thumbsDir = _initSubDir('thumbs');
    _doodlesDir = _initSubDir('doodles');
    _backupsAutoDir = _initSubDir('backups/auto');
    _backupsManualDir = _initSubDir('backups/manual');
  }

  Future<Directory> _initAppDir() async {
    return getApplicationDocumentsDirectory();
  }

  Future<Directory> _initSubDir(String name) async {
    final appDir = await _appDir;
    final dir = Directory(p.join(appDir.path, name));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  /// Returns the directory paths for backup operations.
  Future<PhotoDirectories> getDirectories() async {
    return PhotoDirectories(
      photos: (await _photosDir).path,
      thumbs: (await _thumbsDir).path,
      doodles: (await _doodlesDir).path,
      backupsAuto: (await _backupsAutoDir).path,
      backupsManual: (await _backupsManualDir).path,
    );
  }

  /// Copies a photo to app storage and generates a thumbnail.
  ///
  /// Returns a [PhotoPaths] with the stored paths and dimensions.
  Future<PhotoPaths> importPhoto(String sourcePath, String entryId) async {
    final photosDir = await _photosDir;
    final thumbsDir = await _thumbsDir;

    // Generate unique ID for this photo
    final photoId = const Uuid().v4();

    // Create entry-specific directory
    final entryPhotosDir = Directory(p.join(photosDir.path, entryId));
    if (!await entryPhotosDir.exists()) {
      await entryPhotosDir.create(recursive: true);
    }

    // Read source file
    final sourceFile = File(sourcePath);
    final bytes = await sourceFile.readAsBytes();

    // Decode image to get dimensions and for thumbnail
    final image = img.decodeImage(bytes);
    if (image == null) {
      throw PhotoServiceException('Failed to decode image: $sourcePath');
    }

    // Determine output format and extension
    final extension = _getImageExtension(sourcePath);

    // Copy original to app storage
    final photoPath = p.join(entryPhotosDir.path, '$photoId$extension');
    await File(photoPath).writeAsBytes(bytes);

    // Generate and save thumbnail
    final thumbnail = _generateThumbnail(image);
    final thumbPath = p.join(thumbsDir.path, '$photoId.jpg');
    final thumbBytes = img.encodeJpg(thumbnail, quality: 85);
    await File(thumbPath).writeAsBytes(thumbBytes);

    return PhotoPaths(
      id: photoId,
      path: photoPath,
      thumbPath: thumbPath,
      width: image.width,
      height: image.height,
    );
  }

  /// Deletes a photo and its thumbnail.
  Future<void> deletePhoto(String photoPath, String thumbPath) async {
    final photoFile = File(photoPath);
    final thumbFile = File(thumbPath);

    if (await photoFile.exists()) {
      await photoFile.delete();
    }
    if (await thumbFile.exists()) {
      await thumbFile.delete();
    }
  }

  /// Deletes all photos for an entry.
  Future<void> deleteEntryPhotos(String entryId) async {
    final photosDir = await _photosDir;
    final entryPhotosDir = Directory(p.join(photosDir.path, entryId));

    if (await entryPhotosDir.exists()) {
      await entryPhotosDir.delete(recursive: true);
    }
  }

  /// Regenerates a thumbnail if it's missing.
  Future<void> regenerateThumbnail(String photoPath, String thumbPath) async {
    final photoFile = File(photoPath);
    if (!await photoFile.exists()) {
      throw PhotoServiceException('Photo not found: $photoPath');
    }

    final bytes = await photoFile.readAsBytes();
    final image = img.decodeImage(bytes);
    if (image == null) {
      throw PhotoServiceException('Failed to decode image: $photoPath');
    }

    final thumbnail = _generateThumbnail(image);
    final thumbBytes = img.encodeJpg(thumbnail, quality: 85);
    await File(thumbPath).writeAsBytes(thumbBytes);
  }

  /// Checks if a photo file exists.
  Future<bool> photoExists(String photoPath) async {
    return File(photoPath).exists();
  }

  /// Checks if a thumbnail exists.
  Future<bool> thumbnailExists(String thumbPath) async {
    return File(thumbPath).exists();
  }

  /// Gets the bytes of a photo for display.
  Future<Uint8List> getPhotoBytes(String photoPath) async {
    return File(photoPath).readAsBytes();
  }

  /// Gets the bytes of a thumbnail for display.
  Future<Uint8List> getThumbnailBytes(String thumbPath) async {
    return File(thumbPath).readAsBytes();
  }

  img.Image _generateThumbnail(img.Image image) {
    // Calculate thumbnail dimensions maintaining aspect ratio
    int thumbWidth;
    int thumbHeight;

    if (image.width > image.height) {
      thumbWidth = thumbnailSize;
      thumbHeight = (thumbnailSize * image.height / image.width).round();
    } else {
      thumbHeight = thumbnailSize;
      thumbWidth = (thumbnailSize * image.width / image.height).round();
    }

    return img.copyResize(
      image,
      width: thumbWidth,
      height: thumbHeight,
      interpolation: img.Interpolation.linear,
    );
  }

  String _getImageExtension(String path) {
    final ext = p.extension(path).toLowerCase();
    if (ext.isEmpty) return '.jpg';
    return ext;
  }
}

/// Paths for a stored photo.
class PhotoPaths {
  final String id;
  final String path;
  final String thumbPath;
  final int width;
  final int height;

  const PhotoPaths({
    required this.id,
    required this.path,
    required this.thumbPath,
    required this.width,
    required this.height,
  });
}

/// Directory paths used by the photo service.
class PhotoDirectories {
  final String photos;
  final String thumbs;
  final String doodles;
  final String backupsAuto;
  final String backupsManual;

  const PhotoDirectories({
    required this.photos,
    required this.thumbs,
    required this.doodles,
    required this.backupsAuto,
    required this.backupsManual,
  });
}

/// Exception thrown by PhotoService.
class PhotoServiceException implements Exception {
  final String message;
  PhotoServiceException(this.message);

  @override
  String toString() => 'PhotoServiceException: $message';
}
