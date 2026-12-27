import 'package:flutter/material.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_spacing.dart';
import '../../models/complaint_category.dart';
import '../../models/complaint_draft.dart';
import '../../services/civic_ai.dart';
import '../../services/civic_ml_engine.dart';
import '../../services/draft_storage_service.dart';
import '../../widgets/civic_button.dart';
import '../../widgets/civic_card.dart';
import '../../widgets/civic_text_field.dart';
import '../../widgets/step_progress_bar.dart';
import 'add_photo_screen.dart';

/// Step 2 of 5 in the CivicConnect reporting flow.
class AddDescriptionScreen extends StatefulWidget {
  const AddDescriptionScreen({
    super.key,
    required this.draft,
  });

  final ComplaintDraft draft;

  @override
  State<AddDescriptionScreen> createState() => _AddDescriptionScreenState();
}

class _AddDescriptionScreenState extends State<AddDescriptionScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late bool _isUrgent;
  bool _isAiEnhancing = false;
  String? _detectedHazardReason;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.draft.title);
    _descriptionController = TextEditingController(text: widget.draft.description);
    _isUrgent = widget.draft.isUrgent;

    _titleController.addListener(_checkSafetyHazards);
    _descriptionController.addListener(_checkSafetyHazards);
  }

  @override
  void dispose() {
    _titleController.removeListener(_checkSafetyHazards);
    _descriptionController.removeListener(_checkSafetyHazards);
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _checkSafetyHazards() {
    final combined = '${_titleController.text} ${_descriptionController.text}'.trim();
    if (combined.length < 5) {
      if (_detectedHazardReason != null) {
        setState(() => _detectedHazardReason = null);
      }
      return;
    }
    final pred = CivicMlEngine.instance.predict(combined);
    if (pred.isUrgent) {
      if (_detectedHazardReason != pred.urgencyReason || !_isUrgent) {
        setState(() {
          _detectedHazardReason = pred.urgencyReason;
          _isUrgent = true;
        });
      }
    } else if (_detectedHazardReason != null) {
      setState(() => _detectedHazardReason = null);
    }
  }

  List<String> _getCategorySuggestionChips() {
    switch (widget.draft.category) {
      case ComplaintCategory.roadPothole:
        return const ['Near school junction', 'Causing vehicle damage', 'Deep asphalt crater'];
      case ComplaintCategory.garbage:
        return const ['Foul odor spreading', 'Blocking pedestrian sidewalk', 'Uncollected for 3 days'];
      case ComplaintCategory.waterSupply:
        return const ['Drinking water pipeline loss', 'High water pressure', 'Flooding into road'];
      case ComplaintCategory.drainage:
        return const ['Open manhole chamber', 'Sewage overflow', 'Clogged stormwater gutter'];
      case ComplaintCategory.streetLight:
        return const ['Complete dark spot at night', 'Bulb flickering', 'Sparking electrical wire'];
      case ComplaintCategory.traffic:
        return const ['Signal non-functional', 'Severe junction gridlock', 'Unauthorized road obstruction'];
      case ComplaintCategory.other:
      default:
        return const ['Impacting local residents', 'Requires municipal inspection'];
    }
  }

  Future<void> _openAiEnhancer() async {
    final currentText = '${_titleController.text} ${_descriptionController.text}'.trim();
    final inputPrompt = currentText.isNotEmpty
        ? currentText
        : (widget.draft.category?.displayName ?? 'Road and sanitation issue');

    setState(() => _isAiEnhancing = true);

    try {
      final result = await CivicAI.instance.analyze(
        description: inputPrompt,
        title: _titleController.text.isNotEmpty ? _titleController.text : null,
        hasPhoto: widget.draft.imageBytes != null,
      );

      if (!mounted) return;
      setState(() => _isAiEnhancing = false);

      _showAiResultSheet(result);
    } catch (_) {
      if (mounted) {
        setState(() => _isAiEnhancing = false);
      }
    }
  }

  void _showAiResultSheet(CivicAiAnalysis result) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(AppSpacing.radiusLg)),
          ),
          padding: EdgeInsets.only(
            left: AppSpacing.md,
            right: AppSpacing.md,
            top: AppSpacing.md,
            bottom: MediaQuery.of(context).viewInsets.bottom + AppSpacing.md,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: AppSpacing.md),
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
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
                    child: const Icon(Icons.auto_awesome, color: Colors.white, size: 18),
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'CivicAI Smart Analysis',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.accentContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${result.confidencePercent}% confidence',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.accent,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              const Divider(),
              const SizedBox(height: AppSpacing.xs),

              // Title
              const Text(
                'Proposed Executive Title:',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 2),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                ),
                child: Text(
                  result.enhancedTitle,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),

              // Description
              const Text(
                'Formal Municipal Engineering Description:',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 2),
              Container(
                width: double.infinity,
                constraints: const BoxConstraints(maxHeight: 140),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                ),
                child: SingleChildScrollView(
                  child: Text(
                    result.enhancedDescription,
                    style: const TextStyle(fontSize: 12, color: AppColors.textPrimary, height: 1.4),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),

              // Department & SLA Row
              Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.primaryContainer.withValues(alpha: 0.4),
                        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Department Routing', style: TextStyle(fontSize: 10, color: AppColors.textMuted)),
                          Text(
                            result.assignedDepartment,
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.primary),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Target SLA', style: TextStyle(fontSize: 10, color: AppColors.textMuted)),
                        Text(
                          result.resolutionSla,
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),

              // Apply Button
              CivicButton(
                label: 'Apply AI Enhancement to Form',
                icon: Icons.check_circle_outline_rounded,
                onPressed: () {
                  setState(() {
                    _titleController.text = result.enhancedTitle;
                    _descriptionController.text = result.enhancedDescription;
                    _isUrgent = result.isUrgent;
                  });
                  Navigator.of(context).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('✨ Title and Description enhanced with AI!'),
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
  }

  void _onContinue() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    widget.draft.title = _titleController.text.trim();
    widget.draft.description = _descriptionController.text.trim();
    widget.draft.isUrgent = _isUrgent;

    DraftStorageService().saveDraft(widget.draft);

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => AddPhotoScreen(draft: widget.draft),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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
            currentStep: 2,
            totalSteps: 5,
            stepTitle: 'Add Description',
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: AppSpacing.pagePadding,
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (widget.draft.category != null) ...[
                      CivicCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.sm,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              widget.draft.category!.icon,
                              size: 20,
                              color: AppColors.accent,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Text(
                              'Category: ${widget.draft.category!.displayName}',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    const Text(
                      'Describe the Issue',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    const Text(
                      'Please provide specific details so municipal engineers can inspect and schedule resolution.',
                      style: TextStyle(
                        fontSize: 14,
                        color: AppColors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // ✨ AI Assist Card
                    CivicCard(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFF673AB7), Color(0xFF00B4D8)],
                              ),
                              borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                            ),
                            child: const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 20),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: const [
                                Text(
                                  '✨ Enhance with Civic AI',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  'Auto-generate formal title, technical details & SLA',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          FilledButton.tonalIcon(
                            onPressed: _isAiEnhancing ? null : _openAiEnhancer,
                            icon: _isAiEnhancing
                                ? const SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  )
                                : const Icon(Icons.auto_fix_high_rounded, size: 16),
                            label: const Text('Enhance', style: TextStyle(fontSize: 12)),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // 🚨 Live AI Hazard Alert Banner
                    if (_detectedHazardReason != null) ...[
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.sm),
                        margin: const EdgeInsets.only(bottom: AppSpacing.md),
                        decoration: BoxDecoration(
                          color: AppColors.errorContainer,
                          borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                          border: Border.all(color: AppColors.error),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.emergency_rounded, color: AppColors.error, size: 20),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    '🚨 Safety Hazard Detected by AI',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.error,
                                    ),
                                  ),
                                  Text(
                                    _detectedHazardReason!,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    CivicTextField(
                      label: 'Complaint Summary / Title',
                      hint: 'e.g., Deep pothole near public school entrance',
                      controller: _titleController,
                      isRequired: true,
                      maxLength: 80,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please enter a summary title.';
                        }
                        if (value.trim().length < 5) {
                          return 'Summary must be at least 5 characters.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: AppSpacing.md),
                    CivicTextField(
                      label: 'Detailed Description',
                      hint: 'Describe the severity, duration, and safety risk to pedestrians or vehicles...',
                      controller: _descriptionController,
                      isRequired: true,
                      maxLines: 5,
                      minLines: 3,
                      maxLength: 500,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please provide a detailed description.';
                        }
                        if (value.trim().length < 15) {
                          return 'Description must be at least 15 characters.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: AppSpacing.xs),

                    // ✨ AI Quick-Fill Phrase Chips
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          const Text(
                            'AI suggestions: ',
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.textMuted),
                          ),
                          ..._getCategorySuggestionChips().map((chip) {
                            return Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: ActionChip(
                                label: Text('+ $chip', style: const TextStyle(fontSize: 10.5)),
                                padding: EdgeInsets.zero,
                                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                onPressed: () {
                                  final current = _descriptionController.text.trim();
                                  if (current.isEmpty) {
                                    _descriptionController.text = chip;
                                  } else {
                                    _descriptionController.text = '$current. $chip';
                                  }
                                },
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    CivicCard(
                      child: Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: _isUrgent
                                  ? AppColors.errorContainer
                                  : AppColors.surfaceVariant,
                              borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                            ),
                            child: Icon(
                              Icons.warning_amber_rounded,
                              size: 20,
                              color: _isUrgent ? AppColors.error : AppColors.textMuted,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: const [
                                Text(
                                  'Immediate Safety Hazard',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  'Check if this poses immediate risk to life or severe property damage.',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Switch(
                            value: _isUrgent,
                            activeThumbColor: AppColors.error,
                            onChanged: (val) {
                              setState(() {
                                _isUrgent = val;
                              });
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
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
                label: 'Continue to Photo',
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
