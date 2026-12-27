import 'package:cloud_firestore/cloud_firestore.dart';
import 'complaint_category.dart';
import 'complaint_draft.dart';

enum ComplaintStatus {
  submitted('submitted', 'Submitted'),
  underReview('under_review', 'Verified'),
  assigned('assigned', 'Assigned'),
  inProgress('in_progress', 'In Progress'),
  resolved('resolved', 'Resolved'),
  rejected('rejected', 'Rejected'),
  closed('closed', 'Confirmed');

  const ComplaintStatus(this.id, this.label);
  final String id;
  final String label;

  static ComplaintStatus fromString(String? val) {
    if (val == null) return ComplaintStatus.submitted;
    final normalized = val.trim().toLowerCase().replaceAll('-', '_');
    if (normalized == 'verified') return ComplaintStatus.underReview;
    if (normalized == 'confirmed') return ComplaintStatus.closed;
    for (final status in ComplaintStatus.values) {
      if (status.id == normalized || status.name.toLowerCase() == normalized) {
        return status;
      }
    }
    return ComplaintStatus.submitted;
  }
}

/// Represents an individual chronological status-change event in a complaint's lifecycle.
/// Captured with server timestamps and optional citizen-visible notes.
class ComplaintStatusEvent {
  const ComplaintStatusEvent({
    required this.status,
    this.timestamp,
    this.note,
    this.updatedBy,
  });

  final ComplaintStatus status;
  final DateTime? timestamp;
  final String? note;
  final String? updatedBy;

  factory ComplaintStatusEvent.fromMap(Map<String, dynamic> data) {
    DateTime? parseTimestamp(dynamic val) {
      if (val is Timestamp) return val.toDate();
      if (val is String) return DateTime.tryParse(val);
      if (val is int) return DateTime.fromMillisecondsSinceEpoch(val);
      return null;
    }

    return ComplaintStatusEvent(
      status: ComplaintStatus.fromString(data['status'] as String?),
      timestamp: parseTimestamp(data['timestamp']),
      note: data['note'] as String?,
      updatedBy: data['updatedBy'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'status': status.id,
      'timestamp': timestamp != null ? Timestamp.fromDate(timestamp!) : FieldValue.serverTimestamp(),
      if (note != null && note!.trim().isNotEmpty) 'note': note!.trim(),
      if (updatedBy != null && updatedBy!.trim().isNotEmpty) 'updatedBy': updatedBy!.trim(),
    };
  }
}

/// Maintainable, validated complaint model representing a citizen grievance in Cloud Firestore.
/// Extensible for authority assignment, inspection evidence, status history, and experiments.
class Complaint {
  Complaint({
    required this.id,
    required this.citizenUid,
    required this.category,
    required this.title,
    required this.description,
    this.isUrgent = false,
    this.latitude,
    this.longitude,
    this.locationSource = LocationSource.none,
    this.streetAddress,
    this.landmark,
    this.area,
    this.pincode,
    this.imagePath,
    this.status = ComplaintStatus.submitted,
    this.createdAt,
    this.updatedAt,
    this.assignedDepartment,
    this.assignedMunicipality,
    this.assignedZone,
    this.assignedWard,
    this.assignedOfficerName,
    this.assignedOfficerUid,
    this.authorityNotes,
    this.statusHistory = const [],
    this.resolutionEvidencePath,
    this.resolutionNotes,
    this.resolvedAt,
    this.duplicateOf,
    this.duplicateScore,
    this.verifiedBy,
    this.citizenConfirmed = false,
    this.citizenFeedback,
  });

  final String id;
  final String citizenUid;
  final ComplaintCategory category;
  final String title;
  final String description;
  final bool isUrgent;
  final double? latitude;
  final double? longitude;
  final LocationSource locationSource;
  final String? streetAddress;
  final String? landmark;
  final String? area;
  final String? pincode;
  final String? imagePath;
  final ComplaintStatus status;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String? assignedDepartment;
  final String? assignedMunicipality;
  final String? assignedZone;
  final String? assignedWard;
  final String? assignedOfficerName;
  final String? assignedOfficerUid;
  final String? authorityNotes;
  final List<ComplaintStatusEvent> statusHistory;
  final String? resolutionEvidencePath;
  final String? resolutionNotes;
  final DateTime? resolvedAt;
  final String? duplicateOf;
  final double? duplicateScore;
  final String? verifiedBy;
  final bool citizenConfirmed;
  final String? citizenFeedback;

