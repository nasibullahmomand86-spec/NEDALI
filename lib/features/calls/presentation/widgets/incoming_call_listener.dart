
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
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

          if (data['status'] != 'ringing') continue;

          _handledCalls.add(callId);

          unawaited(_openIncomingCall(callId, data));

          break;
        }
      },
      onError: (error) {
        debugPrint('Incoming call listener error: $error');
      },
    );
  }

  Future<void> _openIncomingCall(
    String callId,
    Map<String, dynamic> callData,
  ) async {
    if (!mounted || _activeCallId != null || _openingCall) {
      return;
    }

    _openingCall = true;
    _activeCallId = callId;

    try {
      final callerId = callData['callerId']?.toString();

      if (callerId == null || callerId.isEmpty) return;

      final callSnapshot = await FirebaseFirestore.instance
          .collection('calls')
          .doc(callId)
          .get();

      if (!mounted || !callSnapshot.exists) return;

      final latestCall = callSnapshot.data();

      if (latestCall == null ||
          latestCall['status'] != 'ringing' ||
          latestCall['calleeId'] !=
              FirebaseAuth.instance.currentUser?.uid) {
        return;
      }

      final userSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(callerId)
          .get();

      if (!mounted) return;

      final userData = userSnapshot.data() ?? {};

      final callerName =
          (userData['name'] ??
                  userData['username'] ??
                  'کاربر NEDALI')
              .toString();

      final callerPhoto =
          userData['photoUrl']?.toString();

      await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          fullscreenDialog: true,
          builder: (_) => IncomingCallScreen(
            callId: callId,
            callerId: callerId,
            callerName: callerName,
            callerPhoto: callerPhoto,
            videoCall: latestCall['type'] == 'video',
          ),
        ),
      );
    } catch (error) {
      debugPrint('Opening incoming call failed: $error');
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
