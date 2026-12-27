import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_spacing.dart';
import '../../models/complaint.dart';
import '../../models/complaint_category.dart';
import '../../services/photo_storage_service.dart';
import '../../widgets/civic_button.dart';
import '../../widgets/civic_card.dart';
import '../report/municipal_e_ticket_screen.dart';

/// Complaint Details screen showing real grievance metadata, Firestore document ID,
/// verified chronological status history, authorized live snapshot updates, and secure photo evidence.
class ComplaintDetailsScreen extends StatefulWidget {
  const ComplaintDetailsScreen({
    super.key,
    this.complaint,
    this.complaintId,
    this.firestore,
    this.auth,
    this.photoStorageService,
    this.category = ComplaintCategory.roadPothole,
    this.title = 'Complaint Inspection View',
    this.description = 'Complaint details will display here when reviewing an active record.',
    this.location = 'Civic Center, Main Road',
    this.statusLabel = 'Submitted',
  });

  final Complaint? complaint;
  final String? complaintId;
  final FirebaseFirestore? firestore;
  final FirebaseAuth? auth;
  final PhotoStorageService? photoStorageService;
  final ComplaintCategory category;
  final String title;
  final String description;
  final String location;
  final String statusLabel;

  @override
  State<ComplaintDetailsScreen> createState() => _ComplaintDetailsScreenState();
}

class _ComplaintDetailsScreenState extends State<ComplaintDetailsScreen> {
  FirebaseFirestore? _firestore;
  FirebaseAuth? _auth;
  PhotoStorageService? _photoStorageService;

  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _complaintSubscription;
  Complaint? _liveComplaint;

  bool _isLoading = false;
  String? _errorMessage;
  bool _isAccessDenied = false;
  bool _isNotFound = false;

  Future<String?>? _photoUrlFuture;
  Future<String?>? _resolutionPhotoUrlFuture;
  final TextEditingController _confirmFeedbackController = TextEditingController();
  bool _isConfirming = false;

  @override
  void initState() {
    super.initState();

    try {
      _firestore = widget.firestore ?? FirebaseFirestore.instance;
      _auth = widget.auth ?? FirebaseAuth.instance;
      _photoStorageService = widget.photoStorageService ?? PhotoStorageService();
    } catch (_) {
      // Safe fallback for widget tests without Firebase Core
      _photoStorageService = widget.photoStorageService ?? PhotoStorageService();
    }

    _liveComplaint = widget.complaint;
    _verifyAccessAndInitMedia(_liveComplaint);

    final targetId = widget.complaintId ?? widget.complaint?.id;
    if (targetId != null && targetId.isNotEmpty && _firestore != null && !_isAccessDenied) {
      _startLiveSnapshotListener(targetId);
    }
  }

  void _verifyAccessAndInitMedia(Complaint? complaint) {
    if (complaint == null) return;

    final currentUser = _auth?.currentUser;
    // Strict client authorization check: citizen can only view their own complaint
    if (currentUser != null &&
        complaint.citizenUid.isNotEmpty &&
        complaint.citizenUid != currentUser.uid) {
      _isAccessDenied = true;
      return;
    }

    if (complaint.hasPhoto && _photoStorageService != null) {
      _photoUrlFuture = _photoStorageService!.getPhotoDownloadUrl(complaint.imagePath!);
    }
    if (complaint.resolutionEvidencePath != null &&
        complaint.resolutionEvidencePath!.trim().isNotEmpty &&
        _photoStorageService != null) {
      _resolutionPhotoUrlFuture =
          _photoStorageService!.getPhotoDownloadUrl(complaint.resolutionEvidencePath!);
    }
  }

