import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:civicconnect_app/screens/main_scaffold.dart';
import 'package:civicconnect_app/screens/profile/language_settings_screen.dart';
import 'package:civicconnect_app/services/app_translations.dart';
import 'package:civicconnect_app/services/language_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Language Translation & Regional Locale Tests', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      await LanguageService.instance.setLanguage('en');
    });

    tearDown(() async {
      await LanguageService.instance.setLanguage('en');
    });

    test('1. AppTranslations returns correct strings for all 7 supported languages', () {
      // English
      expect(AppTranslations.tr('nav_home', languageCode: 'en'), equals('Home'));
      expect(AppTranslations.tr('hero_title', languageCode: 'en'), equals('What would you like to report?'));

      // Hindi
      expect(AppTranslations.tr('nav_home', languageCode: 'hi'), equals('होम'));
      expect(AppTranslations.tr('nav_report', languageCode: 'hi'), equals('शिकायत दर्ज करें'));
      expect(AppTranslations.tr('hero_title', languageCode: 'hi'), equals('आप क्या शिकायत दर्ज करना चाहते हैं?'));

      // Telugu
      expect(AppTranslations.tr('nav_home', languageCode: 'te'), equals('హోమ్'));
      expect(AppTranslations.tr('nav_report', languageCode: 'te'), equals('ఫిర్యాదు చేయండి'));
      expect(AppTranslations.tr('hero_title', languageCode: 'te'), equals('మీరు దేనిపై ఫిర్యాదు చేయాలనుకుంటున్నారు?'));

      // Tamil
      expect(AppTranslations.tr('nav_home', languageCode: 'ta'), equals('முகப்பு'));
      expect(AppTranslations.tr('nav_report', languageCode: 'ta'), equals('புகார் செய்க'));

      // Kannada
      expect(AppTranslations.tr('nav_home', languageCode: 'kn'), equals('ಮುಖಪುಟ'));
      expect(AppTranslations.tr('nav_report', languageCode: 'kn'), equals('ದೂರು ನೀಡಿ'));

      // Marathi
      expect(AppTranslations.tr('nav_home', languageCode: 'mr'), equals('मुख्यपृष्ठ'));
      expect(AppTranslations.tr('nav_report', languageCode: 'mr'), equals('तक्रार नोंदवा'));

      // Bengali
      expect(AppTranslations.tr('nav_home', languageCode: 'bn'), equals('হোম'));
      expect(AppTranslations.tr('nav_report', languageCode: 'bn'), equals('অভিযোগ করুন'));

      // Malayalam
      expect(AppTranslations.tr('nav_home', languageCode: 'ml'), equals('ഹോം'));
      expect(AppTranslations.tr('facilities_all', languageCode: 'ml'), equals('എല്ലാം'));

      // Gujarati
      expect(AppTranslations.tr('nav_home', languageCode: 'gu'), equals('હોમ'));
      expect(AppTranslations.tr('facilities_all', languageCode: 'gu'), equals('બધા'));

      // Punjabi
      expect(AppTranslations.tr('nav_home', languageCode: 'pa'), equals('ਹੋਮ'));
      expect(AppTranslations.tr('facilities_all', languageCode: 'pa'), equals('ਸਭ'));

      // Odia
      expect(AppTranslations.tr('nav_home', languageCode: 'or'), equals('ହୋମ୍'));
      expect(AppTranslations.tr('facilities_all', languageCode: 'or'), equals('ସବୁ'));

      // Verify all supportedLanguages have non-English translations for core keys
      for (final lang in LanguageService.instance.supportedLanguages) {
        if (lang.code == 'en') continue;
        expect(
          AppTranslations.tr('nav_home', languageCode: lang.code),
          isNot(equals('Home')),
          reason: 'Missing nav_home translation for ${lang.code}',
        );
        expect(
          AppTranslations.tr('facilities_directions', languageCode: lang.code),
          isNot(equals('Directions')),
          reason: 'Missing facilities_directions translation for ${lang.code}',
        );
      }

      // Fallback
      expect(AppTranslations.tr('non_existent_key', languageCode: 'hi'), equals('non_existent_key'));
    });

    test('2. LanguageService persists and updates reactive language choice', () async {
      final service = LanguageService.instance;
      expect(service.currentLanguageCode, equals('en'));

      bool listenerFired = false;
      void listener() => listenerFired = true;
      service.addListener(listener);

      // Change to Hindi
      await service.setLanguage('hi');
      expect(service.currentLanguageCode, equals('hi'));
      expect(service.currentLanguage.nativeName, equals('हिन्दी'));
      expect(listenerFired, isTrue);

      // Verify persistence in SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('app_language_code'), equals('hi'));

      service.removeListener(listener);
    });

    testWidgets('3. Selecting a language in LanguageSettingsScreen updates the UI across the app',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        AnimatedBuilder(
          animation: LanguageService.instance,
          builder: (context, _) => const MaterialApp(
            home: MainScaffold(),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 2));

      // Verify app starts in English
      expect(find.text('What would you like to report?'), findsOneWidget);
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Profile'), findsOneWidget);

      // Switch language to Telugu via LanguageService
      await LanguageService.instance.setLanguage('te');
      await tester.pump(const Duration(seconds: 2));

      // Verify home and bottom navigation are now in Telugu!
      expect(find.text('మీరు దేనిపై ఫిర్యాదు చేయాలనుకుంటున్నారు?'), findsOneWidget);
      expect(find.text('హోమ్'), findsOneWidget);
      expect(find.text('ప్రొఫైల్'), findsOneWidget);

      // Switch language to Hindi
      await LanguageService.instance.setLanguage('hi');
      await tester.pump(const Duration(seconds: 2));

      // Verify home and bottom navigation are now in Hindi!
      expect(find.text('आप क्या शिकायत दर्ज करना चाहते हैं?'), findsOneWidget);
      expect(find.text('होम'), findsOneWidget);
      expect(find.text('प्रोफाइल'), findsOneWidget);
    });

    testWidgets('4. LanguageSettingsScreen radio selection and save works properly',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        const MaterialApp(
          home: LanguageSettingsScreen(),
        ),
      );
      await tester.pumpAndSettle();

      // Verify radio options are present
      expect(find.text('हिन्दी'), findsOneWidget);
      expect(find.text('తెలుగు'), findsOneWidget);
      expect(find.text('தமிழ்'), findsOneWidget);
      expect(find.text('ಕನ್ನಡ'), findsOneWidget);
      expect(find.text('मराठी'), findsOneWidget);
      expect(find.text('বাংলা'), findsOneWidget);

      // Tap on Telugu
      await tester.tap(find.text('తెలుగు'));
      await tester.pumpAndSettle();

      // Tap Save button
      await tester.tap(find.text('Save Language Preference'));
      await tester.pumpAndSettle();

      // Language should now be 'te'
      expect(LanguageService.instance.currentLanguageCode, equals('te'));
    });
  });
}