  bool get hasPhoto => imagePath != null && imagePath!.trim().isNotEmpty;
  bool get hasGps => locationSource == LocationSource.gps && latitude != null && longitude != null;
  bool get hasResolutionEvidence =>
      (resolutionEvidencePath != null && resolutionEvidencePath!.trim().isNotEmpty) ||
      (resolutionNotes != null && resolutionNotes!.trim().isNotEmpty);

  String get formattedStatus => status.label;

  String get formattedLocation {
    if (hasGps) {
      final parts = <String>[];
      if (streetAddress != null && streetAddress!.trim().isNotEmpty) {
        parts.add(streetAddress!.trim());
      }
      parts.add('GPS: ${latitude!.toStringAsFixed(5)}, ${longitude!.toStringAsFixed(5)}');
      return parts.join(' • ');
    }
    final manual = <String>[
      if (streetAddress != null && streetAddress!.trim().isNotEmpty) streetAddress!.trim(),
      if (landmark != null && landmark!.trim().isNotEmpty) 'Near $landmark',
      if (area != null && area!.trim().isNotEmpty) area!.trim(),
      if (pincode != null && pincode!.trim().isNotEmpty) 'PIN: $pincode',
    ];
    return manual.isNotEmpty ? manual.join(', ') : 'No location specified';
  }

  /// Construct a Complaint instance from a Firestore document snapshot.
  factory Complaint.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return Complaint.fromMap(doc.id, data);
  }

  /// Construct a Complaint instance from a Map and ID.
  factory Complaint.fromMap(String id, Map<String, dynamic> data) {
    // Category mapping
    final categoryId = data['category'] as String? ?? 'other';
    final category = ComplaintCategory.values.firstWhere(
      (c) => c.id == categoryId,
      orElse: () => ComplaintCategory.other,
    );

    // Location source mapping
    final locSourceStr = data['locationSource'] as String? ?? 'none';
    final locationSource = LocationSource.values.firstWhere(
      (s) => s.name == locSourceStr,
      orElse: () => LocationSource.none,
    );

    // DateTime conversions
    DateTime? parseTimestamp(dynamic val) {
      if (val is Timestamp) return val.toDate();
      if (val is String) return DateTime.tryParse(val);
      if (val is int) return DateTime.fromMillisecondsSinceEpoch(val);
      return null;
    }

    // Status history parsing
    final List<ComplaintStatusEvent> events = [];
    final rawHistory = data['statusHistory'];
    if (rawHistory is List) {
      for (final item in rawHistory) {
        if (item is Map<String, dynamic>) {
          events.add(ComplaintStatusEvent.fromMap(item));
        } else if (item is Map) {
          events.add(ComplaintStatusEvent.fromMap(Map<String, dynamic>.from(item)));
        }
      }
      // Sort chronologically (oldest to newest for forward timeline progression)
      events.sort((a, b) {
        if (a.timestamp == null && b.timestamp == null) return 0;
        if (a.timestamp == null) return -1;
        if (b.timestamp == null) return 1;
        return a.timestamp!.compareTo(b.timestamp!);
      });
    }

    return Complaint(
      id: id,
      citizenUid: data['citizenUid'] as String? ?? '',
      category: category,
      title: data['title'] as String? ?? '',
      description: data['description'] as String? ?? '',
      isUrgent: data['isUrgent'] as bool? ?? false,
      latitude: (data['latitude'] as num?)?.toDouble(),
      longitude: (data['longitude'] as num?)?.toDouble(),
      locationSource: locationSource,
      streetAddress: data['streetAddress'] as String?,
      landmark: data['landmark'] as String?,
      area: data['area'] as String?,
      pincode: data['pincode'] as String?,
      imagePath: data['imagePath'] as String?,
      status: ComplaintStatus.fromString(data['status'] as String?),
      createdAt: parseTimestamp(data['createdAt']),
      updatedAt: parseTimestamp(data['updatedAt']),
      assignedDepartment: data['assignedDepartment'] as String?,
      assignedMunicipality: data['assignedMunicipality'] as String?,
      assignedZone: data['assignedZone'] as String?,
      assignedWard: data['assignedWard'] as String?,
      assignedOfficerName: data['assignedOfficerName'] as String?,
      assignedOfficerUid: data['assignedOfficerUid'] as String?,
      authorityNotes: data['authorityNotes'] as String?,
      statusHistory: events,
      resolutionEvidencePath: data['resolutionEvidencePath'] as String?,
      resolutionNotes: data['resolutionNotes'] as String?,
      resolvedAt: parseTimestamp(data['resolvedAt']),
      duplicateOf: data['duplicateOf'] as String?,
      duplicateScore: (data['duplicateScore'] as num?)?.toDouble(),
      verifiedBy: data['verifiedBy'] as String?,
      citizenConfirmed: data['citizenConfirmed'] as bool? ?? false,
      citizenFeedback: data['citizenFeedback'] as String?,
    );
  }

