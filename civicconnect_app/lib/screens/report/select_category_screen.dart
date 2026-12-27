import 'package:flutter/material.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_spacing.dart';
import '../../models/complaint_category.dart';
import '../../models/complaint_draft.dart';
import '../../services/civic_ml_engine.dart';
import '../../services/draft_storage_service.dart';
import '../../widgets/civic_button.dart';
import '../../widgets/civic_card.dart';
import '../../widgets/step_progress_bar.dart';
import 'add_description_screen.dart';

/// Step 1 of 5 in the CivicConnect reporting flow.
/// Features interactive AI Smart Suggestion powered by trained Edge ML models
/// (XGBoost & Random Forest) alongside standard category cards.
class SelectCategoryScreen extends StatefulWidget {
  const SelectCategoryScreen({
    super.key,
    this.initialDraft,
  });

  final ComplaintDraft? initialDraft;

  @override
  State<SelectCategoryScreen> createState() => _SelectCategoryScreenState();
}

class _SelectCategoryScreenState extends State<SelectCategoryScreen> {
  late ComplaintDraft _draft;
  String? _errorMessage;
  ComplaintDraft? _discoveredSavedDraft;
  final _aiSearchController = TextEditingController();
  CivicMlPrediction? _aiPrediction;

  final List<String> _quickAiPrompts = const [
    'Deep road pothole',
    'Garbage accumulation',
    'Water pipe burst',
    'Drainage overflow',
    'Street light dark',
    'Traffic signal broken',
  ];

  @override
  void initState() {
    super.initState();
    _draft = widget.initialDraft ?? ComplaintDraft();
    if (widget.initialDraft == null) {
      _checkForSavedDraft();
    }
  }

  @override
  void dispose() {
    _aiSearchController.dispose();
    super.dispose();
  }

  Future<void> _checkForSavedDraft() async {
    final draft = await DraftStorageService().loadDraft();
    if (draft != null && mounted) {
      setState(() {
        _discoveredSavedDraft = draft;
      });
    }
  }

  void _onAiSearchChanged(String text) {
    final query = text.trim();
    if (query.length < 3) {
      setState(() => _aiPrediction = null);
      return;
    }

    final pred = CivicMlEngine.instance.predict(query);
    setState(() {
      _aiPrediction = pred;
      if (pred.category != ComplaintCategory.other && pred.confidencePercent >= 65) {
        _draft.category = pred.category;
        _errorMessage = null;
      }
    });
  }

  void _onCategorySelected(ComplaintCategory category) {
    setState(() {
      _draft.category = category;
      _errorMessage = null;
    });
  }

