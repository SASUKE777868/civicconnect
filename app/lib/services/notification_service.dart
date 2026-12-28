import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../screens/reports/complaint_details_screen.dart';

/// Top-level background message handler required by FCM for Android background and terminated states.
/// Marked with `@pragma('vm:entry-point')` so Flutter engine can invoke it in an isolated background thread.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  debugPrint('Handling background FCM message ID: ${message.messageId}');
}

/// Service responsible for managing Firebase Cloud Messaging (FCM) on Android and Web,
/// handling notification permissions, token synchronization, foreground alerts,
/// account switching/logout cleanup, and deep-link navigation.
class NotificationService {
  NotificationService({
    FirebaseMessaging? messaging,
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _customMessaging = messaging,
        _customFirestore = firestore,
        _customAuth = auth;

  static final NotificationService instance = NotificationService();

  final FirebaseMessaging? _customMessaging;
  final FirebaseFirestore? _customFirestore;
  final FirebaseAuth? _customAuth;

  FirebaseMessaging get messaging => _customMessaging ?? FirebaseMessaging.instance;
  FirebaseFirestore get firestore => _customFirestore ?? FirebaseFirestore.instance;
  FirebaseAuth get auth => _customAuth ?? FirebaseAuth.instance;

  StreamSubscription<String>? _tokenRefreshSub;
  StreamSubscription<RemoteMessage>? _onMessageSub;
  StreamSubscription<RemoteMessage>? _onMessageOpenedAppSub;
  StreamSubscription<User?>? _authSubscription;

  GlobalKey<NavigatorState>? _navigatorKey;
  String? _lastToken;
  String? _currentUid;
  String? _pendingComplaintId;

  /// Validates complaint notification payload for safe format and ID structure.
  /// Prevents malicious or corrupted payloads from triggering unintended behavior.
  static bool isValidComplaintPayload(Map<String, dynamic>? data) {
    if (data == null) return false;
    final complaintId = data['complaintId'];
    if (complaintId == null || complaintId is! String) return false;
    final trimmed = complaintId.trim();
    if (trimmed.isEmpty || trimmed.length > 120) return false;
    // Alphanumeric with hyphens/underscores only
    final idRegex = RegExp(r'^[a-zA-Z0-9_\-]+$');
    return idRegex.hasMatch(trimmed);
  }

  /// Extracts the validated complaint ID from message data, or returns null if invalid.
  static String? extractValidComplaintId(Map<String, dynamic>? data) {
    if (!isValidComplaintPayload(data)) return null;
    return (data!['complaintId'] as String).trim();
  }

  /// Initializes notification permissions, listeners, and handles initial message taps.
  Future<void> initialize({GlobalKey<NavigatorState>? navigatorKey}) async {
    _navigatorKey = navigatorKey;

    try {
      // 1. Register top-level background handler if supported
      try {
        FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
      } catch (bgErr) {
        debugPrint('FCM background handler registration note: $bgErr');
      }

      // 2. Request notification permissions (required for Android 13+ / iOS / Web)
      final settings = await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        provisional: false,
      );

      if (settings.authorizationStatus == AuthorizationStatus.authorized ||
          settings.authorizationStatus == AuthorizationStatus.provisional) {
        debugPrint('Notification permission granted.');
      } else {
        debugPrint('Notification permission denied or dismissed by citizen.');
      }

      // 3. Listen to authentication state for automatic token synchronization and account switching
      _authSubscription = auth.authStateChanges().listen((User? user) async {
        if (user != null) {
          _currentUid = user.uid;
          await _syncFcmToken();
        } else {
          _currentUid = null;
        }
      });

      // 4. Initial token sync if already signed in
      if (auth.currentUser != null) {
        _currentUid = auth.currentUser!.uid;
        await _syncFcmToken();
      }

      // 5. Listen for token refresh events
      // ignore: deprecated_member_use
      _tokenRefreshSub = messaging.onTokenRefresh.listen((newToken) async {
        _lastToken = newToken;
        await _saveTokenToFirestore(newToken);
      });

      // 6. Foreground message handling
      _onMessageSub = FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        _handleForegroundMessage(message);
      });

      // 7. Notification tap while app is in background
      _onMessageOpenedAppSub =
          FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
        _handleNotificationTap(message);
      });

      // 8. Notification tap when app was terminated
      final initialMessage = await messaging.getInitialMessage();
      if (initialMessage != null) {
        _handleNotificationTap(initialMessage);
      }

      // 9. Process any pending complaint navigation
      if (_pendingComplaintId != null) {
        final pendingId = _pendingComplaintId!;
        _pendingComplaintId = null;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _navigateToComplaint(pendingId);
        });
      }
    } catch (e) {
      debugPrint('NotificationService initialization note: $e');
    }
  }

  /// Syncs current device FCM token to authenticated user's Firestore record.
  Future<void> _syncFcmToken() async {
    try {
      // ignore: deprecated_member_use
      final token = await messaging.getToken();
      if (token != null && token.isNotEmpty) {
        _lastToken = token;
        await _saveTokenToFirestore(token);
      }
    } catch (e) {
      debugPrint('FCM token retrieval note: $e');
    }
  }

  /// Saves FCM token scoped to the authenticated citizen's personal fcm_tokens subcollection.
  Future<void> _saveTokenToFirestore(String token) async {
    final uid = _currentUid ?? auth.currentUser?.uid;
    if (uid == null || uid.isEmpty) return;

    try {
      final tokenRef = firestore
          .collection('users')
          .doc(uid)
          .collection('fcm_tokens')
          .doc(token);

      await tokenRef.set({
        'token': token,
        'platform': kIsWeb ? 'web' : defaultTargetPlatform.name,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('FCM token sync to Firestore note: $e');
    }
  }

  /// Cleans up FCM token upon logout or account switching to avoid stray notifications.
  Future<void> cleanupToken(String citizenUid) async {
    final uid = citizenUid.trim();
    if (_lastToken == null || uid.isEmpty) return;

    try {
      final tokenRef = firestore
          .collection('users')
          .doc(uid)
          .collection('fcm_tokens')
          .doc(_lastToken);

      await tokenRef.delete().timeout(const Duration(seconds: 2));
      _lastToken = null;
      _currentUid = null;
    } catch (e) {
      debugPrint('FCM token cleanup note: $e');
    }
  }

  void _handleForegroundMessage(RemoteMessage message) {
    debugPrint('Foreground notification received: ${message.notification?.title}');
    final context = _navigatorKey?.currentContext;
    if (context == null) return;

    // Use minimal, safe notification content to protect citizen privacy
    final title = message.notification?.title ?? 'Grievance Update';
    final body = message.notification?.body ?? 'Your complaint status has changed.';
    final complaintId = extractValidComplaintId(message.data);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 2),
            Text(body, style: const TextStyle(fontSize: 12)),
          ],
        ),
        action: complaintId != null
            ? SnackBarAction(
                label: 'View',
                onPressed: () => _navigateToComplaint(complaintId),
              )
            : null,
        duration: const Duration(seconds: 4),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _handleNotificationTap(RemoteMessage message) {
    final complaintId = extractValidComplaintId(message.data);
    if (complaintId != null) {
      _navigateToComplaint(complaintId);
    } else {
      debugPrint('Notification payload did not contain a valid complaintId.');
    }
  }

  void _navigateToComplaint(String complaintId) {
    final navState = _navigatorKey?.currentState;
    if (navState == null) {
      _pendingComplaintId = complaintId;
      return;
    }

    // Secure navigation: Re-fetches complaint through authorized Firestore access.
    // If the authenticated citizen is not authorized or the record does not exist,
    // ComplaintDetailsScreen safely renders access denied or not found.
    navState.push(
      MaterialPageRoute(
        builder: (_) => ComplaintDetailsScreen(complaintId: complaintId),
      ),
    );
  }

  void dispose() {
    _tokenRefreshSub?.cancel();
    _onMessageSub?.cancel();
    _onMessageOpenedAppSub?.cancel();
    _authSubscription?.cancel();
  }
}
