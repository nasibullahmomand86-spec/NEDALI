import 'package:flutter/material.dart';

class NavigationService {
  NavigationService._();

  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();

  static final Set<String> _activeIncomingCallIds = {};

  static Future<void> open(Widget screen) async {
    await WidgetsBinding.instance.endOfFrame;

    final navigator = navigatorKey.currentState;

    if (navigator == null) return;

    await navigator.push(
      MaterialPageRoute(
        builder: (_) => screen,
      ),
    );
  }

  static Future<bool> openIncomingCall(
    String callId,
    Widget screen,
  ) async {
    await WidgetsBinding.instance.endOfFrame;

    final navigator = navigatorKey.currentState;

    if (navigator == null) return false;

    if (!_activeIncomingCallIds.add(callId)) {
      return false;
    }

    try {
      await navigator.push(
        MaterialPageRoute(
          fullscreenDialog: true,
          builder: (_) => screen,
        ),
      );

      return true;
    } finally {
      _activeIncomingCallIds.remove(callId);
    }
  }
}