  void _onContinue() {
    if (_draft.category == null) {
      setState(() {
        _errorMessage = 'Please select a category to continue.';
      });
      return;
    }

    DraftStorageService().saveDraft(_draft);

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => AddDescriptionScreen(draft: _draft),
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
            currentStep: 1,
            totalSteps: 5,
            stepTitle: 'Select Category',
          ),
          Expanded(
            child: RadioGroup<ComplaintCategory>(
              groupValue: _draft.category,
              onChanged: (val) {
                if (val != null) _onCategorySelected(val);
              },
              child: ListView(
                padding: AppSpacing.pagePadding,
                children: [
                  const Text(
                    'What type of issue are you reporting?',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  const Text(
                    'Selecting the right category routes your complaint to the appropriate civic municipal department.',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),

                  // ✨ AI Smart Category Assistant Box
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          const Color(0xFF673AB7).withValues(alpha: 0.08),
                          AppColors.primary.withValues(alpha: 0.04),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                      border: Border.all(
                        color: _aiPrediction != null
                            ? const Color(0xFF673AB7).withValues(alpha: 0.6)
                            : AppColors.border,
                      ),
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
                              child: const Icon(
                                Icons.auto_awesome_rounded,
                                color: Colors.white,
                                size: 14,
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Text(
                              'AI Smart Predictor',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFF673AB7).withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Text(
                                'XGBoost ML',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF673AB7),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        TextField(
                          controller: _aiSearchController,
                          onChanged: _onAiSearchChanged,
                          decoration: InputDecoration(
                            hintText: 'Describe in 1 sentence or keywords...',
                            hintStyle: const TextStyle(fontSize: 13, color: AppColors.textMuted),
                            prefixIcon: const Icon(Icons.search_rounded, size: 20),
                            suffixIcon: _aiSearchController.text.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.close_rounded, size: 16),
                                    onPressed: () {
                                      _aiSearchController.clear();
                                      _onAiSearchChanged('');
                                    },
                                  )
                                : null,
                            filled: true,
                            fillColor: AppColors.surface,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                              borderSide: const BorderSide(color: AppColors.border),
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),

                        // Quick prompt suggestions
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: _quickAiPrompts.map((prompt) {
                              return Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: ActionChip(
                                  label: Text(prompt, style: const TextStyle(fontSize: 11)),
                                  padding: EdgeInsets.zero,
                                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                  onPressed: () {
                                    _aiSearchController.text = prompt;
                                    _onAiSearchChanged(prompt);
                                  },
                                ),
                              );
                            }).toList(),
                          ),
                        ),

                        // Active Prediction Card
                        if (_aiPrediction != null &&
                            _aiPrediction!.category != ComplaintCategory.other) ...[
                          const SizedBox(height: AppSpacing.sm),
                          Container(
                            padding: const EdgeInsets.all(AppSpacing.sm),
                            decoration: BoxDecoration(
                              color: AppColors.accentContainer.withValues(alpha: 0.6),
                              borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                              border: Border.all(color: AppColors.accent),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.check_circle_rounded, color: AppColors.accent, size: 18),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '✨ AI Auto-Selected: ${_aiPrediction!.category.displayName}',
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.accentDark,
                                        ),
                                      ),
                                      Text(
                                        'Confidence: ${_aiPrediction!.confidencePercent}% • Routed to ${_aiPrediction!.assignedDepartment}',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),

                  if (_discoveredSavedDraft != null) ...[
                    Container(
                      margin: const EdgeInsets.only(bottom: AppSpacing.md),
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: AppColors.accentLight.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                        border: Border.all(color: AppColors.accent, width: 1.2),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.edit_note_rounded, color: AppColors.accent, size: 20),
                              const SizedBox(width: AppSpacing.xs),
                              const Expanded(
                                child: Text(
                                  'Unfinished Draft Available',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceVariant,
                                  borderRadius: BorderRadius.circular(4),
                                  border: Border.all(color: AppColors.border),
                                ),
                                child: const Text(
                                  'Local Draft',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            _discoveredSavedDraft!.category != null
                                ? 'Category: ${_discoveredSavedDraft!.category!.displayName}${_discoveredSavedDraft!.title.isNotEmpty ? " • ${_discoveredSavedDraft!.title}" : ""}'
                                : 'Uncategorized saved complaint draft',
                            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              TextButton(
                                onPressed: () async {
                                  await DraftStorageService().discardDraft();
                                  if (mounted) {
                                    setState(() {
                                      _discoveredSavedDraft = null;
                                    });
                                  }
                                },
                                child: const Text('Discard Draft', style: TextStyle(color: AppColors.error)),
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              FilledButton.icon(
                                icon: const Icon(Icons.play_arrow_rounded, size: 16),
                                label: const Text('Resume Draft'),
                                style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
                                onPressed: () {
                                  setState(() {
                                    _draft = _discoveredSavedDraft!;
                                    _discoveredSavedDraft = null;
                                  });
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],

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
                          const SizedBox(width: AppSpacing.xs),
                          Expanded(
                            child: Text(
                              _errorMessage!,
                              style: const TextStyle(
                                color: AppColors.error,
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],

                  ...ComplaintCategory.values.map((category) {
                    final bool isSelected = _draft.category == category;
                    final bool isAiMatched = _aiPrediction?.category == category;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: CivicCard(
                        isSelected: isSelected,
                        onTap: () => _onCategorySelected(category),
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? AppColors.accentContainer
                                    : AppColors.surfaceVariant,
                                borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                              ),
                              child: Icon(
                                category.icon,
                                color: isSelected
                                    ? AppColors.accentDark
                                    : AppColors.primary,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        category.displayName,
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                                          color: isSelected ? AppColors.primary : AppColors.textPrimary,
                                        ),
                                      ),
                                      if (isAiMatched) ...[
                                        const SizedBox(width: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                                          decoration: BoxDecoration(
                                            color: AppColors.accentContainer,
                                            borderRadius: BorderRadius.circular(6),
                                          ),
                                          child: const Text(
                                            '✨ AI MATCH',
                                            style: TextStyle(
                                              fontSize: 9.5,
                                              fontWeight: FontWeight.w800,
                                              color: AppColors.accentDark,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    category.shortDescription,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: AppColors.textMuted,
                                      height: 1.3,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Radio<ComplaintCategory>(
                              value: category,
                              activeColor: AppColors.accent,
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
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
            child: CivicButton(
              label: 'Continue to Description',
              icon: Icons.arrow_forward,
              onPressed: _onContinue,
            ),
          ),
        ],
      ),
    );
  }
}
