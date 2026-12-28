import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/complaint.dart';
import '../models/complaint_draft.dart';
import 'civic_ai.dart';
import 'submission_service.dart';
import 'user_data_store.dart';

/// Production-ready Firestore & Firebase Storage complaint submission service.
/// Enforces authentication verification, atomic submission order, idempotent retry reconciliation,
/// draft preservation on failure, and genuine document ID attribution.
class FirestoreSubmissionService implements ComplaintSubmissionInterface {
  FirestoreSubmissionService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    PhotoStorageService? photoStorageService,
  })  : _customFirestore = firestore,
        _customAuth = auth,
        _customPhotoStorageService = photoStorageService;

  final FirebaseFirestore? _customFirestore;
  final FirebaseAuth? _customAuth;
  final PhotoStorageService? _customPhotoStorageService;

  FirebaseFirestore get firestore => _customFirestore ?? FirebaseFirestore.instance;
  FirebaseAuth get auth => _customAuth ?? FirebaseAuth.instance;
  PhotoStorageService get photoStorageService => _customPhotoStorageService ?? PhotoStorageService();

  static const String complaintsCollection = 'complaints';

  @override
  Future<SubmissionResult> submitComplaint(
    ComplaintDraft draft, {
    void Function(double progress)? onPhotoUploadProgress,
  }) async {
    // 1. Verify Authentication
    User? currentUser;
    try {
      currentUser = auth.currentUser;
    } catch (_) {
      // Handles uninitialized Firebase in widget testing or guest environment
      return const SubmissionResult(
        status: SubmissionStatus.boundaryNotConnected,
        message: 'Authentication required. Please sign in to submit a complaint.',
      );
    }
    if (currentUser == null) {
      return const SubmissionResult(
        status: SubmissionStatus.boundaryNotConnected,
        message: 'Authentication required. Please sign in to submit a complaint.',
      );
    }
    final String citizenUid = currentUser.uid;
    draft.citizenUid = citizenUid;

    // 2. Validate Complaint Draft Readiness
    if (!draft.isReadyForReview) {
      return const SubmissionResult(
        status: SubmissionStatus.validationError,
        message: 'Complaint is incomplete. Please ensure Category, Description, and Location are provided.',
      );
    }

    // 3. Idempotency Strategy: Deterministic document reference derived from draft
    final String complaintId = draft.idempotencyKey;
    final DocumentReference docRef = firestore.collection(complaintsCollection).doc(complaintId);

    String? uploadedStoragePath = draft.remoteImagePath;

    try {
      // 4. Handle Photo Upload (Separated from Firestore write)
      if (draft.photoAttached && draft.imageBytes != null && uploadedStoragePath == null) {
        try {
          final uploadResult = await photoStorageService.uploadComplaintPhoto(
            citizenUid: citizenUid,
            bytes: draft.imageBytes!,
            originalFileName: draft.imageFileName ?? 'complaint_photo.jpg',
            onProgress: onPhotoUploadProgress,
          );
          uploadedStoragePath = uploadResult.storagePath;
          draft.remoteImagePath = uploadedStoragePath; // Cache for retry resilience
        } on Exception catch (uploadErr) {
          final cleanErr = uploadErr.toString().replaceAll('Exception:', '').trim().replaceAll(RegExp(r'\.+$'), '');
          return SubmissionResult(
            status: SubmissionStatus.networkError,
            message: 'Photo upload failed: $cleanErr. Your draft has been preserved.',
          );
        }
      }

      // 5. Instant Offline AI/ML Duplicate Detection (< 1 ms, zero network lag)
      CivicDuplicateMatch? duplicateMatch;
      try {
        final cached = await UserDataStore.loadCachedComplaints(citizenUid);
        final existing = cached.where((c) => c.id != complaintId).toList();
        if (existing.isNotEmpty) {
          duplicateMatch = CivicAI.instance.detectDuplicate(
            description: '${draft.title} ${draft.description}',
            category: draft.category!,
            existing: existing,
            latitude: draft.latitude,
            longitude: draft.longitude,
          );
        }
      } catch (_) {
        // Non-blocking: never delay complaint submission
      }

      // 6. Construct Firestore Complaint Model
      final complaint = Complaint(
        id: complaintId,
        citizenUid: citizenUid,
        category: draft.category!,
        title: draft.title.trim(),
        description: draft.description.trim(),
        isUrgent: draft.isUrgent,
        latitude: draft.latitude,
        longitude: draft.longitude,
        locationSource: draft.locationSource,
        streetAddress: draft.streetAddress.trim().isNotEmpty ? draft.streetAddress.trim() : null,
        landmark: draft.landmark.trim().isNotEmpty ? draft.landmark.trim() : null,
        area: draft.area.trim().isNotEmpty ? draft.area.trim() : null,
        pincode: draft.pincode.trim().isNotEmpty ? draft.pincode.trim() : null,
        imagePath: uploadedStoragePath,
        duplicateOf: duplicateMatch?.complaintId,
        duplicateScore: duplicateMatch?.score,
        status: ComplaintStatus.submitted,
        statusHistory: [
          ComplaintStatusEvent(
            status: ComplaintStatus.submitted,
            timestamp: DateTime.now(),
            note: duplicateMatch != null
                ? 'Complaint registered (CivicAI noticed similar active ticket ${duplicateMatch.complaintId})'
                : 'Complaint registered by citizen',
            updatedBy: 'citizen',
          ),
        ],
      );

      // 7. Single Idempotent Document Write in Cloud Firestore (no extra pre-read round-trip)
      await docRef
          .set(complaint.toFirestoreMap(isCreate: true), SetOptions(merge: true))
          .timeout(
        const Duration(seconds: 12),
        onTimeout: () {
          throw TimeoutException(
            'Connection timed out while recording complaint. Your draft is preserved for retry.',
          );
        },
      );

      // 8. Cache locally immediately + Dispatch initial Citizen Notification (fire-and-forget)
      unawaited(UserDataStore.saveComplaint(complaint));
      unawaited(
        firestore.collection('notifications').add({
          'complaintId': complaintId,
          'citizenUid': citizenUid,
          'title': draft.title.trim(),
          'status': 'Pending',
          'message': duplicateMatch != null
              ? 'Complaint registered & flagged as similar to ${duplicateMatch.complaintId}.'
              : 'Complaint registered and routed to municipal authorities.',
          'updatedBy': 'CivicConnect App',
          'read': false,
          'createdAt': FieldValue.serverTimestamp(),
        }).catchError((_) => firestore.collection('notifications').doc()),
      );

      // 9. Confirmed Success: Return real complaint ID
      return SubmissionResult(
        status: SubmissionStatus.success,
        message: duplicateMatch != null
            ? 'Complaint registered (CivicAI flagged similar nearby ticket ${duplicateMatch.complaintId}).'
            : 'Complaint registered successfully with municipal authorities.',
        complaintId: complaintId,
      );
    } on TimeoutException catch (e) {
      return SubmissionResult(
        status: SubmissionStatus.networkError,
        message: e.message ?? 'Submission timed out. Your draft has been preserved for retry.',
      );
    } on FirebaseException catch (e) {
      // Clean up orphaned upload only on permanent permission rejection
      if (e.code == 'permission-denied' && uploadedStoragePath != null) {
        await photoStorageService.deletePhoto(uploadedStoragePath);
        draft.remoteImagePath = null;
      }
      return SubmissionResult(
        status: SubmissionStatus.networkError,
        message: _mapFirebaseException(e),
      );
    } catch (e) {
      return SubmissionResult(
        status: SubmissionStatus.networkError,
        message: 'Submission failed: ${e.toString().replaceAll('Exception:', '').trim()}. Your draft is preserved.',
      );
    }
  }

  String _mapFirebaseException(FirebaseException e) {
    switch (e.code) {
      case 'permission-denied':
        return 'Permission denied. You do not have authorization to create complaint records.';
      case 'unavailable':
        return 'Cloud services are temporarily unavailable. Your draft has been preserved. Please retry shortly.';
      case 'unauthenticated':
        return 'Your login session has expired. Please sign in again.';
      case 'deadline-exceeded':
        return 'Connection timed out while recording complaint. Your draft is preserved for retry.';
      default:
        return e.message ?? 'An unexpected Firebase error occurred during submission.';
    }
  }
}
