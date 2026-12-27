import '../models/complaint_draft.dart';
export 'firestore_submission_service.dart';
export 'photo_storage_service.dart';

enum SubmissionStatus {
  success,
  boundaryNotConnected,
  validationError,
  networkError,
}

class SubmissionResult {
  const SubmissionResult({
    required this.status,
    required this.message,
    this.complaintId,
  });

  final SubmissionStatus status;
  final String message;
  final String? complaintId;

  bool get isSuccess => status == SubmissionStatus.success;
  bool get isBoundary => status == SubmissionStatus.boundaryNotConnected;
}

/// Abstract contract for complaint submission.
/// Follows strict boundary specifications: Phase 4 defines the interface and local draft retention;
/// Phase 5 will implement Cloud Firestore persistence and Cloud Storage upload.
abstract class ComplaintSubmissionInterface {
  Future<SubmissionResult> submitComplaint(
    ComplaintDraft draft, {
    void Function(double progress)? onPhotoUploadProgress,
  });
}

/// Phase 4 implementation enforcing strict submission boundary without generating fake tickets.
class Phase4SubmissionService implements ComplaintSubmissionInterface {
  const Phase4SubmissionService();

  @override
  Future<SubmissionResult> submitComplaint(
    ComplaintDraft draft, {
    void Function(double progress)? onPhotoUploadProgress,
  }) async {
    // Validate draft readiness
    if (!draft.isReadyForReview) {
      return const SubmissionResult(
        status: SubmissionStatus.validationError,
        message: 'Complaint draft is incomplete. Please ensure Category, Description, and Location are filled.',
      );
    }

    // Explicit boundary notice: never fabricate a mock complaint ID or false submission.
    return const SubmissionResult(
      status: SubmissionStatus.boundaryNotConnected,
      message:
          'Backend submission is scheduled for Phase 5 (Cloud Firestore & Storage integration). Your draft has been preserved in application memory.',
    );
  }
}
