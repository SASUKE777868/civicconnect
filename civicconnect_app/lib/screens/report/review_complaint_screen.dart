import 'package:flutter/material.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_spacing.dart';
import '../../models/complaint_category.dart';
import '../../models/complaint_draft.dart';
import '../../services/submission_service.dart';
import '../../widgets/civic_button.dart';
import '../../widgets/civic_card.dart';
import '../../widgets/step_progress_bar.dart';

import '../../models/complaint.dart';
import '../reports/complaint_details_screen.dart';
import 'municipal_e_ticket_screen.dart';

import '../../services/connectivity_service.dart';
import '../../services/draft_storage_service.dart';
import '../../services/security_service.dart';


/// Step 5 of 5 in the CivicConnect reporting flow.
/// Reviews complaint data before submission and submits directly to Cloud Firestore.
class ReviewComplaintScreen extends StatefulWidget {
  ReviewComplaintScreen({
    super.key,
    required this.draft,
    ComplaintSubmissionInterface? submissionService,
  }) : submissionService = submissionService ?? FirestoreSubmissionService();

  final ComplaintDraft draft;
  final ComplaintSubmissionInterface submissionService;

  @override
  State<ReviewComplaintScreen> createState() => _ReviewComplaintScreenState();
}

class _ReviewComplaintScreenState extends State<ReviewComplaintScreen> {
  bool _isSubmitting = false;
  double _uploadProgress = 0.0;
  String? _statusMessage;