  void _startLiveSnapshotListener(String docId) {
    setState(() {
      _isLoading = _liveComplaint == null;
      _errorMessage = null;
    });

    _complaintSubscription = _firestore!
        .collection('complaints')
        .doc(docId)
        .snapshots()
        .listen(
      (snapshot) {
        if (!mounted) return;

        if (!snapshot.exists) {
          setState(() {
            _isNotFound = true;
            _isLoading = false;
          });
          return;
        }

        final updatedComplaint = Complaint.fromFirestore(snapshot);
        final currentUser = _auth?.currentUser;

        // Authorization validation on real-time stream updates
        if (currentUser != null &&
            updatedComplaint.citizenUid.isNotEmpty &&
            updatedComplaint.citizenUid != currentUser.uid) {
          setState(() {
            _isAccessDenied = true;
            _isLoading = false;
          });
          return;
        }

        // Refresh media futures if paths changed
        if (updatedComplaint.imagePath != _liveComplaint?.imagePath &&
            updatedComplaint.hasPhoto &&
            _photoStorageService != null) {
          _photoUrlFuture = _photoStorageService!.getPhotoDownloadUrl(updatedComplaint.imagePath!);
        }

        if (updatedComplaint.resolutionEvidencePath != _liveComplaint?.resolutionEvidencePath &&
            updatedComplaint.resolutionEvidencePath != null &&
            _photoStorageService != null) {
          _resolutionPhotoUrlFuture =
              _photoStorageService!.getPhotoDownloadUrl(updatedComplaint.resolutionEvidencePath!);
        }

        setState(() {
          _liveComplaint = updatedComplaint;
          _isNotFound = false;
          _isAccessDenied = false;
          _isLoading = false;
          _errorMessage = null;
        });
      },
      onError: (err) {
        if (!mounted) return;
        setState(() {
          _errorMessage = err.toString();
          _isLoading = false;
        });
      },
    );
  }

  @override
  void dispose() {
    _complaintSubscription?.cancel();
    _confirmFeedbackController.dispose();
    super.dispose();
  }

  Future<void> _handleCitizenConfirmation(Complaint complaint, {required bool confirmed}) async {
    if (_firestore == null || _isConfirming) return;
    setState(() => _isConfirming = true);
    final feedback = _confirmFeedbackController.text.trim();
    final nextStatus = confirmed ? 'closed' : 'in_progress';
    final actor = _auth?.currentUser?.phoneNumber ?? _auth?.currentUser?.uid ?? 'citizen';

    try {
      await _firestore!.collection('complaints').doc(complaint.id).update({
        'status': nextStatus,
        'citizenConfirmed': confirmed,
        'citizenFeedback': feedback,
        'citizenConfirmedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'statusHistory': FieldValue.arrayUnion([
          {
            'status': nextStatus,
            'timestamp': DateTime.now().toIso8601String(),
            'note': confirmed
                ? 'Citizen confirmed resolution${feedback.isNotEmpty ? ': $feedback' : ''}'
                : 'Citizen reopened issue${feedback.isNotEmpty ? ': $feedback' : ''}',
            'updatedBy': actor,
          }
        ]),
      });

      unawaited(
        _firestore!.collection('notifications').add({
          'complaintId': complaint.id,
          'citizenUid': complaint.citizenUid,
          'title': complaint.title,
          'status': confirmed ? 'Confirmed' : 'In Progress',
          'message': confirmed
              ? 'Resolution confirmed by citizen. Ticket closed.'
              : 'Citizen requested follow-up; ticket reopened for field team.',
          'updatedBy': actor,
          'read': false,
          'createdAt': FieldValue.serverTimestamp(),
        }).catchError((_) => _firestore!.collection('notifications').doc()),
      );

