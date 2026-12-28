import 'dart:math';
import 'dart:typed_data';
import 'package:firebase_storage/firebase_storage.dart';
import 'photo_service.dart';

class PhotoUploadResult {
  const PhotoUploadResult({
    required this.storagePath,
    required this.fileName,
    required this.sizeBytes,
  });

  final String storagePath;
  final String fileName;
  final int sizeBytes;
}

/// Service handling citizen evidence photo upload, rollback, and URL retrieval via Firebase Storage.
class PhotoStorageService {
  PhotoStorageService({FirebaseStorage? storage}) : _customStorage = storage;

  final FirebaseStorage? _customStorage;
  FirebaseStorage get storage => _customStorage ?? FirebaseStorage.instance;

  static const int maxFileSizeBytes = 10 * 1024 * 1024; // 10 MB limit
  static const List<String> supportedExtensions = ['jpg', 'jpeg', 'png', 'webp'];

  /// Generates a safe, anonymous unique file name with no personal information.
  String generateUniqueFileName(String originalFileName) {
    final ext = originalFileName.split('.').last.toLowerCase();
    final sanitizedExt = supportedExtensions.contains(ext) ? ext : 'jpg';
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final randomSuffix = _generateRandomString(8);
    return '${timestamp}_$randomSuffix.$sanitizedExt';
  }

  static String _generateRandomString(int length) {
    const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
    final rand = Random.secure();
    return List.generate(length, (index) => chars[rand.nextInt(chars.length)]).join();
  }

  /// Maps file extension to standard MIME content-type.
  String getContentType(String fileName) {
    final ext = fileName.split('.').last.toLowerCase();
    switch (ext) {
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      case 'jpg':
      case 'jpeg':
      default:
        return 'image/jpeg';
    }
  }

  /// Uploads photo bytes to Firebase Storage scoped to `complaint_images/{uid}/{uniqueFileName}`.
  /// Reports upload progress between 0.0 and 1.0 if [onProgress] is provided.
  Future<PhotoUploadResult> uploadComplaintPhoto({
    required String citizenUid,
    required Uint8List bytes,
    required String originalFileName,
    void Function(double progress)? onProgress,
  }) async {
    // 1. Validation & AI-provenance guard
    if (citizenUid.trim().isEmpty) {
      throw ArgumentError('Citizen UID must be provided for scoped storage upload.');
    }
    if (bytes.length > maxFileSizeBytes) {
      throw const FormatException('Selected image exceeds the 10MB file size limit.');
    }
    await PhotoService.verifyNotAiGenerated(bytes, requireCameraExif: false);

    final ext = originalFileName.split('.').last.toLowerCase();
    if (!supportedExtensions.contains(ext)) {
      throw FormatException(
        'Unsupported image extension ($ext). Supported formats are JPG, PNG, and WEBP.',
      );
    }

    // 2. Anonymized scoped destination path
    final uniqueFileName = generateUniqueFileName(originalFileName);
    final storagePath = 'complaint_images/$citizenUid/$uniqueFileName';
    final contentType = getContentType(uniqueFileName);

    final Reference ref = storage.ref().child(storagePath);
    final SettableMetadata metadata = SettableMetadata(
      contentType: contentType,
      customMetadata: {
        'uploadedBy': citizenUid,
      },
    );

    // 3. Perform upload with progress tracking
    final UploadTask uploadTask = ref.putData(bytes, metadata);

    if (onProgress != null) {
      uploadTask.snapshotEvents.listen(
        (TaskSnapshot snapshot) {
          if (snapshot.totalBytes > 0) {
            final double progress = snapshot.bytesTransferred / snapshot.totalBytes;
            onProgress(progress);
          }
        },
        onError: (_) {
          // Task failure is handled at task completion await
        },
      );
    }

    try {
      await uploadTask;
      return PhotoUploadResult(
        storagePath: storagePath,
        fileName: uniqueFileName,
        sizeBytes: bytes.length,
      );
    } on FirebaseException catch (e) {
      throw _mapStorageException(e);
    } catch (e) {
      throw Exception('Photo upload failed: $e');
    }
  }

  /// Safely deletes an uploaded photo from Firebase Storage (e.g. for rollback on submission failure).
  Future<void> deletePhoto(String storagePath) async {
    if (storagePath.trim().isEmpty) return;
    try {
      final Reference ref = storage.ref().child(storagePath);
      await ref.delete();
    } catch (_) {
      // Best-effort cleanup without crashing caller
    }
  }

  /// Resolves a temporary or secure download URL for viewing the complaint photograph.
  Future<String?> getPhotoDownloadUrl(String storagePath) async {
    if (storagePath.trim().isEmpty) return null;
    try {
      final Reference ref = storage.ref().child(storagePath);
      return await ref.getDownloadURL();
    } catch (_) {
      return null;
    }
  }

  Exception _mapStorageException(FirebaseException e) {
    switch (e.code) {
      case 'object-not-found':
      case 'bucket-not-found':
        return Exception(
          'Firebase Storage is not initialized for this project. Enable Storage in Firebase Console > Build > Storage and publish storage.rules.',
        );
      case 'permission-denied':
        return Exception(
          'Storage permission denied. Ensure you are signed in and have permission to upload.',
        );
      case 'canceled':
        return Exception('Photo upload was canceled.');
      case 'retry-limit-exceeded':
        return Exception('Upload timed out. Please check your internet connection and retry.');
      case 'unauthenticated':
        return Exception('Authentication session expired. Please sign in again.');
      default:
        return Exception(e.message ?? 'Firebase Storage error occurred.');
    }
  }
}
