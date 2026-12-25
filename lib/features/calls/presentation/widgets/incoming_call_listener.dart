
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
        for (final change in snapshot.docChanges) {
          if (change.type != DocumentChangeType.added) {
            continue;
          }

          final callId = change.doc.id;

          if (_handledCalls.contains(callId) ||
              _activeCallId != null) {
            continue;
          }

          _handledCalls.add(callId);

          _openIncomingCall(
            callId,
            change.doc.data(),
          );
        }
      },
      onError: (_) {},
    );
  }

  Future<void> _openIncomingCall(
    String callId,
    Map<String, dynamic> callData,
  ) async {
    if (!mounted || _activeCallId != null) return;

    _activeCallId = callId;

    final callerId = callData['callerId'] as String?;
    final callType = callData['type'] as String?;

    if (callerId == null) {
      _activeCallId = null;
      return;
    }

    try {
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
      // تماس ممکن است پیش از بازشدن صفحه پایان یافته باشد.
    } finally {
      _activeCallId = null;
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
