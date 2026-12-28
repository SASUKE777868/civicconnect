import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'language_service.dart';

/// Data model representing a citizen's registered profile and residence location.
class CitizenProfile {
  const CitizenProfile({
    required this.fullName,
    this.phoneNumber,
    this.email,
    this.emailVerified = false,
    this.preferredLanguage = 'English',
    this.state = 'Andhra Pradesh',
    this.district,
    this.city,
    this.ward = '',
    this.locality,
    this.address = '',
    this.pincode = '',
    this.latitude,
    this.longitude,
    this.isCompleted = false,
    this.isLocationSecured = false,
    this.securedLocationTimestamp,
    this.municipalCorporation,
    this.zonalOffice,
    this.circleOffice,
    this.wardOffice,
    this.stateDepartment,
    this.createdAt,
    this.updatedAt,
  });

  final String fullName;
  final String? phoneNumber;
  final String? email;
  final bool emailVerified;
  final String preferredLanguage;
  final String? state;
  final String? district;
  final String? city;
  final String ward;
  final String? locality;
  final String address;
  final String pincode;
  final double? latitude;
  final double? longitude;
  final bool isCompleted;
  final bool isLocationSecured;
  final DateTime? securedLocationTimestamp;
  final String? municipalCorporation;
  final String? zonalOffice;
  final String? circleOffice;
  final String? wardOffice;
  final String? stateDepartment;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  Map<String, dynamic> toMap() {
    return {
      'fullName': fullName,
      'phoneNumber': phoneNumber,
      'email': email,
      'emailVerified': emailVerified,
      'preferredLanguage': preferredLanguage,
      'state': state,
      'district': district,
      'city': city,
      'ward': ward,
      'locality': locality ?? (ward.isNotEmpty ? ward : null),
      'address': address,
      'pincode': pincode,
      'latitude': latitude,
      'longitude': longitude,
      'isCompleted': isCompleted,
      'profileCompleted': isCompleted,
      'isLocationSecured': isLocationSecured || (latitude != null && longitude != null),
      'securedLocationTimestamp': securedLocationTimestamp?.toIso8601String(),
      'municipalCorporation': municipalCorporation,
      'zonalOffice': zonalOffice,
      'circleOffice': circleOffice,
      'wardOffice': wardOffice,
      'stateDepartment': stateDepartment,
      'createdAt': createdAt?.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String() ?? DateTime.now().toIso8601String(),
    };
  }

  factory CitizenProfile.fromMap(Map<String, dynamic> map) {
    final lat = (map['latitude'] as num?)?.toDouble();
    final lng = (map['longitude'] as num?)?.toDouble();
    return CitizenProfile(
      fullName: (map['fullName'] as String?)?.trim() ?? '',
      phoneNumber: map['phoneNumber'] as String?,
      email: (map['email'] as String?)?.trim(),
      emailVerified: map['emailVerified'] as bool? ?? false,
      preferredLanguage: (map['preferredLanguage'] as String?) ?? 'English',
      state: (map['state'] as String?) ?? 'Andhra Pradesh',
      district: (map['district'] as String?)?.trim(),
      city: (map['city'] as String?)?.trim(),
      ward: (map['ward'] as String?)?.trim() ?? '',
      locality: (map['locality'] as String?)?.trim() ?? (map['ward'] as String?)?.trim(),
      address: (map['address'] as String?)?.trim() ?? '',
      pincode: (map['pincode'] as String?)?.trim() ?? '',
      latitude: lat,
      longitude: lng,
      isCompleted: (map['profileCompleted'] as bool?) ??
          (map['isProfileCompleted'] as bool?) ??
          (map['isCompleted'] as bool?) ??
          false,
      isLocationSecured: (map['isLocationSecured'] as bool?) ?? (lat != null && lng != null),
      securedLocationTimestamp: _parseDateTime(map['securedLocationTimestamp']),
      municipalCorporation: map['municipalCorporation'] as String?,
      zonalOffice: map['zonalOffice'] as String?,
      circleOffice: map['circleOffice'] as String?,
      wardOffice: map['wardOffice'] as String?,
      stateDepartment: map['stateDepartment'] as String?,
      createdAt: _parseDateTime(map['createdAt']),
      updatedAt: _parseDateTime(map['updatedAt']),
    );
  }

