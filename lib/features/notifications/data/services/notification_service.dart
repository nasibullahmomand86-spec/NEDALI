
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

class NotificationService {
  NotificationService._();

  static final NotificationService instance =
      NotificationService._();

  final FirebaseMessaging _messaging =
      FirebaseMessaging.instance;

  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  StreamSubscription<String>? _tokenSubscription;
  StreamSubscription<RemoteMessage>? _foregroundSubscription;
  StreamSubscription<RemoteMessage>? _openedSubscription;

  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;

    _initialized = true;

    try {
      await _messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      await _saveCurrentToken();

      _tokenSubscription =
          _messaging.onTokenRefresh.listen((token) {
        unawaited(_saveToken(token));
      });

      _foregroundSubscription =
          FirebaseMessaging.onMessage.listen(
        _handleForegroundMessage,
      );

      _openedSubscription =
          FirebaseMessaging.onMessageOpenedApp.listen(
        _handleNotificationTap,
      );

      final initialMessage =
          await _messaging.getInitialMessage();

      if (initialMessage != null) {
        _handleNotificationTap(initialMessage);
      }

      FirebaseAuth.instance.authStateChanges().listen(
        (user) {
          if (user != null) {
            unawaited(_saveCurrentToken());
          }
        },
      );
    } catch (error) {
      debugPrint('Notification initialization error: $error');
      _initialized = false;
    }
  }

  Future<void> _saveCurrentToken() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return;

    try {
      final token = await _messaging.getToken();

      if (token != null && token.isNotEmpty) {
        await _saveToken(token);
      }
    } catch (error) {
      debugPrint('FCM token error: $error');
    }
  }

  Future<void> _saveToken(String token) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null || token.isEmpty) return;

    try {
      await _firestore
          .collection('user_private')
          .doc(user.uid)
          .set({
        'fcmToken': token,
        'fcmTokenUpdatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (error) {
      debugPrint('Saving FCM token failed: $error');
    }
  }

  void _handleForegroundMessage(RemoteMessage message) {
    debugPrint(
      'Foreground notification: ${message.data}',
    );

    // نمایش اعلان هنگام باز بودن برنامه
    // در مرحله بعد با اعلان محلی تکمیل می‌شود.
  }

  void _handleNotificationTap(RemoteMessage message) {
    final data = message.data;

    final type = data['type'];
    final conversationId = data['conversationId'];
    final callId = data['callId'];

    debugPrint('Notification tapped: $type');

    if (type == 'message' && conversationId != null) {
      // باز کردن صفحه گفت‌وگو در مرحله بعد
      debugPrint('Open conversation: $conversationId');
    }

    if (type == 'incoming_call' && callId != null) {
      // باز کردن صفحه تماس در مرحله بعد
      debugPrint('Open incoming call: $callId');
    }
  }

  Future<void> removeToken() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return;

    try {
      await _firestore
          .collection('user_private')
          .doc(user.uid)
          .update({
        'fcmToken': FieldValue.delete(),
        'fcmTokenUpdatedAt': FieldValue.delete(),
      });
    } catch (error) {
      debugPrint('Removing FCM token failed: $error');
    }
  }

  Future<void> dispose() async {
    await _tokenSubscription?.cancel();
    await _foregroundSubscription?.cancel();
    await _openedSubscription?.cancel();

    _tokenSubscription = null;
    _foregroundSubscription = null;
    _openedSubscription = null;

    _initialized = false;
  }
}
