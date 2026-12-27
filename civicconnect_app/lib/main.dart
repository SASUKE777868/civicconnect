import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'firebase_options.dart';
import 'screens/auth/auth_wrapper.dart';
import 'services/language_service.dart';
import 'services/notification_service.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    // Initialize notifications and listen for FCM message events
    await NotificationService.instance.initialize(
      navigatorKey: CivicConnectApp.navigatorKey,
    );
  } catch (e) {
    debugPrint('Firebase initialization note: $e');
  }

  // Initialize saved language preference
  try {
    await LanguageService.instance.initialize();
  } catch (e) {
    debugPrint('LanguageService initialization note: $e');
  }

  runApp(const CivicConnectApp());
}

/// CivicConnect citizen application root widget.
class CivicConnectApp extends StatelessWidget {
  const CivicConnectApp({super.key, this.home});

  final Widget? home;
  static final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: LanguageService.instance,
      builder: (context, _) {
        return MaterialApp(
          navigatorKey: navigatorKey,
          title: 'CivicConnect',
          locale: Locale(LanguageService.instance.currentLanguageCode),
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          scrollBehavior: const _CivicScrollBehavior(),
          home: home ?? const AuthWrapper(),
        );
      },
    );
  }
}

/// Global scroll behavior applying silky iOS-style bouncing physics across all scrollable views.
class _CivicScrollBehavior extends MaterialScrollBehavior {
  const _CivicScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) {
    return const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics());
  }
}