  CitizenProfile copyWith({
    String? fullName,
    String? phoneNumber,
    String? email,
    bool? emailVerified,
    String? preferredLanguage,
    String? state,
    String? district,
    String? city,
    String? ward,
    String? locality,
    String? address,
    String? pincode,
    double? latitude,
    double? longitude,
    bool? isCompleted,
    bool? isLocationSecured,
    DateTime? securedLocationTimestamp,
    String? municipalCorporation,
    String? zonalOffice,
    String? circleOffice,
    String? wardOffice,
    String? stateDepartment,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return CitizenProfile(
      fullName: fullName ?? this.fullName,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      email: email ?? this.email,
      emailVerified: emailVerified ?? this.emailVerified,
      preferredLanguage: preferredLanguage ?? this.preferredLanguage,
      state: state ?? this.state,
      district: district ?? this.district,
      city: city ?? this.city,
      ward: ward ?? this.ward,
      locality: locality ?? this.locality,
      address: address ?? this.address,
      pincode: pincode ?? this.pincode,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      isCompleted: isCompleted ?? this.isCompleted,
      isLocationSecured: isLocationSecured ?? this.isLocationSecured,
      securedLocationTimestamp: securedLocationTimestamp ?? this.securedLocationTimestamp,
      municipalCorporation: municipalCorporation ?? this.municipalCorporation,
      zonalOffice: zonalOffice ?? this.zonalOffice,
      circleOffice: circleOffice ?? this.circleOffice,
      wardOffice: wardOffice ?? this.wardOffice,
      stateDepartment: stateDepartment ?? this.stateDepartment,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  static DateTime? _parseDateTime(dynamic val) {
    if (val == null) return null;
    if (val is Timestamp) return val.toDate();
    if (val is DateTime) return val;
    return DateTime.tryParse(val.toString());
  }
}

/// Service managing persistent citizen profile and location onboarding data.
class CitizenProfileService {
  CitizenProfileService({
    this.auth,
    this.firestore,
  });

  static final CitizenProfileService instance = CitizenProfileService();

  final FirebaseAuth? auth;
  final FirebaseFirestore? firestore;

  FirebaseAuth get _authInstance => auth ?? FirebaseAuth.instance;
  FirebaseFirestore get _firestoreInstance => firestore ?? FirebaseFirestore.instance;

  static const String _kFullName = 'citizen_full_name';
  static const String _kPhone = 'citizen_phone';
  static const String _kEmail = 'citizen_email';
  static const String _kEmailVerified = 'citizen_email_verified';
  static const String _kPreferredLanguage = 'citizen_preferred_language';
  static const String _kState = 'citizen_state';
  static const String _kDistrict = 'citizen_district';
  static const String _kCity = 'citizen_city';
  static const String _kWard = 'citizen_ward';
  static const String _kLocality = 'citizen_locality';
  static const String _kAddress = 'citizen_address';
  static const String _kPincode = 'citizen_pincode';
  static const String _kLatitude = 'citizen_latitude';
  static const String _kLongitude = 'citizen_longitude';
  static const String _kIsCompleted = 'citizen_profile_completed';

  /// Fetch citizen profile, attempting Firestore first and falling back to local SharedPreferences.
  Future<CitizenProfile?> getProfile({String? uid}) async {
    // 1. Try reading from Firestore if UID is available
    String? targetUid = uid;
    try {
      targetUid ??= _authInstance.currentUser?.uid;
    } catch (_) {}

    if (targetUid != null && targetUid.isNotEmpty) {
      try {
        final doc = await _firestoreInstance.collection('users').doc(targetUid).get();
        if (doc.exists && doc.data() != null) {
          var profile = CitizenProfile.fromMap(doc.data()!);
          // Preserve local completed status & name if Firestore doc was partially written
          // (e.g. from the web portal phone login).
          try {
            final prefs = await SharedPreferences.getInstance();
            final localCompleted = prefs.getBool(_kIsCompleted) ?? false;
            final localName = prefs.getString(_kFullName) ?? '';
            if (localCompleted && !profile.isCompleted) {
              profile = profile.copyWith(
                isCompleted: true,
                fullName: profile.fullName.isNotEmpty ? profile.fullName : localName,
              );
            }
          } catch (_) {}
          // Update local cache asynchronously for offline readiness
          _syncLocalCache(profile);
          return profile;
        }
      } catch (e) {
        debugPrint('Firestore getProfile note (falling back to cache): $e');
      }
    }

    // 2. Fall back to local SharedPreferences cache
    try {
      final prefs = await SharedPreferences.getInstance();
      final isCompleted = prefs.getBool(_kIsCompleted) ?? false;
      final fullName = prefs.getString(_kFullName);

      if (!isCompleted && (fullName == null || fullName.isEmpty)) {
        return null;
      }

      return CitizenProfile(
        fullName: fullName ?? '',
        phoneNumber: prefs.getString(_kPhone),
        email: prefs.getString(_kEmail),
        emailVerified: prefs.getBool(_kEmailVerified) ?? false,
        preferredLanguage: prefs.getString(_kPreferredLanguage) ?? 'English',
        state: prefs.getString(_kState) ?? 'Andhra Pradesh',
        district: prefs.getString(_kDistrict),
        city: prefs.getString(_kCity),
        ward: prefs.getString(_kWard) ?? '',
        locality: prefs.getString(_kLocality),
        address: prefs.getString(_kAddress) ?? '',
        pincode: prefs.getString(_kPincode) ?? '',
        latitude: prefs.getDouble(_kLatitude),
        longitude: prefs.getDouble(_kLongitude),
        isCompleted: isCompleted,
      );
    } catch (e) {
      debugPrint('CitizenProfileService.getProfile cache error: $e');
      return null;
    }
  }

  Future<void> _syncLocalCache(CitizenProfile profile) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kFullName, profile.fullName);
      if (profile.phoneNumber != null) {
        await prefs.setString(_kPhone, profile.phoneNumber!);
      }
      if (profile.email != null) {
        await prefs.setString(_kEmail, profile.email!);
      }
      await prefs.setBool(_kEmailVerified, profile.emailVerified);
      await prefs.setString(_kPreferredLanguage, profile.preferredLanguage);
      if (profile.state != null) {
        await prefs.setString(_kState, profile.state!);
      }
      if (profile.district != null) {
        await prefs.setString(_kDistrict, profile.district!);
      }
      if (profile.city != null) {
        await prefs.setString(_kCity, profile.city!);
      }
      await prefs.setString(_kWard, profile.ward);
      if (profile.locality != null) {
        await prefs.setString(_kLocality, profile.locality!);
      }
      await prefs.setString(_kAddress, profile.address);
      await prefs.setString(_kPincode, profile.pincode);
      if (profile.latitude != null) {
        await prefs.setDouble(_kLatitude, profile.latitude!);
      }
      if (profile.longitude != null) {
        await prefs.setDouble(_kLongitude, profile.longitude!);
      }
      await prefs.setBool(_kIsCompleted, profile.isCompleted);
    } catch (_) {}
  }

