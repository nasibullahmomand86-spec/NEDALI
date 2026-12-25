
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../data/services/call_service.dart';
import '../screens/incoming_call_screen.dart';

class IncomingCallListener extends StatefulWidget {
  final Widget child;

  const IncomingCallListener({
    super.key,
    required this.child,
  });

  @override
  State<IncomingCallListener> createState() =>
      _IncomingCallListenerState();
}

class _IncomingCallListenerState
    extends State<IncomingCallListener> {
  final CallService _callService = CallService();

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>?
      _subscription;

  String? _activeCallId;

  final Set<String> _handledCalls = {};

  bool _openingCall = false;

  @override
  void initState() {
    super.initState();
    _listenForCalls();
  }

  void _listenForCalls() {
    _subscription = _callService
        .watchIncomingCalls()
        .listen(
      (snapshot) {
        if (!mounted || _openingCall) return;

        for (final change in snapshot.docChanges) {
          if (change.type != DocumentChangeType.added) {
            continue;
          }

          final callId = change.doc.id;

          if (_handledCalls.contains(callId) ||
              _activeCallId != null) {
            continue;
          }

          final data = change.doc.data();

          if (data['status'] != 'ringing') {
            continue;
          }

          _handledCalls.add(callId);

          _openIncomingCall(callId, data);

          break;
        }
      },
      onError: (_) {
        // خطای موقت اتصال Firestore
      },
    );
  }

  Future<void> _openIncomingCall(
    String callId,
    Map<String, dynamic> callData,
  ) async {
    if (!mounted ||
        _activeCallId != null ||
        _openingCall) {
      return;
    }

    _openingCall = true;
    _activeCallId = callId;

    final callerId = callData['callerId'] as String?;
    final callType = callData['type'] as String?;

    try {
      if (callerId == null || callerId.isEmpty) {
        return;
      }

      // پیش از نمایش صفحه بررسی می‌کنیم که تماس هنوز برقرار است.
      final callSnapshot = await FirebaseFirestore.instance
          .collection('calls')
          .doc(callId)
          .get();

      if (!mounted || !callSnapshot.exists) return;

      final latestCall = callSnapshot.data();

      if (latestCall == null ||
          latestCall['status'] != 'ringing' ||
          latestCall['calleeId'] == null) {
        return;
      }

      final userSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(callerId)
          .get();

      if (!mounted) return;

      final userData = userSnapshot.data() ?? {};

      final callerName =
          userData['name'] as String? ?? 'کاربر NEDALI';

      final callerPhoto =
          userData['photoUrl'] as String?;

      final result = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          fullscreenDialog: true,
          builder: (_) => IncomingCallScreen(
            callId: callId,
            callerId: callerId,
            callerName: callerName,
            callerPhoto: callerPhoto,
            videoCall: callType == 'video',
          ),
        ),
      );

      if (result == false) {
        await _callService.rejectCall(callId);
      }
    } catch (_) {
      // خطای دریافت اطلاعات یا پایان تماس
    } finally {
      _activeCallId = null;
      _openingCall = false;
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}
