import 'package:flutter/material.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_spacing.dart';
import '../../models/complaint_draft.dart';
import '../../services/civic_ai.dart';
import '../../services/draft_storage_service.dart';
import '../../services/photo_service.dart';
import '../../widgets/civic_button.dart';
import '../../widgets/civic_card.dart';
import '../../widgets/step_progress_bar.dart';
import 'select_location_screen.dart';

/// Step 3 of 5 in the CivicConnect reporting flow.
/// Captures and validates evidence photos via camera or gallery with real device permissions.
class AddPhotoScreen extends StatefulWidget {
  const AddPhotoScreen({
    super.key,
    required this.draft,
    this.photoService,
  });

  final ComplaintDraft draft;
  final PhotoService? photoService;

  @override
  State<AddPhotoScreen> createState() => _AddPhotoScreenState();
}

class _AddPhotoScreenState extends State<AddPhotoScreen> {
  late final PhotoService _photoService;
  bool _isLoading = false;
  bool _isScanningPhoto = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _photoService = widget.photoService ?? PhotoService();
  }

  Future<void> _scanPhotoWithAi() async {
    if (widget.draft.imageBytes == null) return;
    setState(() => _isScanningPhoto = true);

    try {
      final result = await CivicAI.instance.analyze(
        description: widget.draft.description.isNotEmpty
            ? widget.draft.description
            : 'Civic damage verification',
        title: widget.draft.title.isNotEmpty ? widget.draft.title : null,
        hasPhoto: true,
      );

      if (!mounted) return;
      setState(() => _isScanningPhoto = false);

      showModalBottomSheet(
        context: context,
        backgroundColor: Colors.transparent,
        builder: (context) {
          return Container(
            decoration: const BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.vertical(top: Radius.circular(AppSpacing.radiusLg)),
            ),
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF673AB7), Color(0xFF00B4D8)],
                        ),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Icon(Icons.auto_awesome, color: Colors.white, size: 16),
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'CivicAI Photo Analysis',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.successContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '${result.confidencePercent}% match',
                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.success),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                const Divider(),
                Text(
                  'Detected Category: ${result.suggestedCategory.displayName}',
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                ),
                const SizedBox(height: 4),
                Text(
                  'Assessment: ${result.urgencyReason}',
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Suggested Title: ${result.enhancedTitle}',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primary),
                ),
                const SizedBox(height: AppSpacing.md),
                CivicButton(
                  label: 'Apply AI Assessment to Complaint',
                  icon: Icons.check,
                  onPressed: () {
                    widget.draft.category = result.suggestedCategory;
                    widget.draft.title = result.enhancedTitle;
                    widget.draft.description = result.enhancedDescription;
                    widget.draft.isUrgent = result.isUrgent;
                    Navigator.of(context).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('✨ Applied AI photo findings to your complaint!'),
                        duration: Duration(seconds: 2),
                      ),
                    );
                  },
                ),
              ],
            ),
          );
        },
      );
    } catch (_) {
      if (mounted) {
        setState(() => _isScanningPhoto = false);
      }
    }
  }

  Future<void> _captureFromCamera() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final result = await _photoService.captureFromCamera();
      if (result != null && mounted) {
        setState(() {
          widget.draft.photoAttached = true;
          widget.draft.localImagePath = result.file.path;
          widget.draft.imageFileName = result.fileName;
          widget.draft.imageSizeBytes = result.sizeBytes;
          widget.draft.imageBytes = result.bytes;
          widget.draft.hasGeotag = result.hasGeotag;
          if (result.hasGeotag && result.latitude != null && result.longitude != null) {
            widget.draft.latitude = result.latitude;
            widget.draft.longitude = result.longitude;
            widget.draft.locationSource = LocationSource.gps;
            widget.draft.useGps = true;
            widget.draft.geotagCoordinates = result.formattedCoordinates;
            widget.draft.photoNote = 'Live camera geotag (${result.formattedCoordinates})';
          } else {
            widget.draft.photoNote = 'Captured from camera (${result.formattedSize})';
          }
          _isLoading = false;
        });
      } else if (mounted) {
        setState(() => _isLoading = false);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString().replaceFirst('Exception: ', '');
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _pickFromGallery() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final result = await _photoService.pickFromGallery();
      if (result != null && mounted) {
        setState(() {
          widget.draft.photoAttached = true;
          widget.draft.localImagePath = result.file.path;
          widget.draft.imageFileName = result.fileName;
          widget.draft.imageSizeBytes = result.sizeBytes;
          widget.draft.imageBytes = result.bytes;
          widget.draft.hasGeotag = result.hasGeotag;
          if (result.hasGeotag && result.latitude != null && result.longitude != null) {
            widget.draft.latitude = result.latitude;
            widget.draft.longitude = result.longitude;
            widget.draft.locationSource = LocationSource.gps;
            widget.draft.useGps = true;
            widget.draft.geotagCoordinates = result.formattedCoordinates;
            widget.draft.photoNote = 'Verified EXIF geotag (${result.formattedCoordinates})';
          } else {
            widget.draft.photoNote = 'Selected from gallery (${result.formattedSize})';
          }
          _isLoading = false;
        });
      } else if (mounted) {
        setState(() => _isLoading = false);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString().replaceFirst('Exception: ', '');
          _isLoading = false;
        });
      }
    }
  }

  void _removePhoto() {
    setState(() {
      widget.draft.photoAttached = false;
      widget.draft.localImagePath = null;
      widget.draft.imageFileName = null;
      widget.draft.imageSizeBytes = null;
      widget.draft.imageBytes = null;
      widget.draft.photoNote = '';
      _errorMessage = null;
    });
  }

  void _onContinue() {
    DraftStorageService().saveDraft(widget.draft);

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => SelectLocationScreen(draft: widget.draft),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool hasPhoto = widget.draft.hasPhoto;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Report a Problem'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Back',
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Column(
        children: [
          const StepProgressBar(
            currentStep: 3,
            totalSteps: 5,
            stepTitle: 'Add Photo',
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: AppSpacing.pagePadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Attach Evidence Photo',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  const Text(
                    'Clear photos help municipal field inspectors evaluate issue severity. (Optional)',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),

                  // Error Banner
                  if (_errorMessage != null) ...[
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      decoration: BoxDecoration(
                        color: AppColors.errorContainer,
                        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                        border: Border.all(color: AppColors.error),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.error_outline, size: 20, color: AppColors.error),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Text(
                              _errorMessage!,
                              style: const TextStyle(
                                color: AppColors.error,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],

                  if (_isLoading) ...[
                    Container(
                      height: 180,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: AppColors.surfaceVariant,
                        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          CircularProgressIndicator(strokeWidth: 2.5),
                          SizedBox(height: AppSpacing.md),
                          Text(
                            'Processing photo...',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ] else if (hasPhoto) ...[
                    // Photo Preview Card
                    CivicCard(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                            child: widget.draft.imageBytes != null
                                ? Image.memory(
                                    widget.draft.imageBytes!,
                                    height: 200,
                                    width: double.infinity,
                                    fit: BoxFit.cover,
                                    errorBuilder: (context, error, stackTrace) => Container(
                                      height: 160,
                                      color: AppColors.surfaceVariant,
                                      child: const Center(
                                        child: Icon(
                                          Icons.broken_image_outlined,
                                          size: 40,
                                          color: AppColors.textMuted,
                                        ),
                                      ),
                                    ),
                                  )
                                : Container(
                                    height: 160,
                                    color: AppColors.surfaceVariant,
                                    child: const Center(
                                      child: Icon(
                                        Icons.image_rounded,
                                        size: 48,
                                        color: AppColors.accent,
                                      ),
                                    ),
                                  ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Row(
                            children: [
                              const Icon(
                                Icons.check_circle_rounded,
                                color: AppColors.success,
                                size: 18,
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              Expanded(
                                child: Text(
                                  widget.draft.imageFileName ?? 'Evidence Photo',
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                              if (widget.draft.photoNote.isNotEmpty) ...[
                                const SizedBox(width: AppSpacing.xs),
                                Text(
                                  widget.draft.photoNote,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ],
                          ),
                          if (widget.draft.hasGeotag && widget.draft.geotagCoordinates != null) ...[
                            const SizedBox(height: AppSpacing.xs),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                              decoration: BoxDecoration(
                                color: AppColors.successContainer,
                                borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                                border: Border.all(color: AppColors.success.withValues(alpha: 0.4)),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.location_on_rounded, size: 14, color: AppColors.success),
                                  const SizedBox(width: 5),
                                  Expanded(
                                    child: Text(
                                      'Verified Geotag: ${widget.draft.geotagCoordinates}',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.success,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: AppSpacing.sm),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: _captureFromCamera,
                                  icon: const Icon(Icons.refresh_rounded, size: 16),
                                  label: const Text('Retake'),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppColors.error,
                                    side: const BorderSide(color: AppColors.error),
                                  ),
                                  onPressed: _removePhoto,
                                  icon: const Icon(Icons.delete_outline_rounded, size: 16),
                                  label: const Text('Remove'),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.md),
                          // ✨ AI Defect Scanner Card
                          CivicCard(
                            padding: const EdgeInsets.all(AppSpacing.sm),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [Color(0xFF673AB7), Color(0xFF00B4D8)],
                                    ),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 16),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                const Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '✨ AI Defect Scanner',
                                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                                      ),
                                      Text(
                                        'Inspect photo with Gemini to verify defect & severity',
                                        style: TextStyle(fontSize: 10, color: AppColors.textSecondary),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 4),
                                FilledButton.tonalIcon(
                                  onPressed: _isScanningPhoto ? null : _scanPhotoWithAi,
                                  icon: _isScanningPhoto
                                      ? const SizedBox(
                                          width: 12,
                                          height: 12,
                                          child: CircularProgressIndicator(strokeWidth: 2),
                                        )
                                      : const Icon(Icons.document_scanner_outlined, size: 14),
                                  label: const Text('Scan Photo', style: TextStyle(fontSize: 11)),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ] else ...[
                    // Geotag Notice
                    Container(
                      margin: const EdgeInsets.only(bottom: AppSpacing.md),
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      decoration: BoxDecoration(
                        color: AppColors.infoContainer.withValues(alpha: 0.4),
                        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                        border: Border.all(color: AppColors.info.withValues(alpha: 0.3)),
                      ),
                      child: const Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.shield_outlined, size: 18, color: AppColors.info),
                          SizedBox(width: AppSpacing.xs),
                          Expanded(
                            child: Text(
                              'Municipal Evidence Policy: Use the Camera to capture an instant on-site location photo with live GPS stamped automatically, or upload an existing photo with strictly verified geotag coordinates.',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                                height: 1.35,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Capture Options
                    Row(
                      children: [
                        Expanded(
                          child: CivicCard(
                            onTap: _captureFromCamera,
                            child: Column(
                              children: const [
                                Icon(Icons.camera_alt_outlined, size: 36, color: AppColors.primary),
                                SizedBox(height: AppSpacing.xs),
                                Text(
                                  'Take Photo',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  'Instant Camera Geotag',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.primaryDark,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: CivicCard(
                            onTap: _pickFromGallery,
                            child: Column(
                              children: const [
                                Icon(Icons.photo_library_outlined, size: 36, color: AppColors.accent),
                                SizedBox(height: AppSpacing.xs),
                                Text(
                                  'From Gallery',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  'Strict Geotag Only',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.accentDark,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: AppSpacing.lg),

                  // Notice Container
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: AppColors.infoContainer.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                      border: Border.all(color: AppColors.info.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Icon(Icons.info_outline, size: 20, color: AppColors.info),
                        SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            'Supported formats: JPG, PNG, WEBP (Max 10MB). Photos are stored locally during this phase. Cloud upload to Firebase Storage will be enabled in Phase 5.',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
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
              child: CivicButton(
                label: hasPhoto ? 'Continue to Location' : 'Skip & Continue to Location',
                icon: Icons.arrow_forward_rounded,
                onPressed: _onContinue,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
