
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

class CallService {
  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  final FirebaseAuth _auth = FirebaseAuth.instance;

  RTCPeerConnection? _peerConnection;
  MediaStream? _localStream;
  MediaStream? _remoteStream;

  String? _currentCallId;

  bool _isCaller = false;
  bool _remoteDescriptionSet = false;
  bool _answerApplied = false;
  bool _isDisposing = false;
  bool _processingAnswer = false;

  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>?
      _callSubscription;

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>?
      _candidateSubscription;

  final List<RTCIceCandidate> _pendingCandidates = [];

  String? get currentCallId => _currentCallId;

  MediaStream? get localStream => _localStream;

  MediaStream? get remoteStream => _remoteStream;

  bool get isInCall => _peerConnection != null;

  String get _myId {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('ابتدا وارد حساب خود شوید');
    }

    return user.uid;
  }

  DocumentReference<Map<String, dynamic>> _callRef(
    String callId,
  ) {
    return _firestore.collection('calls').doc(callId);
  }

  Future<void> _createPeerConnection({
    required bool video,
  }) async {
    final configuration = {
      'iceServers': [
        {
          'urls': [
            'stun:stun.l.google.com:19302',
          ],
        },
      ],
    };

    _peerConnection = await createPeerConnection(
      configuration,
    );

    final connection = _peerConnection!;

    connection.onIceCandidate = (candidate) async {
      if (candidate.candidate == null ||
          candidate.candidate!.isEmpty ||
          _currentCallId == null ||
          _isDisposing) {
        return;
      }

      try {
        final call = _callRef(_currentCallId!);

        final collection = call.collection(
          _isCaller
              ? 'callerCandidates'
              : 'calleeCandidates',
        );

        await collection.add({
          'candidate': candidate.candidate,
          'sdpMid': candidate.sdpMid,
          'sdpMLineIndex': candidate.sdpMLineIndex,
        });
      } catch (_) {
        // خطای موقت شبکه یا پایان تماس
      }
    };

    connection.onTrack = (event) {
      if (_isDisposing) return;

      if (event.streams.isNotEmpty) {
        _remoteStream = event.streams.first;
      }
    };

    _localStream =
        await navigator.mediaDevices.getUserMedia({
      'audio': true,
      'video': video
          ? {
              'facingMode': 'user',
            }
          : false,
    });

    for (final track in _localStream!.getTracks()) {
      await connection.addTrack(
        track,
        _localStream!,
      );
    }
  }

  Future<String> startCall({
    required String receiverId,
    required bool video,
  }) async {
    if (receiverId.isEmpty) {
      throw Exception('شناسه مخاطب معتبر نیست');
    }

    if (receiverId == _myId) {
      throw Exception('نمی‌توانید به خودتان زنگ بزنید');
    }

    await dispose();

    _isCaller = true;
    _remoteDescriptionSet = false;
    _answerApplied = false;
    _processingAnswer = false;

    try {
      await _createPeerConnection(video: video);

      final call = _firestore.collection('calls').doc();

      _currentCallId = call.id;

      final offer = await _peerConnection!.createOffer();

      // ابتدا سند تماس ایجاد می‌شود تا هنگام تولید ICE
      // قوانین Firestore اجازه ثبت نامزدها را بدهند.
      await call.set({
        'callerId': _myId,
        'calleeId': receiverId,
        'type': video ? 'video' : 'audio',
        'status': 'ringing',
        'offer': {
          'sdp': offer.sdp,
          'type': offer.type,
        },
        'answer': null,
        'createdAt': FieldValue.serverTimestamp(),
      });

      await _peerConnection!.setLocalDescription(offer);

      _listenForAnswer(call.id);

      _listenForRemoteCandidates(
        call.id,
        'calleeCandidates',
      );

      return call.id;
    } catch (e) {
      final callId = _currentCallId;

      if (callId != null) {
        try {
          await _callRef(callId).update({
            'status': 'ended',
            'endedAt': FieldValue.serverTimestamp(),
          });
        } catch (_) {}
      }

      await dispose();

      throw Exception('شروع تماس ناموفق بود: $e');
    }
  }

  void _listenForAnswer(String callId) {
    _callSubscription?.cancel();

    _callSubscription =
        _callRef(callId).snapshots().listen(
      (snapshot) async {
        if (!snapshot.exists || _isDisposing) {
          return;
        }

        final data = snapshot.data();

        if (data == null) return;

        final status = data['status'];

        if (status == 'ended' || status == 'rejected') {
          await dispose();
          return;
        }

        final answer = data['answer'];

        if (answer is Map &&
            !_answerApplied &&
            !_processingAnswer &&
            _peerConnection != null) {
          _processingAnswer = true;

          try {
            await _peerConnection!.setRemoteDescription(
              RTCSessionDescription(
                answer['sdp'] as String?,
                answer['type'] as String?,
              ),
            );

            _answerApplied = true;
            _remoteDescriptionSet = true;

            await _flushPendingCandidates();
          } catch (_) {
            // در صورت خطا امکان تلاش مجدد وجود دارد.
          } finally {
            _processingAnswer = false;
          }
        }
      },
      onError: (_) {},
    );
  }

  Future<void> acceptCall(String callId) async {
    await dispose();

    _isCaller = false;
    _currentCallId = callId;
    _remoteDescriptionSet = false;
    _answerApplied = false;

    try {
      final call = _callRef(callId);

      final snapshot = await call.get();

      if (!snapshot.exists) {
        throw Exception('تماس پیدا نشد');
      }

      final data = snapshot.data();

      if (data == null) {
        throw Exception('اطلاعات تماس موجود نیست');
      }

      if (data['calleeId'] != _myId ||
          data['status'] != 'ringing') {
        throw Exception('این تماس قابل پاسخ‌دادن نیست');
      }

      final video = data['type'] == 'video';
      final offer = data['offer'];

      if (offer is! Map ||
          offer['sdp'] == null ||
          offer['type'] == null) {
        throw Exception('اطلاعات تماس نامعتبر است');
      }

      await _createPeerConnection(video: video);

      await _peerConnection!.setRemoteDescription(
        RTCSessionDescription(
          offer['sdp'] as String?,
          offer['type'] as String?,
        ),
      );

      _remoteDescriptionSet = true;

      await _flushPendingCandidates();

      _listenForRemoteCandidates(
        callId,
        'callerCandidates',
      );

      final answer = await _peerConnection!.createAnswer();

      await _peerConnection!.setLocalDescription(answer);

      await call.update({
        'answer': {
          'sdp': answer.sdp,
          'type': answer.type,
        },
        'status': 'accepted',
        'acceptedAt': FieldValue.serverTimestamp(),
      });

      _watchCallStatus(callId);
    } catch (e) {
      await dispose();

      throw Exception('پاسخ به تماس ناموفق بود: $e');
    }
  }

  void _listenForRemoteCandidates(
    String callId,
    String collectionName,
  ) {
    _candidateSubscription?.cancel();

    _candidateSubscription = _callRef(callId)
        .collection(collectionName)
        .snapshots()
        .listen(
      (snapshot) async {
        for (final change in snapshot.docChanges) {
          if (change.type != DocumentChangeType.added ||
              _isDisposing) {
            continue;
          }

          final data = change.doc.data();

          if (data == null) continue;

          final candidateValue = data['candidate'];

          if (candidateValue is! String ||
              candidateValue.isEmpty) {
            continue;
          }

          final candidate = RTCIceCandidate(
            candidateValue,
            data['sdpMid'] as String?,
            (data['sdpMLineIndex'] as num?)?.toInt(),
          );

          if (!_remoteDescriptionSet) {
            _pendingCandidates.add(candidate);
          } else {
            await _addCandidate(candidate);
          }
        }
      },
      onError: (_) {},
    );
  }

  Future<void> _flushPendingCandidates() async {
    if (!_remoteDescriptionSet ||
        _peerConnection == null) {
      return;
    }

    final candidates = List<RTCIceCandidate>.from(
      _pendingCandidates,
    );

    _pendingCandidates.clear();

    for (final candidate in candidates) {
      await _addCandidate(candidate);
    }
  }

  Future<void> _addCandidate(
    RTCIceCandidate candidate,
  ) async {
    if (_peerConnection == null || _isDisposing) {
      return;
    }

    try {
      await _peerConnection!.addCandidate(candidate);
    } catch (_) {
      // خطای احتمالی ICE
    }
  }

  void _watchCallStatus(String callId) {
    _callSubscription?.cancel();

    _callSubscription =
        _callRef(callId).snapshots().listen(
      (snapshot) async {
        if (!snapshot.exists || _isDisposing) {
          return;
        }

        final status = snapshot.data()?['status'];

        if (status == 'ended' || status == 'rejected') {
          await dispose();
        }
      },
      onError: (_) {},
    );
  }

  Stream<QuerySnapshot<Map<String, dynamic>>>
      watchIncomingCalls() {
    return _firestore
        .collection('calls')
        .where('calleeId', isEqualTo: _myId)
        .where('status', isEqualTo: 'ringing')
        .snapshots();
  }

  Future<void> rejectCall(String callId) async {
    final call = _callRef(callId);

    try {
      final snapshot = await call.get();

      if (!snapshot.exists) return;

      final data = snapshot.data();

      if (data == null) return;

      if (data['callerId'] != _myId &&
          data['calleeId'] != _myId) {
        throw Exception('اجازه ردکردن این تماس را ندارید');
      }

      if (data['status'] == 'ringing') {
        await call.update({
          'status': 'rejected',
          'endedAt': FieldValue.serverTimestamp(),
        });
      }
    } finally {
      await dispose();
    }
  }

  Future<void> endCall() async {
    final callId = _currentCallId;

    try {
      if (callId != null) {
        final call = _callRef(callId);

        final snapshot = await call.get();

        if (snapshot.exists) {
          final data = snapshot.data();

          if (data != null &&
              (data['callerId'] == _myId ||
                  data['calleeId'] == _myId)) {
            if (data['status'] == 'ringing' ||
                data['status'] == 'accepted') {
              await call.update({
                'status': 'ended',
                'endedAt': FieldValue.serverTimestamp(),
              });
            }
          }
        }
      }
    } catch (_) {
      // حتی اگر شبکه قطع باشد، منابع محلی آزاد می‌شوند.
    } finally {
      await dispose();
    }
  }

  Future<void> dispose() async {
    if (_isDisposing) return;

    _isDisposing = true;

    try {
      await _callSubscription?.cancel();
      await _candidateSubscription?.cancel();

      _callSubscription = null;
      _candidateSubscription = null;

      _pendingCandidates.clear();

      final localStream = _localStream;
      final remoteStream = _remoteStream;
      final peerConnection = _peerConnection;

      _localStream = null;
      _remoteStream = null;
      _peerConnection = null;
      _currentCallId = null;

      _remoteDescriptionSet = false;
      _answerApplied = false;
      _processingAnswer = false;

      try {
        for (final track in localStream?.getTracks() ?? []) {
          track.stop();
        }
      } catch (_) {}

      try {
        await localStream?.dispose();
      } catch (_) {}

      try {
        await remoteStream?.dispose();
      } catch (_) {}

      try {
        await peerConnection?.close();
      } catch (_) {}
    } finally {
      _isDisposing = false;
    }
  }
}