  /// Check whether the citizen has completed profile onboarding.
  Future<bool> isProfileCompleted({String? uid}) async {
    final profile = await getProfile(uid: uid);
    return profile != null && profile.isCompleted && profile.fullName.trim().isNotEmpty;
  }

  /// Fast-path profile completion check for instant OTP login navigation:
  /// checks SharedPreferences immediately (0 ms) and only queries Firestore
  /// with a strict 2.5s timeout if local cache is empty.
  Future<bool> isProfileCompletedFast({String? uid}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final localDone = prefs.getBool(_kIsCompleted) ?? false;
      final localName = (prefs.getString(_kFullName) ?? '').trim();
      if (localDone && localName.isNotEmpty) {
        // Refresh remote cache in background without blocking navigation
        getProfile(uid: uid).catchError((_) => null);
        return true;
      }
    } catch (_) {}
    return isProfileCompleted(uid: uid).timeout(
      const Duration(milliseconds: 2500),
      onTimeout: () => false,
    );
  }

  /// Persist citizen details locally and sync to Firebase Auth / Firestore.
  Future<void> saveProfile(CitizenProfile profile, {String? uid}) async {
    try {
      // 1. Persist to local cache immediately
      await _syncLocalCache(CitizenProfile(
        fullName: profile.fullName,
        phoneNumber: profile.phoneNumber,
        email: profile.email,
        emailVerified: profile.emailVerified,
        preferredLanguage: profile.preferredLanguage,
        state: profile.state,
        district: profile.district,
        city: profile.city,
        ward: profile.ward,
        locality: profile.locality,
        address: profile.address,
        pincode: profile.pincode,
        latitude: profile.latitude,
        longitude: profile.longitude,
        isLocationSecured: profile.isLocationSecured,
        securedLocationTimestamp: profile.securedLocationTimestamp,
        municipalCorporation: profile.municipalCorporation,
        zonalOffice: profile.zonalOffice,
        circleOffice: profile.circleOffice,
        wardOffice: profile.wardOffice,
        stateDepartment: profile.stateDepartment,
        isCompleted: true,
      ));

      // 2. Synchronize selected language with LanguageService
      _syncLanguageService(profile.preferredLanguage);

      // 3. Sync to Firebase Auth & Firestore
      try {
        User? user;
        try {
          user = _authInstance.currentUser;
        } catch (_) {}

        final targetUid = uid ?? user?.uid;
        final verifiedPhoneNumber = user?.phoneNumber ?? profile.phoneNumber;

        if (user != null && profile.fullName.trim().isNotEmpty) {
          try {
            await user.updateDisplayName(profile.fullName.trim());
          } catch (authErr) {
            debugPrint('Could not update Firebase displayName: $authErr');
          }
        }

        if (targetUid != null && targetUid.isNotEmpty) {
          try {
            final docRef = _firestoreInstance.collection('users').doc(targetUid);
            final docSnap = await docRef.get();

            final Map<String, dynamic> firestoreData = {
              'uid': targetUid,
              'fullName': profile.fullName.trim(),
              'phoneNumber': verifiedPhoneNumber,
              'email': profile.email?.trim().isNotEmpty == true ? profile.email!.trim() : null,
              'emailVerified': (user?.emailVerified == true) || profile.emailVerified,
              'preferredLanguage': profile.preferredLanguage,
              'state': profile.state?.trim().isNotEmpty == true ? profile.state!.trim() : 'Andhra Pradesh',
              'district': profile.district?.trim().isNotEmpty == true ? profile.district!.trim() : null,
              'city': profile.city?.trim().isNotEmpty == true ? profile.city!.trim() : null,
              'ward': profile.ward.trim(),
              'locality': profile.locality?.trim().isNotEmpty == true
                  ? profile.locality!.trim()
                  : (profile.ward.trim().isNotEmpty ? profile.ward.trim() : null),
              'address': profile.address.trim().isNotEmpty ? profile.address.trim() : null,
              'pincode': profile.pincode.trim().isNotEmpty ? profile.pincode.trim() : null,
              'latitude': profile.latitude,
              'longitude': profile.longitude,
              'profileCompleted': true,
              'isProfileCompleted': true,
              'updatedAt': FieldValue.serverTimestamp(),
            };

            // Preserve original createdAt timestamp
            if (!docSnap.exists || docSnap.data()?['createdAt'] == null) {
              firestoreData['createdAt'] = FieldValue.serverTimestamp();
            }

            await docRef.set(firestoreData, SetOptions(merge: true));
          } catch (fsErr) {
            debugPrint('Firestore profile save note: $fsErr');
            // Re-throw if it is a security or network error on explicit save
            if (fsErr.toString().contains('permission-denied')) {
              rethrow;
            }
          }
        }
      } catch (fbErr) {
        debugPrint('Firebase profile sync fallback note: $fbErr');
      }
    } catch (e) {
      debugPrint('CitizenProfileService.saveProfile error: $e');
      rethrow;
    }
  }

  void _syncLanguageService(String langName) {
    try {
      final normalized = langName.trim().toLowerCase();
      if (normalized.isEmpty) return;
      for (final option in LanguageService.instance.supportedLanguages) {
        if (normalized == option.code.toLowerCase() ||
            normalized == option.englishName.toLowerCase() ||
            normalized == option.nativeName.toLowerCase() ||
            normalized == option.combinedLabel.toLowerCase() ||
            normalized.contains(option.englishName.toLowerCase()) ||
            normalized.contains(option.nativeName.toLowerCase())) {
          LanguageService.instance.setLanguage(option.code);
          return;
        }
      }
    } catch (_) {}
  }

  /// Clear profile cache upon sign out.
  Future<void> clearProfile() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_kFullName);
      await prefs.remove(_kPhone);
      await prefs.remove(_kEmail);
      await prefs.remove(_kEmailVerified);
      await prefs.remove(_kPreferredLanguage);
      await prefs.remove(_kState);
      await prefs.remove(_kDistrict);
      await prefs.remove(_kCity);
      await prefs.remove(_kWard);
      await prefs.remove(_kLocality);
      await prefs.remove(_kAddress);
      await prefs.remove(_kPincode);
      await prefs.remove(_kLatitude);
      await prefs.remove(_kLongitude);
      await prefs.remove(_kIsCompleted);
    } catch (e) {
      debugPrint('CitizenProfileService.clearProfile error: $e');
    }
  }

  /// Update email verification status for citizen profile locally and in Firestore.
  Future<void> updateEmailVerification({
    required bool emailVerified,
    String? email,
    String? uid,
  }) async {
    final current = await getProfile(uid: uid);
    if (current != null) {
      final updated = current.copyWith(
        emailVerified: emailVerified,
        email: (email != null && email.trim().isNotEmpty) ? email.trim() : current.email,
        updatedAt: DateTime.now(),
      );
      await saveProfile(updated, uid: uid);
    } else {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kEmailVerified, emailVerified);
      if (email != null && email.trim().isNotEmpty) {
        await prefs.setString(_kEmail, email.trim());
      }
    }
  }
}
