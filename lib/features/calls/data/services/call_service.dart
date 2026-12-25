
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

  String? get currentCallId => _currentCallId;
  MediaStream? get localStream => _localStream;
  MediaStream? get remoteStream => _remoteStream;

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

    _peerConnection!.onIceCandidate = (candidate) async {
      if (candidate.candidate == null ||
          _currentCallId == null) {
        return;
      }

      final call = _callRef(_currentCallId!);

      final collection = call.collection(
        _isCaller
            ? 'callerCandidates'
            : 'calleeCandidates',
      );

      await collection.add(candidate.toMap());
    };

    _peerConnection!.onTrack = (event) {
      if (event.streams.isNotEmpty) {
        _remoteStream = event.streams.first;
      }
    };

    _localStream = await navigator.mediaDevices.getUserMedia({
      'audio': true,
      'video': video
          ? {
              'facingMode': 'user',
            }
          : false,
    });

    for (final track in _localStream!.getTracks()) {
      await _peerConnection!.addTrack(
        track,
        _localStream!,
      );
    }
  }

  bool _isCaller = false;

  Future<String> startCall({
    required String receiverId,
    required bool video,
  }) async {
    if (receiverId == _myId) {
      throw Exception('نمی‌توانید به خودتان زنگ بزنید');
    }

    _isCaller = true;

    await _createPeerConnection(video: video);

    final call = _firestore.collection('calls').doc();

    _currentCallId = call.id;

    final offer = await _peerConnection!.createOffer();

    await _peerConnection!.setLocalDescription(offer);

    await call.set({
      'callerId': _myId,
      'calleeId': receiverId,
      'type': video ? 'video' : 'audio',
      'status': 'ringing',
      'offer': offer.toMap(),
      'answer': null,
      'createdAt': FieldValue.serverTimestamp(),
    });

    _listenForAnswer(call.id);
    _listenForRemoteCandidates(
      call.id,
      'calleeCandidates',
    );

    return call.id;
  }

  void _listenForAnswer(String callId) {
    _callRef(callId).snapshots().listen((snapshot) async {
      if (!snapshot.exists) return;

      final data = snapshot.data();

      if (data == null) return;

      final answer = data['answer'];

      if (answer != null &&
          _peerConnection != null) {
        final description = await _peerConnection!
            .getRemoteDescription();

        if (description == null) {
          await _peerConnection!.setRemoteDescription(
            RTCSessionDescription(
              answer['sdp'],
              answer['type'],
            ),
          );
        }
      }
    });
  }

  Future<void> acceptCall(String callId) async {
    _isCaller = false;
    _currentCallId = callId;

    final call = _callRef(callId);
    final snapshot = await call.get();

    if (!snapshot.exists) {
      throw Exception('تماس پیدا نشد');
    }

    final data = snapshot.data()!;

    if (data['calleeId'] != _myId ||
        data['status'] != 'ringing') {
      throw Exception('این تماس قابل پاسخ‌دادن نیست');
    }

    final video = data['type'] == 'video';

    await _createPeerConnection(video: video);

    final offer = data['offer'];

    await _peerConnection!.setRemoteDescription(
      RTCSessionDescription(
        offer['sdp'],
        offer['type'],
      ),
    );

    _listenForRemoteCandidates(
      callId,
      'callerCandidates',
    );

    final answer = await _peerConnection!.createAnswer();

    await _peerConnection!.setLocalDescription(answer);

    await call.update({
      'answer': answer.toMap(),
      'status': 'accepted',
      'acceptedAt': FieldValue.serverTimestamp(),
    });
  }

  void _listenForRemoteCandidates(
    String callId,
    String collectionName,
  ) {
    _callRef(callId)
        .collection(collectionName)
        .snapshots()
        .listen((snapshot) async {
      for (final change in snapshot.docChanges) {
        if (change.type != DocumentChangeType.added) {
          continue;
        }

        final data = change.doc.data();

        if (data == null || _peerConnection == null) {
          continue;
        }

        await _peerConnection!.addCandidate(
          RTCIceCandidate(
            data['candidate'],
            data['sdpMid'],
            data['sdpMLineIndex'],
          ),
        );
      }
    });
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
    final snapshot = await call.get();

    if (!snapshot.exists) return;

    final data = snapshot.data()!;

    if (data['callerId'] != _myId &&
        data['calleeId'] != _myId) {
      throw Exception('اجازه ردکردن این تماس را ندارید');
    }

    await call.update({
      'status': 'rejected',
      'endedAt': FieldValue.serverTimestamp(),
    });

    await dispose();
  }

  Future<void> endCall() async {
    final callId = _currentCallId;

    if (callId != null) {
      await _callRef(callId).update({
        'status': 'ended',
        'endedAt': FieldValue.serverTimestamp(),
      });
    }

    await dispose();
  }

  Future<void> dispose() async {
    await _localStream?.dispose();
    await _remoteStream?.dispose();
    await _peerConnection?.close();

    _localStream = null;
    _remoteStream = null;
    _peerConnection = null;
    _currentCallId = null;
  }
}