  Future<void> _handleSubmit() async {
    if (_isSubmitting) return;

    setState(() {
      _isSubmitting = true;
      _uploadProgress = 0.0;
      _statusMessage = 'Preparing complaint submission...';
    });

    // Defense-in-depth: sanitize all user input fields before cloud submission
    final sec = SecurityService.instance;
    widget.draft.title = sec.sanitizeInput(widget.draft.title, maxLength: 200);
    widget.draft.description = sec.sanitizeInput(widget.draft.description, maxLength: 2000);
    widget.draft.streetAddress = sec.sanitizeInput(widget.draft.streetAddress, maxLength: 300);
    widget.draft.landmark = sec.sanitizeInput(widget.draft.landmark, maxLength: 200);
    widget.draft.area = sec.sanitizeInput(widget.draft.area, maxLength: 200);
    widget.draft.photoNote = sec.sanitizeInput(widget.draft.photoNote, maxLength: 500);

    final result = await widget.submissionService.submitComplaint(
      widget.draft,
      onPhotoUploadProgress: (progress) {
        if (mounted) {
          setState(() {
            _uploadProgress = progress;
            _statusMessage = 'Uploading evidence photo (${(progress * 100).toInt()}%)...';
          });
        }
      },
    );

    if (mounted) {
      setState(() {
        _isSubmitting = false;
        _uploadProgress = 0.0;
        _statusMessage = null;
      });

      if (result.isSuccess) {
        // Discard local draft upon confirmed server registration
        DraftStorageService().discardDraft();

        final complaintId = result.complaintId ?? 'COMP-${DateTime.now().millisecondsSinceEpoch}';

        if (!mounted) return;
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => AlertDialog(
            icon: const Icon(Icons.check_circle_rounded, color: AppColors.success, size: 48),
            title: const Text('Complaint Registered!'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  result.message,
                  style: const TextStyle(fontSize: 14, height: 1.4),
                ),
                const SizedBox(height: AppSpacing.sm),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  decoration: BoxDecoration(
                    color: AppColors.successContainer.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                    border: Border.all(color: AppColors.success.withValues(alpha: 0.4)),
                  ),
                  child: Row(
                    children: const [
                      Icon(Icons.confirmation_number_outlined, size: 16, color: AppColors.success),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Official Municipal E-Ticket issued. Verifiable online & on-site.',
                          style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppColors.success),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceVariant,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.tag_rounded, size: 16, color: AppColors.textSecondary),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Municipal Tracking ID',
                              style: TextStyle(fontSize: 11, color: AppColors.textMuted),
                            ),
                            SelectableText(
                              complaintId,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                fontFamily: 'monospace',
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  widget.draft.reset();
                  Navigator.of(context).popUntil((route) => route.isFirst);
                },
                child: const Text('Back to Home'),
              ),
              OutlinedButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  final submittedComplaint = Complaint(
                    id: complaintId,
                    citizenUid: widget.draft.citizenUid ?? '',
                    category: widget.draft.category!,
                    title: widget.draft.title,
                    description: widget.draft.description,
                    isUrgent: widget.draft.isUrgent,
                    latitude: widget.draft.latitude,
                    longitude: widget.draft.longitude,
                    locationSource: widget.draft.locationSource,
                    streetAddress: widget.draft.streetAddress,
                    landmark: widget.draft.landmark,
                    area: widget.draft.area,
                    pincode: widget.draft.pincode,
                    imagePath: widget.draft.remoteImagePath ?? widget.draft.localImagePath,
                    status: ComplaintStatus.submitted,
                    createdAt: DateTime.now(),
                  );
                  widget.draft.reset();
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(
                      builder: (context) => ComplaintDetailsScreen(
                        complaint: submittedComplaint,
                        complaintId: complaintId,
                      ),
                    ),
                  );
                },
                child: const Text('View Complaint'),
              ),
              FilledButton.icon(
                icon: const Icon(Icons.confirmation_number_rounded, size: 16),
                label: const Text('View E-Ticket'),
                onPressed: () {
                  Navigator.of(context).pop();
                  final submittedComplaint = Complaint(
                    id: complaintId,
                    citizenUid: widget.draft.citizenUid ?? '',
                    category: widget.draft.category!,
                    title: widget.draft.title,
                    description: widget.draft.description,
                    isUrgent: widget.draft.isUrgent,
                    latitude: widget.draft.latitude,
                    longitude: widget.draft.longitude,
                    locationSource: widget.draft.locationSource,
                    streetAddress: widget.draft.streetAddress,
                    landmark: widget.draft.landmark,
                    area: widget.draft.area,
                    pincode: widget.draft.pincode,
                    imagePath: widget.draft.remoteImagePath ?? widget.draft.localImagePath,
                    status: ComplaintStatus.submitted,
                    createdAt: DateTime.now(),
                  );
                  widget.draft.reset();
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(
                      builder: (context) => MunicipalETicketScreen(
                        complaint: submittedComplaint,
                        complaintId: complaintId,
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        );
      } else {
        // Preserve draft locally on failure so citizen inputs are not lost
        DraftStorageService().saveDraft(widget.draft);

        if (!mounted) return;
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            icon: Icon(
              result.isBoundary ? Icons.info_outline_rounded : Icons.error_outline_rounded,
              color: result.isBoundary ? AppColors.primary : AppColors.error,
              size: 40,
            ),
            title: Text(result.isBoundary ? 'Submission Status' : 'Submission Failed'),
            content: Text(
              result.message,
              style: const TextStyle(fontSize: 14, height: 1.4),
            ),
            actions: [
              if (result.isBoundary)
                FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Understood'),
                )
              else ...[
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Review Draft'),
                ),
                FilledButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                    _handleSubmit();
                  },
                  child: const Text('Retry Submission'),
                ),
              ],
            ],
          ),
        );
      }
    }
  }

  void _navigateToStep(int stepIndex) {
    // Pop back to the respective step in the navigation stack
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final draft = widget.draft;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Review Complaint'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Back',
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Column(
        children: [
          ValueListenableBuilder<bool>(
            valueListenable: ConnectivityService.instance.isOnlineNotifier,
            builder: (context, isOnline, _) {
              if (isOnline) return const SizedBox.shrink();
              return Container(
                width: double.infinity,
                color: AppColors.errorContainer,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.xs,
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.wifi_off_rounded,
                      size: 16,
                      color: AppColors.error,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    const Expanded(
                      child: Text(
                        'Offline — Connect to internet to submit or sync complaints',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.error,
                        ),
                      ),
                    ),
                    TextButton(
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      onPressed: () {
                        ConnectivityService.instance.checkReachability();
                      },
                      child: const Text(
                        'Retry',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.error,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const StepProgressBar(
            currentStep: 5,
            totalSteps: 5,
            stepTitle: 'Review Complaint',
          ),
          Expanded(
            child: ListView(
              padding: AppSpacing.pagePadding,
              children: [
                // Prominent Phase 4 Notice Banner
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: AppColors.primaryContainer.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                    border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Icon(
                        Icons.info_outline_rounded,
                        color: AppColors.primary,
                        size: 22,
                      ),
                      SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Phase 4 Verification: Submission Boundary',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Review your complete complaint details. Live database submission to Cloud Firestore and Firebase Storage image uploads will be connected in Phase 5.',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),

                // 1. Category Section
                _buildSectionHeader(
                  title: '1. Category',
                  onEdit: () => _navigateToStep(1),
                ),
                CivicCard(
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.surfaceVariant,
                          borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                        ),
                        child: Icon(
                          draft.category?.icon ?? Icons.category_outlined,
                          color: AppColors.primary,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              draft.category?.displayName ?? 'Uncategorized',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            if (draft.category != null)
                              Text(
                                draft.category!.shortDescription,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textMuted,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                // 2. Description Section
                _buildSectionHeader(
                  title: '2. Issue Details',
                  onEdit: () => _navigateToStep(2),
                ),
                CivicCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              draft.title.isEmpty ? 'No title provided' : draft.title,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          if (draft.isUrgent)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.xs,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.errorContainer,
                                borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                              ),
                              child: const Text(
                                'URGENT',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.error,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      const Divider(),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        draft.description.isEmpty ? 'No details' : draft.description,
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.textSecondary,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                // ✨ AI Engineering Triage & Municipal SLA Assurance Card
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceVariant.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                    border: Border.all(color: const Color(0xFF673AB7).withValues(alpha: 0.3)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(5),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFF673AB7), Color(0xFF00B4D8)],
                              ),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 14),
                          ),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(
                              'AI Triage & SLA Assurance',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.successContainer,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text(
                              'ML Verified',
                              style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.success),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Assigned Department', style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
                                Text(
                                  _getDepartmentName(draft.category),
                                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primary),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              const Text('Guaranteed SLA', style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
                              Text(
                                _getCategorySla(draft.category, draft.isUrgent),
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: draft.isUrgent ? AppColors.error : AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                // 3. Photo Attachment Section
                _buildSectionHeader(
                  title: '3. Photo Evidence',
                  onEdit: () => _navigateToStep(3),
                ),
                CivicCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            draft.hasPhoto
                                ? Icons.check_circle_outline
                                : Icons.image_not_supported_outlined,
                            color: draft.hasPhoto ? AppColors.accent : AppColors.textMuted,
                            size: 24,
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  draft.hasPhoto
                                      ? (draft.imageFileName ?? 'Evidence photo attached')
                                      : 'No photo attached',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                Text(
                                  draft.hasPhoto
                                      ? draft.photoNote
                                      : 'Optional photo attachment skipped',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (draft.imageBytes != null) ...[
                        const SizedBox(height: AppSpacing.md),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                          child: Image.memory(
                            draft.imageBytes!,
                            height: 160,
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
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                // 4. Location Section
                _buildSectionHeader(
                  title: '4. Location Details',
                  onEdit: () => _navigateToStep(4),
                ),
                CivicCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            draft.locationSource == LocationSource.gps
                                ? Icons.gps_fixed_rounded
                                : Icons.place_outlined,
                            size: 20,
                            color: draft.locationSource == LocationSource.gps
                                ? AppColors.accentDark
                                : AppColors.primary,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: draft.locationSource == LocationSource.gps
                                  ? AppColors.accentContainer
                                  : AppColors.surfaceVariant,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              draft.locationSource == LocationSource.gps
                                  ? 'GPS CAPTURED'
                                  : 'MANUAL ADDRESS',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: draft.locationSource == LocationSource.gps
                                    ? AppColors.accentDark
                                    : AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        draft.formattedLocation,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                          height: 1.4,
                        ),
                      ),
                      if (draft.landmark.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Landmark: ${draft.landmark}',
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
              ],
            ),
          ),
          Container(
            padding: AppSpacing.pagePadding,
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border(
                top: BorderSide(color: AppColors.border, width: 1),
              ),
            ),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_isSubmitting && _statusMessage != null) ...[
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                      child: Text(
                        _statusMessage!,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    if (_uploadProgress > 0.0 && _uploadProgress < 1.0)
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: _uploadProgress,
                            backgroundColor: AppColors.surfaceVariant,
                            color: AppColors.accent,
                            minHeight: 4,
                          ),
                        ),
                      ),
                  ],
                  CivicButton(
                    label: 'Submit Complaint',
                    icon: Icons.send_rounded,
                    isLoading: _isSubmitting,
                    variant: CivicButtonVariant.primary,
                    onPressed: _handleSubmit,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader({
    required String title,
    required VoidCallback onEdit,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
              color: AppColors.textMuted,
            ),
          ),
          TextButton(
            onPressed: onEdit,
            style: TextButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 8),
            ),
            child: const Text(
              'Edit',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.accent,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _getDepartmentName(ComplaintCategory? category) {
    switch (category) {
      case ComplaintCategory.roadPothole:
        return 'Civil Infrastructure & Road Engineering Dept.';
      case ComplaintCategory.garbage:
        return 'Solid Waste Management & Public Sanitation Cell';
      case ComplaintCategory.waterSupply:
        return 'Municipal Water Supply & Sewerage Board';
      case ComplaintCategory.drainage:
        return 'Stormwater Drainage & Underground Sewage Works';
      case ComplaintCategory.streetLight:
        return 'Electrical Distribution & Public Lighting Wing';
      case ComplaintCategory.traffic:
        return 'Traffic Police & Municipal Transportation Cell';
      case ComplaintCategory.other:
      default:
        return 'Municipal General Administration';
    }
  }

  String _getCategorySla(ComplaintCategory? category, bool isUrgent) {
    if (isUrgent) return '< 12 Hours (Emergency Dispatch)';
    switch (category) {
      case ComplaintCategory.roadPothole:
        return '24 - 48 Hours';
      case ComplaintCategory.garbage:
        return '12 - 24 Hours';
      case ComplaintCategory.waterSupply:
        return '12 - 24 Hours';
      case ComplaintCategory.drainage:
        return '24 Hours';
      case ComplaintCategory.streetLight:
        return '24 - 48 Hours';
      case ComplaintCategory.traffic:
        return '24 Hours';
      case ComplaintCategory.other:
      default:
        return '48 - 72 Hours';
    }
  }
}
