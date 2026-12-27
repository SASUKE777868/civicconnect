import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'helpers/reachability.dart';

/// Service managing device connectivity awareness and actual backend reachability checks.
/// Emits state updates to allow unobtrusive offline indicators and retry handling.
class ConnectivityService {
  ConnectivityService({Connectivity? connectivity})
      : _connectivity = connectivity ?? Connectivity() {
    _init();
  }

  static final ConnectivityService instance = ConnectivityService();

  final Connectivity _connectivity;
  final ValueNotifier<bool> isOnlineNotifier = ValueNotifier<bool>(true);
  final StreamController<bool> _connectivityController = StreamController<bool>.broadcast();

  Stream<bool> get onConnectivityChanged => _connectivityController.stream;
  bool get isOnline => isOnlineNotifier.value;

  StreamSubscription<List<ConnectivityResult>>? _subscription;

  void _init() {
    // Avoid triggering real OS DNS sockets in test environments
    if (WidgetsBinding.instance.runtimeType.toString().contains('TestWidgetsFlutterBinding')) {
      return;
    }

    // Initial check
    checkReachability();

    // Listen to OS-level connectivity change events
    _subscription = _connectivity.onConnectivityChanged.listen((results) async {
      final hasNetworkInterface = results.any((r) => r != ConnectivityResult.none);
      if (!hasNetworkInterface) {
        _updateOnlineState(false);
      } else {
        // Confirm actual socket / endpoint reachability
        await checkReachability();
      }
    });
  }

  /// Verifies actual reachability beyond simple interface detection.
  Future<bool> checkReachability() async {
    try {
      final results = await _connectivity.checkConnectivity();
      final hasInterface = results.any((r) => r != ConnectivityResult.none);
      if (!hasInterface) {
        _updateOnlineState(false);
        return false;
      }

      if (kIsWeb) {
        // On web, interface presence is the primary reliable indicator
        _updateOnlineState(true);
        return true;
      }

      // On mobile/desktop, perform a low-latency socket lookup to verify actual internet access
      final reachable = await checkSocketReachability();
      _updateOnlineState(reachable);
      return reachable;
    } catch (_) {
      _updateOnlineState(false);
      return false;
    }
  }

  void _updateOnlineState(bool online) {
    if (isOnlineNotifier.value != online) {
      isOnlineNotifier.value = online;
      _connectivityController.add(online);
    }
  }

  @visibleForTesting
  void setOnlineForTesting(bool online) {
    _updateOnlineState(online);
  }

  void dispose() {
    _subscription?.cancel();
    _connectivityController.close();
  }
}
