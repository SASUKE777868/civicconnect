import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LanguageOption {
  const LanguageOption({
    required this.code,
    required this.englishName,
    required this.nativeName,
  });

  final String code;
  final String englishName;
  final String nativeName;

  /// Full combined label (e.g. "தமிழ் (Tamil)" or "English")
  String get combinedLabel =>
      code == 'en' ? 'English' : '$nativeName ($englishName)';
}

/// Reactive service managing active locale/language preference across CivicConnect.
/// Notifies listeners immediately upon language change and persists choice locally.
class LanguageService extends ChangeNotifier {
  LanguageService._();
  static final LanguageService instance = LanguageService._();

  static const String _kLanguagePrefKey = 'app_language_code';

  final List<LanguageOption> supportedLanguages = const [
    LanguageOption(code: 'en', englishName: 'English', nativeName: 'English'),
    LanguageOption(code: 'ta', englishName: 'Tamil', nativeName: 'தமிழ்'),
    LanguageOption(code: 'te', englishName: 'Telugu', nativeName: 'తెలుగు'),
    LanguageOption(code: 'hi', englishName: 'Hindi', nativeName: 'हिन्दी'),
    LanguageOption(code: 'kn', englishName: 'Kannada', nativeName: 'ಕನ್ನಡ'),
    LanguageOption(code: 'ml', englishName: 'Malayalam', nativeName: 'മലയാളം'),
    LanguageOption(code: 'mr', englishName: 'Marathi', nativeName: 'मराठी'),
    LanguageOption(code: 'bn', englishName: 'Bengali', nativeName: 'বাংলা'),
    LanguageOption(code: 'gu', englishName: 'Gujarati', nativeName: 'ગુજરાતી'),
    LanguageOption(code: 'pa', englishName: 'Punjabi', nativeName: 'ਪੰਜਾਬੀ'),
    LanguageOption(code: 'or', englishName: 'Odia', nativeName: 'ଓଡ଼ିଆ'),
  ];

  String _currentLanguageCode = 'en';

  String get currentLanguageCode => _currentLanguageCode;

  LanguageOption get currentLanguage => supportedLanguages.firstWhere(
        (l) => l.code == _currentLanguageCode,
        orElse: () => supportedLanguages.first,
      );

  /// Load persisted language code from SharedPreferences.
  Future<void> initialize() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedCode = prefs.getString(_kLanguagePrefKey);
      if (savedCode != null && supportedLanguages.any((l) => l.code == savedCode)) {
        _currentLanguageCode = savedCode;
        notifyListeners();
      }
    } catch (e) {
      debugPrint('LanguageService.initialize fallback: $e');
    }
  }

  /// Change active language, persist to disk, and trigger app-wide reactive rebuild.
  Future<void> setLanguage(String code) async {
    if (!supportedLanguages.any((l) => l.code == code)) {
      return;
    }
    if (_currentLanguageCode == code) {
      return;
    }

    _currentLanguageCode = code;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kLanguagePrefKey, code);
    } catch (e) {
      debugPrint('LanguageService.setLanguage save note: $e');
    }
  }
}
