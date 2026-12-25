
import 'package:flutter/material.dart';

class NavigationService {
  NavigationService._();

  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();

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
}
