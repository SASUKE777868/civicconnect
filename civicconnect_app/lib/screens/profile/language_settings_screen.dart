import 'package:flutter/material.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_spacing.dart';
import '../../services/app_translations.dart';
import '../../services/language_service.dart';
import '../../widgets/civic_button.dart';
import '../../widgets/civic_card.dart';

/// Language Settings screen with active language selection and real-time translation switching.
class LanguageSettingsScreen extends StatefulWidget {
  const LanguageSettingsScreen({super.key});

  @override
  State<LanguageSettingsScreen> createState() => _LanguageSettingsScreenState();
}

class _LanguageSettingsScreenState extends State<LanguageSettingsScreen> {
  late String _selectedCode;
  final List<LanguageOption> _languages = LanguageService.instance.supportedLanguages;

  @override
  void initState() {
    super.initState();
    _selectedCode = LanguageService.instance.currentLanguageCode;
  }

  Future<void> _onSave() async {
    final selectedLang = _languages.firstWhere(
      (l) => l.code == _selectedCode,
      orElse: () => _languages.first,
    );

    await LanguageService.instance.setLanguage(_selectedCode);

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${AppTranslations.tr('language_updated_to', languageCode: _selectedCode)} ${selectedLang.nativeName} (${selectedLang.englishName})',
        ),
        backgroundColor: AppColors.success,
        duration: const Duration(seconds: 3),
      ),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: LanguageService.instance,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(
            title: Text('language_settings'.tr),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              tooltip: 'Back',
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
          body: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: AppSpacing.pagePadding,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: AppColors.infoContainer.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                        border: Border.all(color: AppColors.info.withValues(alpha: 0.3)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.translate_rounded, size: 22, color: AppColors.info),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Text(
                              'choose_language'.tr,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    CivicCard(
                      padding: EdgeInsets.zero,
                      child: RadioGroup<String>(
                        groupValue: _selectedCode,
                        onChanged: (val) {
                          if (val != null) {
                            setState(() {
                              _selectedCode = val;
                            });
                          }
                        },
                        child: Column(
                          children: _languages.asMap().entries.map((entry) {
                            final index = entry.key;
                            final lang = entry.value;
                            final isSelected = _selectedCode == lang.code;

                            return Column(
                              children: [
                                RadioListTile<String>(
                                  value: lang.code,
                                  activeColor: AppColors.accent,
                                  title: Text(
                                    lang.nativeName,
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                                      color: isSelected ? AppColors.primary : AppColors.textPrimary,
                                    ),
                                  ),
                                  subtitle: Text(
                                    lang.englishName,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                ),
                                if (index < _languages.length - 1)
                                  const Divider(height: 1),
                              ],
                            );
                          }).toList(),
                        ),
                      ),
                    ),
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
                  child: CivicButton(
                    label: 'save_language_btn'.tr,
                    onPressed: _onSave,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
