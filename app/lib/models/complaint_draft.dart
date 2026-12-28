import 'dart:math';
import 'dart:typed_data';
import 'complaint_category.dart';

enum LocationSource { none, gps, manual }

/// Comprehensive complaint draft model containing all details across the 5-step reporting flow.
/// Designed for client reporting with real Camera/GPS data, Cloud Firestore submission,
/// and reliable local persistence across navigation and application restarts.
class ComplaintDraft {
  ComplaintDraft({
    this.category,
    this.title = '',
    this.description = '',
    this.isUrgent = false,
    this.photoAttached = false,
    this.photoNote = '',
    this.localImagePath,
    this.imageFileName,
    this.imageSizeBytes,
    this.imageBytes,
    this.streetAddress = '',
    this.landmark = '',
    this.area = '',
    this.pincode = '',
    this.useGps = false,
    this.latitude,
    this.longitude,
    this.locationSource = LocationSource.none,
    this.hasGeotag = false,
    this.geotagCoordinates,
    DateTime? createdAt,
    this.citizenUid,
    String? idempotencyKey,
    this.remoteImagePath,
  })  : createdAt = createdAt ?? DateTime.now(),
        idempotencyKey = idempotencyKey ?? _generateIdempotencyKey();

  ComplaintCategory? category;
  String title;
  String description;
  bool isUrgent;
  bool photoAttached;
  String photoNote;
  String? localImagePath;
  String? imageFileName;
  int? imageSizeBytes;
  Uint8List? imageBytes;
  String streetAddress;
  String landmark;
  String area;
  String pincode;
  bool useGps;
  double? latitude;
  double? longitude;
  LocationSource locationSource;
  bool hasGeotag;
  String? geotagCoordinates;
  DateTime createdAt;
  String? citizenUid;

  /// Unique client-side idempotency identifier ensuring retries never produce duplicate Firestore tickets.
  String idempotencyKey;

  /// Cached Firebase Storage path if photo upload succeeded during an earlier retry attempt.
  String? remoteImagePath;

  static String _generateIdempotencyKey() {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final randomSuffix = Random().nextInt(900000) + 100000;
    return 'draft_${timestamp}_$randomSuffix';
  }

  bool get hasCategory => category != null;
  bool get hasDescription => title.trim().isNotEmpty && description.trim().isNotEmpty;
  bool get hasPhoto => photoAttached && (localImagePath != null || imageBytes != null || remoteImagePath != null);
  bool get hasLocation =>
      (locationSource == LocationSource.gps && latitude != null && longitude != null) ||
      (locationSource == LocationSource.manual && streetAddress.trim().isNotEmpty);

  bool get isReadyForReview => hasCategory && hasDescription && hasLocation;

  String get formattedLocation {
    if (locationSource == LocationSource.gps && latitude != null && longitude != null) {
      final parts = <String>[];
      if (streetAddress.trim().isNotEmpty) parts.add(streetAddress.trim());
      if (area.trim().isNotEmpty) parts.add(area.trim());
      parts.add('Lat: ${latitude!.toStringAsFixed(5)}, Lon: ${longitude!.toStringAsFixed(5)}');
      return parts.join('\n');
    }
    final manualParts = <String>[
      if (streetAddress.trim().isNotEmpty) streetAddress.trim(),
      if (landmark.trim().isNotEmpty) 'Near $landmark',
      if (area.trim().isNotEmpty) area.trim(),
      if (pincode.trim().isNotEmpty) 'PIN: $pincode',
    ];
    return manualParts.isNotEmpty ? manualParts.join(', ') : 'No location specified';
  }

  /// Serialize draft to a JSON map for local storage persistence.
  /// Omits binary byte streams and authentication tokens to maximize privacy and efficiency.
  Map<String, dynamic> toJson() {
    return {
      'idempotencyKey': idempotencyKey,
      'category': category?.id,
      'title': title,
      'description': description,
      'isUrgent': isUrgent,
      'photoAttached': photoAttached,
      'photoNote': photoNote,
      'localImagePath': localImagePath,
      'imageFileName': imageFileName,
      'imageSizeBytes': imageSizeBytes,
      'remoteImagePath': remoteImagePath,
      'streetAddress': streetAddress,
      'landmark': landmark,
      'area': area,
      'pincode': pincode,
      'useGps': useGps,
      'latitude': latitude,
      'longitude': longitude,
      'locationSource': locationSource.name,
      'hasGeotag': hasGeotag,
      'geotagCoordinates': geotagCoordinates,
      'createdAt': createdAt.toIso8601String(),
      'citizenUid': citizenUid,
    };
  }

  /// Reconstruct a ComplaintDraft from local storage JSON.
  factory ComplaintDraft.fromJson(Map<String, dynamic> json) {
    ComplaintCategory? cat;
    final catId = json['category'] as String?;
    if (catId != null) {
      for (final c in ComplaintCategory.values) {
        if (c.id == catId) {
          cat = c;
          break;
        }
      }
    }

    LocationSource locSource = LocationSource.none;
    final locStr = json['locationSource'] as String?;
    if (locStr != null) {
      for (final s in LocationSource.values) {
        if (s.name == locStr) {
          locSource = s;
          break;
        }
      }
    }

    DateTime parsedDate = DateTime.now();
    final dateStr = json['createdAt'] as String?;
    if (dateStr != null) {
      parsedDate = DateTime.tryParse(dateStr) ?? DateTime.now();
    }

    return ComplaintDraft(
      category: cat,
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      isUrgent: json['isUrgent'] as bool? ?? false,
      photoAttached: json['photoAttached'] as bool? ?? false,
      photoNote: json['photoNote'] as String? ?? '',
      localImagePath: json['localImagePath'] as String?,
      imageFileName: json['imageFileName'] as String?,
      imageSizeBytes: json['imageSizeBytes'] as int?,
      remoteImagePath: json['remoteImagePath'] as String?,
      streetAddress: json['streetAddress'] as String? ?? '',
      landmark: json['landmark'] as String? ?? '',
      area: json['area'] as String? ?? '',
      pincode: json['pincode'] as String? ?? '',
      useGps: json['useGps'] as bool? ?? false,
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      locationSource: locSource,
      hasGeotag: json['hasGeotag'] as bool? ?? false,
      geotagCoordinates: json['geotagCoordinates'] as String?,
      createdAt: parsedDate,
      citizenUid: json['citizenUid'] as String?,
      idempotencyKey: json['idempotencyKey'] as String?,
    );
  }

  void reset() {
    category = null;
    title = '';
    description = '';
    isUrgent = false;
    photoAttached = false;
    photoNote = '';
    localImagePath = null;
    imageFileName = null;
    imageSizeBytes = null;
    imageBytes = null;
    remoteImagePath = null;
    streetAddress = '';
    landmark = '';
    area = '';
    pincode = '';
    useGps = false;
    latitude = null;
    longitude = null;
    locationSource = LocationSource.none;
    hasGeotag = false;
    geotagCoordinates = null;
    createdAt = DateTime.now();
    idempotencyKey = _generateIdempotencyKey();
  }
}
