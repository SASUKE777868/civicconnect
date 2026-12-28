import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/complaint.dart';
import '../models/complaint_category.dart';
import '../models/complaint_draft.dart';

/// Saved login metadata persisted safely on-device (never stores raw passwords).
class SavedLoginDetails {
  const SavedLoginDetails({
    this.uid,
    this.phoneNumber,
    this.email,
    this.displayName,
    this.authMethod,
    this.lastLoginIso,
  });

  final String? uid;
  final String? phoneNumber;
  final String? email;
  final String? displayName;
  final String? authMethod;
  final String? lastLoginIso;

  Map<String, dynamic> toJson() => {
        'uid': uid,
        'phoneNumber': phoneNumber,
        'email': email,
        'displayName': displayName,
        'authMethod': authMethod,
        'lastLoginIso': lastLoginIso,
      };

  factory SavedLoginDetails.fromJson(Map<String, dynamic> map) {
    return SavedLoginDetails(
      uid: map['uid'] as String?,
      phoneNumber: map['phoneNumber'] as String?,
      email: map['email'] as String?,
      displayName: map['displayName'] as String?,
      authMethod: map['authMethod'] as String?,
      lastLoginIso: map['lastLoginIso'] as String?,
    );
  }
}

/// Persistent local store for citizen user data:
/// - Previous tickets / complaints (instant offline load + fallback)
/// - Saved login details (phone number, email, display name, auth method, last login time)
class UserDataStore {
  UserDataStore._();

  static const String _kLoginDetailsKey = 'cc_saved_login_details_v1';
  static const String _kComplaintsPrefix = 'cc_cached_complaints_v1_';
  static const int _maxCachedComplaints = 50;

  /// Saves the citizen's login metadata safely to SharedPreferences.
  static Future<void> saveLoginDetails({
    required String uid,
    String? phoneNumber,
    String? email,
    String? displayName,
    required String authMethod,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final existing = await getSavedLoginDetails();
      final merged = SavedLoginDetails(
        uid: uid.isNotEmpty ? uid : existing?.uid,
        phoneNumber: (phoneNumber != null && phoneNumber.isNotEmpty)
            ? phoneNumber
            : existing?.phoneNumber,
        email: (email != null && email.isNotEmpty) ? email : existing?.email,
        displayName: (displayName != null && displayName.isNotEmpty)
            ? displayName
            : existing?.displayName,
        authMethod: authMethod,
        lastLoginIso: DateTime.now().toIso8601String(),
      );
      await prefs.setString(_kLoginDetailsKey, jsonEncode(merged.toJson()));
    } catch (_) {}
  }

  /// Retrieves previously saved login details for quick sign-in & profile continuity.
  static Future<SavedLoginDetails?> getSavedLoginDetails() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kLoginDetailsKey);
      if (raw == null || raw.isEmpty) return null;
      return SavedLoginDetails.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  /// Saves or updates a single complaint in the user's local ticket cache.
  static Future<void> saveComplaint(Complaint complaint) async {
    try {
      final uid = complaint.citizenUid.isNotEmpty ? complaint.citizenUid : 'default';
      final current = await loadCachedComplaints(uid);
      final updated = <Complaint>[
        complaint,
        ...current.where((c) => c.id != complaint.id),
      ].take(_maxCachedComplaints).toList();
      await syncComplaints(uid, updated);
    } catch (_) {}
  }

  /// Persists the latest list of user complaints locally for offline & instant access.
  static Future<void> syncComplaints(String uid, List<Complaint> complaints) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = '$_kComplaintsPrefix${uid.isEmpty ? 'default' : uid}';
      final serialized = complaints
          .take(_maxCachedComplaints)
          .map(_complaintToJson)
          .toList();
      await prefs.setString(key, jsonEncode(serialized));
    } catch (_) {}
  }

  /// Loads cached previous complaints for the given citizen UID.
  static Future<List<Complaint>> loadCachedComplaints(String uid) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = '$_kComplaintsPrefix${uid.isEmpty ? 'default' : uid}';
      final raw = prefs.getString(key);
      if (raw == null || raw.isEmpty) return <Complaint>[];
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .whereType<Map<String, dynamic>>()
          .map(_complaintFromJson)
          .toList();
    } catch (_) {
      return <Complaint>[];
    }
  }

  static Map<String, dynamic> _complaintToJson(Complaint c) => {
        'id': c.id,
        'citizenUid': c.citizenUid,
        'title': c.title,
        'description': c.description,
        'category': c.category.name,
        'status': c.status.name,
        'createdAt': c.createdAt?.toIso8601String(),
        'updatedAt': c.updatedAt?.toIso8601String(),
        'locationSource': c.locationSource.name,
        'streetAddress': c.streetAddress,
        'area': c.area,
        'landmark': c.landmark,
        'latitude': c.latitude,
        'longitude': c.longitude,
        'imagePath': c.imagePath,
        'isUrgent': c.isUrgent,
        'assignedDepartment': c.assignedDepartment,
        'assignedWard': c.assignedWard,
        'resolutionNotes': c.resolutionNotes,
      };

  static Complaint _complaintFromJson(Map<String, dynamic> m) {
    final catName = (m['category'] as String?) ?? 'other';
    final statusName = (m['status'] as String?) ?? 'submitted';
    final locName = (m['locationSource'] as String?) ?? 'none';

    final category = ComplaintCategory.values.firstWhere(
      (e) => e.name == catName,
      orElse: () => ComplaintCategory.other,
    );
    final status = ComplaintStatus.values.firstWhere(
      (e) => e.name == statusName,
      orElse: () => ComplaintStatus.submitted,
    );
    final locationSource = LocationSource.values.firstWhere(
      (e) => e.name == locName,
      orElse: () => LocationSource.none,
    );

    final createdAt = DateTime.tryParse((m['createdAt'] as String?) ?? '') ?? DateTime.now();
    final updatedAt = DateTime.tryParse((m['updatedAt'] as String?) ?? '') ?? createdAt;

    return Complaint(
      id: (m['id'] as String?) ?? '',
      citizenUid: (m['citizenUid'] as String?) ?? '',
      title: (m['title'] as String?) ?? 'Civic Complaint',
      description: (m['description'] as String?) ?? '',
      category: category,
      status: status,
      createdAt: createdAt,
      updatedAt: updatedAt,
      locationSource: locationSource,
      streetAddress: m['streetAddress'] as String?,
      area: m['area'] as String?,
      landmark: m['landmark'] as String?,
      latitude: (m['latitude'] as num?)?.toDouble(),
      longitude: (m['longitude'] as num?)?.toDouble(),
      imagePath: m['imagePath'] as String?,
      isUrgent: (m['isUrgent'] as bool?) ?? false,
      assignedDepartment: m['assignedDepartment'] as String?,
      assignedWard: m['assignedWard'] as String?,
      resolutionNotes: m['resolutionNotes'] as String?,
    );
  }
}