  /// Convert to Firestore document map using FieldValue.serverTimestamp() for writes.
  Map<String, dynamic> toFirestoreMap({bool isCreate = true}) {
    final map = <String, dynamic>{
      'citizenUid': citizenUid,
      'category': category.id,
      'title': title.trim(),
      'description': description.trim(),
      'isUrgent': isUrgent,
      'locationSource': locationSource.name,
      'status': status.id,
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (isCreate) {
      map['createdAt'] = FieldValue.serverTimestamp();
    }

    if (latitude != null) map['latitude'] = latitude;
    if (longitude != null) map['longitude'] = longitude;
    if (streetAddress != null && streetAddress!.trim().isNotEmpty) {
      map['streetAddress'] = streetAddress!.trim();
    }
    if (landmark != null && landmark!.trim().isNotEmpty) {
      map['landmark'] = landmark!.trim();
    }
    if (area != null && area!.trim().isNotEmpty) {
      map['area'] = area!.trim();
    }
    if (pincode != null && pincode!.trim().isNotEmpty) {
      map['pincode'] = pincode!.trim();
    }
    if (imagePath != null && imagePath!.trim().isNotEmpty) {
      map['imagePath'] = imagePath!.trim();
    }
    if (assignedDepartment != null) {
      map['assignedDepartment'] = assignedDepartment;
    }
    if (assignedMunicipality != null) {
      map['assignedMunicipality'] = assignedMunicipality;
    }
    if (assignedZone != null) {
      map['assignedZone'] = assignedZone;
    }
    if (assignedWard != null) {
      map['assignedWard'] = assignedWard;
    }
    if (assignedOfficerName != null) {
      map['assignedOfficerName'] = assignedOfficerName;
    }
    if (assignedOfficerUid != null) {
      map['assignedOfficerUid'] = assignedOfficerUid;
    }
    if (authorityNotes != null) {
      map['authorityNotes'] = authorityNotes;
    }

    if (statusHistory.isNotEmpty) {
      map['statusHistory'] = statusHistory.map((e) => e.toMap()).toList();
    }

    if (resolutionEvidencePath != null && resolutionEvidencePath!.trim().isNotEmpty) {
      map['resolutionEvidencePath'] = resolutionEvidencePath!.trim();
    }
    if (resolutionNotes != null && resolutionNotes!.trim().isNotEmpty) {
      map['resolutionNotes'] = resolutionNotes!.trim();
    }
    if (resolvedAt != null) {
      map['resolvedAt'] = Timestamp.fromDate(resolvedAt!);
    }
    if (duplicateOf != null && duplicateOf!.trim().isNotEmpty) {
      map['duplicateOf'] = duplicateOf!.trim();
    }
    if (duplicateScore != null) {
      map['duplicateScore'] = duplicateScore;
    }
    if (verifiedBy != null && verifiedBy!.trim().isNotEmpty) {
      map['verifiedBy'] = verifiedBy!.trim();
    }
    if (citizenConfirmed) {
      map['citizenConfirmed'] = true;
    }
    if (citizenFeedback != null && citizenFeedback!.trim().isNotEmpty) {
      map['citizenFeedback'] = citizenFeedback!.trim();
    }

    return map;
  }
}
