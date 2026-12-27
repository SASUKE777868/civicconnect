import 'dart:typed_data';
import 'package:exif/exif.dart';
import 'package:image_picker/image_picker.dart';
import 'location_service.dart';

/// Custom exception thrown when a gallery image fails mandatory civic geotag verification.
class GeotagException implements Exception {
  final String message;
  const GeotagException(this.message);

  @override
  String toString() => message;
}

/// Result of a photo capture or selection with optional verified GPS geotagging.
class PhotoResult {
  PhotoResult({
    required this.file,
    required this.bytes,
    required this.fileName,
    required this.sizeBytes,
    this.latitude,
    this.longitude,
    this.hasGeotag = false,
    this.geotagSource,
  });

  final XFile file;
  final Uint8List bytes;
  final String fileName;
  final int sizeBytes;
  final double? latitude;
  final double? longitude;
  final bool hasGeotag;
  final String? geotagSource; // 'camera_gps' or 'exif_metadata'

  String get formattedSize {
    if (sizeBytes < 1024) return '$sizeBytes B';
    if (sizeBytes < 1024 * 1024) {
      return '${(sizeBytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(sizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  String? get formattedCoordinates {
    if (latitude != null && longitude != null) {
      final latDir = latitude! >= 0 ? 'N' : 'S';
      final lonDir = longitude! >= 0 ? 'E' : 'W';
      return '${latitude!.abs().toStringAsFixed(4)}° $latDir, ${longitude!.abs().toStringAsFixed(4)}° $lonDir';
    }
    return null;
  }
}

/// Service handling citizen camera and photo gallery selections with validation,
/// mandatory EXIF geotag verification for files, and safe error handling.
class PhotoService {
  PhotoService({
    ImagePicker? picker,
    this.locationService,
    this.requireGeotagForGallery = true,
  })  : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;
  final LocationService? locationService;
  final bool requireGeotagForGallery;

  static const int maxFileSizeBytes = 10 * 1024 * 1024; // 10 MB limit
  static const List<String> supportedExtensions = ['jpg', 'jpeg', 'png', 'webp'];

  /// Capture a new photo using the device camera.
  /// Automatically embeds and tags the photo with live device GPS coordinates when available.
  Future<PhotoResult?> captureFromCamera() async {
    try {
      final XFile? file = await _picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
      );
      if (file == null) return null;

      final result = await _validateAndProcess(file);

      // Attempt to automatically geotag the live camera capture with device coordinates
      double? lat;
      double? lon;
      bool hasGeotag = false;
      String? source;

      try {
        final locService = locationService ?? LocationService();
        final position = await locService.getCurrentGpsLocation();
        lat = position.latitude;
        lon = position.longitude;
        hasGeotag = true;
        source = 'camera_gps';
      } catch (_) {
        // Fall back to reading EXIF if device GPS was unavailable
        final exifGps = await extractGpsFromBytes(result.bytes);
        if (exifGps != null) {
          lat = exifGps['latitude'];
          lon = exifGps['longitude'];
          hasGeotag = true;
          source = 'exif_metadata';
        }
      }

      return PhotoResult(
        file: result.file,
        bytes: result.bytes,
        fileName: result.fileName,
        sizeBytes: result.sizeBytes,
        latitude: lat,
        longitude: lon,
        hasGeotag: hasGeotag,
        geotagSource: source,
      );
    } catch (e) {
      throw _mapPhotoError(e);
    }
  }

  /// Select an existing photo from the device photo gallery.
  /// Enforces mandatory EXIF GPS verification: if the photo has no geotag metadata, it is rejected.
  Future<PhotoResult?> pickFromGallery() async {
    try {
      final XFile? file = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
      );
      if (file == null) return null;

      final result = await _validateAndProcess(file);

      // Extract EXIF metadata to verify if GPS coordinates are embedded
      final exifGps = await extractGpsFromBytes(result.bytes);

      if (requireGeotagForGallery && exifGps == null) {
        throw const GeotagException(
          'Photo rejected: No GPS geotag found in image. Civic policy requires photos selected from gallery to have embedded location coordinates to prevent fraudulent reports. Please capture a live photo on-site or choose a photo with location tags enabled.',
        );
      }

      return PhotoResult(
        file: result.file,
        bytes: result.bytes,
        fileName: result.fileName,
        sizeBytes: result.sizeBytes,
        latitude: exifGps?['latitude'],
        longitude: exifGps?['longitude'],
        hasGeotag: exifGps != null,
        geotagSource: exifGps != null ? 'exif_metadata' : null,
      );
    } catch (e) {
      throw _mapPhotoError(e);
    }
  }

  /// Extracts latitude and longitude from raw image bytes using EXIF metadata.
  static Future<Map<String, double>?> extractGpsFromBytes(Uint8List bytes) async {
    try {
      final tags = await readExifFromBytes(bytes);
      if (tags.isEmpty) return null;

      final latTag = tags['GPS GPSLatitude'];
      final latRef = tags['GPS GPSLatitudeRef']?.printable;
      final lonTag = tags['GPS GPSLongitude'];
      final lonRef = tags['GPS GPSLongitudeRef']?.printable;

      if (latTag == null || lonTag == null) return null;

      final latValues = latTag.values.toList();
      final lonValues = lonTag.values.toList();

      if (latValues.length < 3 || lonValues.length < 3) return null;

      double parseRatio(dynamic r) {
        if (r is Ratio) return r.toDouble();
        if (r is num) return r.toDouble();
        return 0.0;
      }

      double lat = parseRatio(latValues[0]) +
          (parseRatio(latValues[1]) / 60.0) +
          (parseRatio(latValues[2]) / 3600.0);
      if (latRef?.toUpperCase() == 'S') lat = -lat;

      double lon = parseRatio(lonValues[0]) +
          (parseRatio(lonValues[1]) / 60.0) +
          (parseRatio(lonValues[2]) / 3600.0);
      if (lonRef?.toUpperCase() == 'W') lon = -lon;

      if (lat == 0.0 && lon == 0.0) return null;
      if (lat < -90.0 || lat > 90.0 || lon < -180.0 || lon > 180.0) return null;

      return {'latitude': lat, 'longitude': lon};
    } catch (_) {
      return null;
    }
  }

  Future<PhotoResult> _validateAndProcess(XFile file) async {
    final fileName = file.name;
    final extension = fileName.split('.').last.toLowerCase();

    if (!supportedExtensions.contains(extension)) {
      throw FormatException(
        'Unsupported image format ($extension). Please select a JPG, PNG, or WEBP image.',
      );
    }

    final bytes = await file.readAsBytes();
    if (bytes.length > maxFileSizeBytes) {
      throw const FormatException(
        'Image file is too large. Please select a photo smaller than 10MB.',
      );
    }

    return PhotoResult(
      file: file,
      bytes: bytes,
      fileName: fileName,
      sizeBytes: bytes.length,
    );
  }

  dynamic _mapPhotoError(dynamic error) {
    if (error is GeotagException) return error;
    if (error is FormatException) return error;
    final message = error.toString().toLowerCase();
    if (message.contains('denied') || message.contains('permission')) {
      return const FormatException(
        'Camera or photo library permission was denied. Please grant permission in device settings.',
      );
    }
    if (message.contains('camera') && message.contains('not available')) {
      return const FormatException(
        'Camera hardware is not available on this device. You can choose a photo from the gallery instead.',
      );
    }
    return const FormatException('Unable to load photo. Please try selecting a different image.');
  }
}