      if (!mounted) return;
      _confirmFeedbackController.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            confirmed
                ? 'Thank you! Resolution confirmed & ticket closed.'
                : 'Issue reopened and sent back to the department field team.',
          ),
          backgroundColor: confirmed ? AppColors.success : AppColors.warning,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not submit confirmation: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _isConfirming = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isAccessDenied) {
      return _buildAccessDeniedScreen();
    }

    if (_isNotFound) {
      return _buildNotFoundScreen();
    }

    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Complaint Details')),
        body: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(strokeWidth: 2.5),
              SizedBox(height: AppSpacing.md),
              Text(
                'Fetching grievance details...',
                style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
      );
    }

    if (_errorMessage != null && _liveComplaint == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Complaint Details')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.cloud_off_rounded, size: 48, color: AppColors.error),
                const SizedBox(height: AppSpacing.md),
                const Text(
                  'Connection Error',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  _errorMessage!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                ),
                const SizedBox(height: AppSpacing.lg),
                CivicButton(
                  label: 'Retry',
                  variant: CivicButtonVariant.outline,
                  onPressed: () {
                    final targetId = widget.complaintId ?? widget.complaint?.id;
                    if (targetId != null) _startLiveSnapshotListener(targetId);
                  },
                ),
              ],
            ),
          ),
        ),
      );
    }

    final complaint = _liveComplaint ?? widget.complaint;
    final effectiveCategory = complaint?.category ?? widget.category;
    final effectiveTitle = complaint?.title.isNotEmpty == true ? complaint!.title : widget.title;
    final effectiveDescription =
        complaint?.description.isNotEmpty == true ? complaint!.description : widget.description;
    final effectiveLocation = complaint != null ? complaint.formattedLocation : widget.location;
    final effectiveStatus = complaint?.formattedStatus ?? widget.statusLabel;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Complaint Details'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Back',
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.confirmation_number_outlined),
            tooltip: 'View Official E-Ticket',
            onPressed: () {
              final activeComplaint = _liveComplaint ?? widget.complaint;
              final targetId = widget.complaintId ?? activeComplaint?.id ?? 'UNKNOWN';
              if (activeComplaint != null) {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => MunicipalETicketScreen(
                      complaint: activeComplaint,
                      complaintId: targetId,
                    ),
                  ),
                );
              }
            },
          ),
        ],
      ),
      body: ListView(
        padding: AppSpacing.pagePadding,
        children: [
          // Municipal E-Ticket Banner
          Container(
            margin: const EdgeInsets.only(bottom: AppSpacing.md),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.chakraNavy,
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              boxShadow: [
                BoxShadow(
                  color: AppColors.chakraNavy.withValues(alpha: 0.25),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              children: [
                const Icon(Icons.confirmation_number_rounded, color: Color(0xFFFFCC80), size: 22),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'OFFICIAL MUNICIPAL E-TICKET',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFFFFCC80),
                          letterSpacing: 0.5,
                        ),
                      ),
                      Text(
                        () {
                          final rawId = (widget.complaintId ?? complaint?.id ?? '').toUpperCase().replaceAll('-', '');
                          final short = rawId.length > 8 ? rawId.substring(0, 8) : rawId;
                          return 'MUNI-KA-TKT-$short';
                        }(),
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          fontFamily: 'monospace',
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.white,
                    backgroundColor: Colors.white.withValues(alpha: 0.15),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  ),
                  onPressed: () {
                    final activeComplaint = _liveComplaint ?? widget.complaint;
                    final targetId = widget.complaintId ?? activeComplaint?.id ?? 'UNKNOWN';
                    if (activeComplaint != null) {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (context) => MunicipalETicketScreen(
                            complaint: activeComplaint,
                            complaintId: targetId,
                          ),
                        ),
                      );
                    }
                  },
                  child: const Text('View Ticket', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          ),
          // 1. Complaint Header Card
          CivicCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top row: Category & Status Badge
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.primaryContainer,
                        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(effectiveCategory.icon, size: 14, color: AppColors.primary),
                          const SizedBox(width: 4),
                          Text(
                            effectiveCategory.displayName,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 4),
                      decoration: BoxDecoration(
                        color: _getStatusBgColor(complaint?.status ?? ComplaintStatus.submitted),
                        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                      ),
                      child: Text(
                        effectiveStatus,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: _getStatusTextColor(complaint?.status ?? ComplaintStatus.submitted),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),

                // Complaint ID Badge
                if (complaint != null) ...[
                  Row(
                    children: [
                      const Icon(Icons.tag_rounded, size: 14, color: AppColors.textMuted),
                      const SizedBox(width: 2),
                      SelectableText(
                        'ID: ${complaint.id}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          fontFamily: 'monospace',
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                ],

                // Title
                Text(
                  effectiveTitle,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),

                // Description
                Text(
                  effectiveDescription,
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                    height: 1.4,
                  ),
                ),

                const SizedBox(height: AppSpacing.md),
                const Divider(),
                const SizedBox(height: AppSpacing.sm),

                // Location Details
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      complaint?.hasGps == true ? Icons.gps_fixed_rounded : Icons.place_outlined,
                      size: 18,
                      color: complaint?.hasGps == true ? AppColors.accentDark : AppColors.textMuted,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text(
                        effectiveLocation,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                          height: 1.3,
                        ),
                      ),
                    ),
                  ],
                ),

                // Timestamp
                if (complaint?.createdAt != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Row(
                    children: [
                      const Icon(Icons.access_time_rounded, size: 16, color: AppColors.textMuted),
                      const SizedBox(width: AppSpacing.xs),
                      Text(
                        'Submitted on ${_formatDate(complaint!.createdAt!)}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ],

                // Assigned Department (if authority routed)
                if (complaint?.assignedDepartment != null &&
                    complaint!.assignedDepartment!.trim().isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Row(
                    children: [
                      const Icon(Icons.account_balance_outlined, size: 16, color: AppColors.primary),
                      const SizedBox(width: AppSpacing.xs),
                      Text(
                        'Department: ${complaint.assignedDepartment}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ],

                // Assigned Officer (if assigned)
                if (complaint?.assignedOfficerName != null &&
                    complaint!.assignedOfficerName!.trim().isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Row(
                    children: [
                      const Icon(Icons.badge_outlined, size: 16, color: AppColors.primaryDark),
                      const SizedBox(width: AppSpacing.xs),
                      Text(
                        'Assigned Officer: ${complaint.assignedOfficerName}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primaryDark,
                        ),
                      ),
                    ],
                  ),
                ],

                // Assigned Municipality (if recorded)
                if (complaint?.assignedMunicipality != null &&
                    complaint!.assignedMunicipality!.trim().isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Row(
                    children: [
                      const Icon(Icons.location_city_rounded, size: 16, color: AppColors.textSecondary),
                      const SizedBox(width: AppSpacing.xs),
                      Text(
                        'Authority: ${complaint.assignedMunicipality}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),

          // 2. Photo Evidence Card (if photo exists)
          if (complaint?.hasPhoto == true) ...[
            const SizedBox(height: AppSpacing.md),
            const Text(
              'Photo Evidence',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            CivicCard(
              child: FutureBuilder<String?>(
                future: _photoUrlFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return Container(
                      height: 180,
                      color: AppColors.surfaceVariant,
                      child: const Center(
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    );
                  }
                  if (snapshot.hasData && snapshot.data != null) {
                    return ClipRRect(
                      borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                      child: Image.network(
                        snapshot.data!,
                        height: 220,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => Container(
                          height: 140,
                          color: AppColors.surfaceVariant,
                          child: const Center(
                            child: Icon(
                              Icons.broken_image_outlined,
                              size: 36,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ),
                      ),
                    );
                  }
                  return Container(
                    height: 120,
                    color: AppColors.surfaceVariant,
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.image_outlined, size: 32, color: AppColors.textMuted),
                          const SizedBox(height: 4),
                          Text(
                            'Evidence Path: ${complaint!.imagePath}',
                            style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],

          // 3. Resolution Evidence Card (if resolved and evidence is present)
          if (complaint != null && complaint.hasResolutionEvidence) ...[
            const SizedBox(height: AppSpacing.md),
            const Text(
              'Verified Resolution Evidence',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.success,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            CivicCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.verified_rounded, size: 20, color: AppColors.success),
                      const SizedBox(width: AppSpacing.xs),
                      const Text(
                        'Issue Resolved by Municipal Authority',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.success,
                        ),
                      ),
                    ],
                  ),
                  if (complaint.resolvedAt != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Completed on ${_formatDate(complaint.resolvedAt!)}',
                      style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                    ),
                  ],
                  if (complaint.resolutionNotes != null &&
                      complaint.resolutionNotes!.trim().isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      complaint.resolutionNotes!,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                  ],
                  if (complaint.resolutionEvidencePath != null &&
                      complaint.resolutionEvidencePath!.trim().isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.sm),
                    FutureBuilder<String?>(
                      future: _resolutionPhotoUrlFuture,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState == ConnectionState.waiting) {
                          return Container(
                            height: 140,
                            color: AppColors.surfaceVariant,
                            child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                          );
                        }
                        if (snapshot.hasData && snapshot.data != null) {
                          return ClipRRect(
                            borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                            child: Image.network(
                              snapshot.data!,
                              height: 180,
                              width: double.infinity,
                              fit: BoxFit.cover,
                            ),
                          );
                        }
                        return const SizedBox.shrink();
                      },
                    ),
                  ],
                ],
              ),
            ),
          ],

          // 3b. Citizen Confirmation Stage (Architecture Final Step: Track / Confirm)
          if (complaint != null && complaint.status == ComplaintStatus.resolved) ...[
            const SizedBox(height: AppSpacing.lg),
            const Text(
              'Confirm Resolution',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            CivicCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'The municipal field team has marked this issue as Resolved. Please confirm whether the issue is fixed.',
                    style: TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.4),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TextField(
                    controller: _confirmFeedbackController,
                    maxLines: 2,
                    decoration: InputDecoration(
                      hintText: 'Optional feedback (e.g., Fixed cleanly, thank you!)',
                      filled: true,
                      fillColor: AppColors.surfaceVariant,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.all(12),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      Expanded(
                        child: CivicButton(
                          label: _isConfirming ? 'Saving...' : 'Confirm Fixed',
                          onPressed: _isConfirming
                              ? null
                              : () => _handleCitizenConfirmation(complaint, confirmed: true),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: CivicButton(
                          label: 'Reopen Issue',
                          variant: CivicButtonVariant.outline,
                          onPressed: _isConfirming
                              ? null
                              : () => _handleCitizenConfirmation(complaint, confirmed: false),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ] else if (complaint != null &&
              (complaint.citizenConfirmed || complaint.status == ComplaintStatus.closed)) ...[
            const SizedBox(height: AppSpacing.lg),
            CivicCard(
              child: Row(
                children: [
                  const Icon(Icons.verified_rounded, color: AppColors.success, size: 22),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Resolution Confirmed by Citizen',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.success,
                          ),
                        ),
                        if (complaint.citizenFeedback != null &&
                            complaint.citizenFeedback!.trim().isNotEmpty)
                          Text(
                            '"${complaint.citizenFeedback!.trim()}"',
                            style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: AppSpacing.lg),

          // 4. Chronological Status History & Real Timeline
          const Text(
            'Status History & Timeline',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          CivicCard(
            child: _buildChronologicalTimeline(complaint),
          ),
        ],
      ),
    );
  }

  Widget _buildChronologicalTimeline(Complaint? complaint) {
    if (complaint == null) {
      return const Padding(
        padding: EdgeInsets.all(AppSpacing.md),
        child: Text(
          'No timeline data available.',
          style: TextStyle(fontSize: 13, color: AppColors.textMuted),
        ),
      );
    }

    final history = complaint.statusHistory;

    // Case 1: Status history exists with recorded chronological events
    if (history.isNotEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: List.generate(history.length, (index) {
          final event = history[index];
          final isLast = index == history.length - 1;

          return _buildTimelineEventRow(
            status: event.status,
            dateText: event.timestamp != null ? _formatDate(event.timestamp!) : 'Timestamp pending',
            note: event.note ?? 'Status changed to ${event.status.label}',
            isLast: isLast,
            isCurrent: isLast,
          );
        }),
      );
    }

    // Case 2: Status history not yet recorded (backward-compatible legacy records)
    // Strictly avoid inferring unrecorded intermediate stages!
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildTimelineEventRow(
          status: ComplaintStatus.submitted,
          dateText: complaint.createdAt != null
              ? _formatDate(complaint.createdAt!)
              : 'Initial submission',
          note: 'Grievance submitted by citizen and recorded in Firestore',
          isLast: complaint.status == ComplaintStatus.submitted,
          isCurrent: complaint.status == ComplaintStatus.submitted,
        ),
        if (complaint.status != ComplaintStatus.submitted) ...[
          _buildTimelineEventRow(
            status: complaint.status,
            dateText: complaint.updatedAt != null
                ? _formatDate(complaint.updatedAt!)
                : 'Current status',
            note: complaint.authorityNotes ?? 'Status updated to ${complaint.status.label}',
            isLast: true,
            isCurrent: true,
          ),
        ] else ...[
          const SizedBox(height: AppSpacing.xs),
          Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
            ),
            child: const Row(
              children: [
                Icon(Icons.info_outline_rounded, size: 16, color: AppColors.textMuted),
                SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    'Awaiting municipal review. Subsequent inspection and repair milestones will appear as updates occur.',
                    style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildTimelineEventRow({
    required ComplaintStatus status,
    required String dateText,
    required String note,
    required bool isLast,
    required bool isCurrent,
  }) {
    final bool isCompletedCheck = !isCurrent ||
        status == ComplaintStatus.resolved ||
        status == ComplaintStatus.closed;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isCompletedCheck ? AppColors.primaryLight : Colors.white,
                border: Border.all(
                  color: isCompletedCheck ? AppColors.primaryLight : AppColors.primary,
                  width: 2.5,
                ),
              ),
              child: isCompletedCheck
                  ? const Icon(Icons.check_rounded, size: 15, color: Colors.white)
                  : Center(
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
            ),
            if (!isLast)
              Container(
                width: 2.5,
                height: 48,
                color: AppColors.primaryLight.withValues(alpha: 0.45),
              ),
          ],
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  status.label,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: isCurrent && !isCompletedCheck
                        ? AppColors.primaryDark
                        : AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  dateText,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textMuted,
                  ),
                ),
                if (note.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    note,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                      height: 1.3,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAccessDeniedScreen() {
    return Scaffold(
      appBar: AppBar(title: const Text('Access Restricted')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: AppColors.errorContainer,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                ),
                child: const Icon(Icons.shield_outlined, size: 36, color: AppColors.error),
              ),
              const SizedBox(height: AppSpacing.md),
              const Text(
                'Access Denied',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              const Text(
                'You do not have permission to inspect this complaint record. Only the citizen who submitted this grievance can track its live progress.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: AppColors.textSecondary, height: 1.4),
              ),
              const SizedBox(height: AppSpacing.xl),
              CivicButton(
                label: 'Back to My Reports',
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNotFoundScreen() {
    return Scaffold(
      appBar: AppBar(title: const Text('Complaint Details')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                ),
                child: const Icon(Icons.search_off_rounded, size: 36, color: AppColors.textMuted),
              ),
              const SizedBox(height: AppSpacing.md),
              const Text(
                'Complaint Not Found',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              const Text(
                'The requested complaint identifier does not exist in Cloud Firestore.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
              const SizedBox(height: AppSpacing.xl),
              CivicButton(
                label: 'Back to My Reports',
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _getStatusBgColor(ComplaintStatus status) {
    switch (status) {
      case ComplaintStatus.resolved:
        return AppColors.successContainer;
      case ComplaintStatus.inProgress:
        return AppColors.accentContainer;
      case ComplaintStatus.underReview:
        return AppColors.warningContainer;
      case ComplaintStatus.assigned:
        return AppColors.surfaceVariant;
      case ComplaintStatus.rejected:
        return AppColors.errorContainer;
      case ComplaintStatus.closed:
        return AppColors.surfaceVariant;
      case ComplaintStatus.submitted:
        return AppColors.primaryContainer;
    }
  }

  Color _getStatusTextColor(ComplaintStatus status) {
    switch (status) {
      case ComplaintStatus.resolved:
        return AppColors.success;
      case ComplaintStatus.inProgress:
        return AppColors.accentDark;
      case ComplaintStatus.underReview:
        return AppColors.warning;
      case ComplaintStatus.assigned:
        return AppColors.primary;
      case ComplaintStatus.rejected:
        return AppColors.error;
      case ComplaintStatus.closed:
        return AppColors.textMuted;
      case ComplaintStatus.submitted:
        return AppColors.primary;
    }
  }

  String _formatDate(DateTime dt) {
    final months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    final minute = dt.minute.toString().padLeft(2, '0');
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}, $hour:$minute $period';
  }
}
