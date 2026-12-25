
import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../../../core/navigation/navigation_service.dart';
import '../../../calls/presentation/screens/incoming_call_screen.dart';
import '../../../chat/presentation/screens/chat_screen.dart';

class NotificationService {
  NotificationService._();

  static final NotificationService instance =
      NotificationService._();

  final FirebaseMessaging _messaging =
      FirebaseMessaging.instance;

  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  StreamSubscription<String>? _tokenSubscription;
  StreamSubscription<RemoteMessage>? _foregroundSubscription;
  StreamSubscription<RemoteMessage>? _openedSubscription;
  StreamSubscription<User?>? _authSubscription;

  bool _initialized = false;

  static const String _channelId = 'nedali_messages';
  static const String _channelName = 'NEDALI Notifications';

  Future<void> initialize() async {
    if (_initialized) return;

    try {
      const androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');

      const darwinSettings = DarwinInitializationSettings();

      const initializationSettings = InitializationSettings(
        android: androidSettings,
        iOS: darwinSettings,
      );

      await _localNotifications.initialize(
        initializationSettings,
        onDidReceiveNotificationResponse: (response) {
          _handleLocalNotificationTap(response.payload);
        },
      );

      final androidPlugin = _localNotifications
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();

      await androidPlugin?.createNotificationChannel(
        const AndroidNotificationChannel(
          _channelId,
          _channelName,
          description: 'پیام‌ها و تماس‌های جدید NEDALI',
          importance: Importance.max,
        ),
      );

      await _messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      _foregroundSubscription =
          FirebaseMessaging.onMessage.listen(
        _handleForegroundMessage,
      );

      _openedSubscription =
          FirebaseMessaging.onMessageOpenedApp.listen(
        _handleNotificationTap,
      );

      _tokenSubscription =
          _messaging.onTokenRefresh.listen((token) {
        unawaited(_saveToken(token));
      });

      _authSubscription =
          FirebaseAuth.instance.authStateChanges().listen((user) {
        if (user != null) {
          unawaited(_saveCurrentToken());
        }
      });

      await _saveCurrentToken();

      final initialMessage =
          await _messaging.getInitialMessage();

      if (initialMessage != null) {
        await _handleNotificationData(initialMessage.data);
      }

      _initialized = true;
    } catch (error) {
      debugPrint('Notification initialization error: $error');
    }
  }

  Future<void> _saveCurrentToken() async {
    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) return;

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

  Future<void> _handleForegroundMessage(
    RemoteMessage message,
  ) async {
    final title = message.notification?.title ??
        message.data['title'] ??
        'NEDALI';

    final body = message.notification?.body ??
        message.data['body'] ??
        'پیام جدید دریافت کردید';

    try {
      await _localNotifications.show(
        message.hashCode & 0x7fffffff,
        title,
        body,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            _channelId,
            _channelName,
            channelDescription: 'پیام‌ها و تماس‌های جدید NEDALI',
            importance: Importance.max,
            priority: Priority.high,
            playSound: true,
            enableVibration: true,
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
        payload: jsonEncode(message.data),
      );
    } catch (error) {
      debugPrint('Showing notification failed: $error');
    }
  }

  Future<void> _handleNotificationTap(
    RemoteMessage message,
  ) async {
    await _handleNotificationData(message.data);
  }

  void _handleLocalNotificationTap(String? payload) {
    if (payload == null || payload.isEmpty) return;

    try {
      final decoded = jsonDecode(payload);

      if (decoded is Map) {
        final data = Map<String, dynamic>.from(decoded);
        unawaited(_handleNotificationData(data));
      }
    } catch (error) {
      debugPrint('Notification payload error: $error');
    }
  }

  Future<void> _handleNotificationData(
    Map<String, dynamic> data,
  ) async {
    try {
      final currentUser = FirebaseAuth.instance.currentUser;

      if (currentUser == null) return;

      final type = data['type']?.toString();

      if (type == 'message') {
        final conversationId =
            data['conversationId']?.toString() ?? '';

        if (conversationId.isEmpty) return;

        await NavigationService.open(
          ChatScreen(
            conversationId: conversationId,
          ),
        );

        return;
      }

      if (type == 'incoming_call') {
        final callId = data['callId']?.toString() ?? '';

        if (callId.isEmpty) return;

        final callSnapshot = await _firestore
            .collection('calls')
            .doc(callId)
            .get();

        if (!callSnapshot.exists) return;

        final callData = callSnapshot.data();

        if (callData == null) return;

        if (callData['calleeId'] != currentUser.uid) return;

        if (callData['status'] != 'ringing') return;

        final callerId =
            callData['callerId']?.toString() ?? '';

        if (callerId.isEmpty) return;

        final callerSnapshot = await _firestore
            .collection('users')
            .doc(callerId)
            .get();

        final callerData = callerSnapshot.data() ?? {};

        final callerName =
            (callerData['name'] ??
                    callerData['username'] ??
                    'کاربر NEDALI')
                .toString();

        final callerPhoto =
            callerData['photoUrl']?.toString();

        final videoCall = callData['type'] == 'video';

        await NavigationService.openIncomingCall(
          callId,
          IncomingCallScreen(
            callId: callId,
            callerId: callerId,
            callerName: callerName,
            callerPhoto: callerPhoto,
            videoCall: videoCall,
          ),
        );
      }
    } catch (error) {
      debugPrint('Opening notification failed: $error');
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
    await _authSubscription?.cancel();

    await _localNotifications.cancelAll();

    _tokenSubscription = null;
    _foregroundSubscription = null;
    _openedSubscription = null;
    _authSubscription = null;

    _initialized = false;
  }
}
