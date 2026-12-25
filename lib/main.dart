
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';

import 'core/theme/app_theme.dart';
import 'features/auth/presentation/screens/auth_gate.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(
  RemoteMessage message,
) async {
  await Firebase.initializeApp();
}

Future<void> _saveFcmToken(
  String uid,
  String token,
) async {
  await FirebaseFirestore.instance
      .collection('user_private')
      .doc(uid)
      .set({
    'fcmToken': token,
    'fcmTokenUpdatedAt': FieldValue.serverTimestamp(),
  }, SetOptions(merge: true));
}

Future<void> _initializeNotifications() async {
  final messaging = FirebaseMessaging.instance;

  FirebaseMessaging.onBackgroundMessage(
    firebaseMessagingBackgroundHandler,
  );

  await messaging.requestPermission(
    alert: true,
    badge: true,
    sound: true,
  );

  FirebaseMessaging.onMessage.listen((RemoteMessage message) {
    // دریافت پیام در حالت باز بودن برنامه
  });

  FirebaseMessaging.onMessageOpenedApp.listen(
    (RemoteMessage message) {
      // کاربر روی اعلان کلیک کرده است
    },
  );

  final initialMessage = await messaging.getInitialMessage();

  if (initialMessage != null) {
    // برنامه با کلیک روی اعلان باز شده است
  }

  final token = await messaging.getToken();

  if (token != null) {
    final user = FirebaseAuth.instance.currentUser;

    if (user != null) {
      await _saveFcmToken(user.uid, token);
    }
  }

  FirebaseAuth.instance.authStateChanges().listen((user) async {
    if (user == null) return;

    try {
      final newToken = await messaging.getToken();

      if (newToken != null) {
        await _saveFcmToken(user.uid, newToken);
      }
    } catch (_) {}
  });

  messaging.onTokenRefresh.listen((newToken) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return;

    try {
      await _saveFcmToken(user.uid, newToken);
    } catch (_) {}
  });
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp();

  await _initializeNotifications();

  runApp(const NedaliApp());
}

class NedaliApp extends StatelessWidget {
  const NedaliApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'NEDALI',
      theme: AppTheme.light,
      home: const AuthGate(),
    );
  }
}
