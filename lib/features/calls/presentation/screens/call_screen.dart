
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

import '../../data/services/call_service.dart';

class CallScreen extends StatefulWidget {
  final String receiverId;
  final String receiverName;
  final String? receiverPhoto;
  final bool videoCall;
  final bool incoming;
  final String? callId;

  const CallScreen({
    super.key,
    required this.receiverId,
    required this.receiverName,
    this.receiverPhoto,
    this.videoCall = false,
    this.incoming = false,
    this.callId,
  });

  @override
  State<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends State<CallScreen> {
  final CallService _callService = CallService();

  final RTCVideoRenderer _localRenderer =
      RTCVideoRenderer();

  final RTCVideoRenderer _remoteRenderer =
      RTCVideoRenderer();

  bool _initialized = false;
  bool _connecting = true;
  bool _muted = false;
  bool _speaker = true;
  bool _cameraEnabled = true;
  bool _frontCamera = true;
  bool _ending = false;
  bool _isVideo = false;
  bool _connected = false;

  String _status = 'در حال اتصال...';

  Timer? _durationTimer;
  int _callSeconds = 0;

  @override
  void initState() {
    super.initState();
    _isVideo = widget.videoCall;
    _initializeCall();
  }

  Future<void> _initializeCall() async {
    try {
      await _localRenderer.initialize();
      await _remoteRenderer.initialize();

      if (widget.incoming) {
        final callId = widget.callId;

        if (callId == null || callId.isEmpty) {
          throw Exception('شناسه تماس موجود نیست');
        }

        final snapshot = await FirebaseFirestore.instance
            .collection('calls')
            .doc(callId)
            .get();

        if (!snapshot.exists) {
          throw Exception('تماس پیدا نشد');
        }

        final data = snapshot.data();

        if (data == null) {
          throw Exception('اطلاعات تماس موجود نیست');
        }

        _isVideo = data['type'] == 'video';

        await _callService.acceptCall(callId);
      } else {
        await _callService.startCall(
          receiverId: widget.receiverId,
          video: _isVideo,
        );
      }

      if (!mounted || _ending) return;

      _localRenderer.srcObject =
          _callService.localStream;

      setState(() {
        _initialized = true;
        _connecting = false;
        _status = 'در انتظار اتصال طرف مقابل...';
      });

      _monitorRemoteStream();
    } catch (e) {
      await _callService.dispose();

      if (!mounted) return;

      setState(() {
        _connecting = false;
        _status = 'اتصال ناموفق بود';
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('خطا در تماس: $e'),
          backgroundColor: const Color(0xFFE51D65),
        ),
      );
    }
  }

  Future<void> _monitorRemoteStream() async {
    while (mounted && !_ending) {
      final stream = _callService.remoteStream;

      if (stream != null &&
          stream.getTracks().isNotEmpty &&
          _remoteRenderer.srcObject != stream) {
        _remoteRenderer.srcObject = stream;

        if (mounted && !_ending) {
          _onCallConnected();
        }

        return;
      }

      await Future.delayed(
        const Duration(milliseconds: 400),
      );
    }
  }

  void _onCallConnected() {
    if (_connected || !mounted) return;

    _connected = true;

    setState(() {
      _status = 'متصل';
    });

    _startDurationTimer();
  }

  void _startDurationTimer() {
    _durationTimer?.cancel();

    _durationTimer = Timer.periodic(
      const Duration(seconds: 1),
      (_) {
        if (!mounted || _ending) return;

        setState(() {
          _callSeconds++;
        });
      },
    );
  }

  String _formattedDuration() {
    final hours = _callSeconds ~/ 3600;
    final minutes = (_callSeconds % 3600) ~/ 60;
    final seconds = _callSeconds % 60;

    final mm = minutes.toString().padLeft(2, '0');
    final ss = seconds.toString().padLeft(2, '0');

    if (hours > 0) {
      final hh = hours.toString().padLeft(2, '0');
      return '$hh:$mm:$ss';
    }

    return '$mm:$ss';
  }

  Future<void> _toggleMute() async {
    if (_ending) return;

    final stream = _callService.localStream;

    if (stream == null) return;

    final newMuted = !_muted;

    for (final track in stream.getAudioTracks()) {
      track.enabled = !newMuted;
    }

    if (!mounted) return;

    setState(() {
      _muted = newMuted;
    });
  }

  Future<void> _toggleCamera() async {
    if (_ending || !_isVideo) return;

    final stream = _callService.localStream;

    if (stream == null) return;

    final newEnabled = !_cameraEnabled;

    for (final track in stream.getVideoTracks()) {
      track.enabled = newEnabled;
    }

    if (!mounted) return;

    setState(() {
      _cameraEnabled = newEnabled;
    });
  }

  Future<void> _switchCamera() async {
    if (_ending || !_isVideo) return;

    final stream = _callService.localStream;

    if (stream == null) return;

    final tracks = stream.getVideoTracks();

    if (tracks.isEmpty) return;

    try {
      await Helper.switchCamera(tracks.first);

      if (!mounted) return;

      setState(() {
        _frontCamera = !_frontCamera;
      });
    } catch (e) {
      _showMessage('تعویض دوربین انجام نشد');
    }
  }

  Future<void> _toggleSpeaker() async {
    if (_ending) return;

    try {
      final newSpeaker = !_speaker;

      await Helper.setSpeakerphoneOn(newSpeaker);

      if (!mounted) return;

      setState(() {
        _speaker = newSpeaker;
      });
    } catch (e) {
      _showMessage('تغییر بلندگو انجام نشد');
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: const Color(0xFF542044),
      ),
    );
  }

  Future<void> _endCall() async {
    if (_ending) return;

    _ending = true;
    _durationTimer?.cancel();

    try {
      await _callService.endCall();
    } catch (_) {
      await _callService.dispose();
    }

    if (!mounted) return;

    Navigator.of(context).pop();
  }

  @override
  void dispose() {
    _ending = true;

    _durationTimer?.cancel();

    _localRenderer.srcObject = null;
    _remoteRenderer.srcObject = null;

    unawaited(_localRenderer.dispose());
    unawaited(_remoteRenderer.dispose());

    // اگر صفحه بدون زدن دکمه پایان تماس بسته شود،
    // منابع تماس نیز آزاد می‌شوند.
    unawaited(_callService.endCall());

    super.dispose();
  }

  Widget _roundButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool active = false,
    Color? color,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(40),
          child: Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color ??
                  (active
                      ? const Color(0xFFE51D65)
                      : const Color(0xFF542044)),
              border: Border.all(
                color: Colors.white24,
              ),
            ),
            child: Icon(
              icon,
              color: Colors.white,
              size: 25,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 11,
          ),
        ),
      ],
    );
  }

  Widget _buildBackground() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Color(0xFF351039),
            Color(0xFF230B27),
            Color(0xFF160819),
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
    );
  }

  Widget _buildRemoteVideo() {
    if (!_initialized || !_connected) {
      return _buildBackground();
    }

    return RTCVideoView(
      _remoteRenderer,
      objectFit:
          RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
    );
  }

  Widget _buildCallerInfo() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!_isVideo || _connecting)
          CircleAvatar(
            radius: 54,
            backgroundColor: const Color(0xFF7926C9),
            backgroundImage:
                widget.receiverPhoto != null &&
                        widget.receiverPhoto!.isNotEmpty
                    ? NetworkImage(widget.receiverPhoto!)
                    : null,
            child: widget.receiverPhoto == null ||
                    widget.receiverPhoto!.isEmpty
                ? const Icon(
                    Icons.person,
                    size: 55,
                    color: Colors.white,
                  )
                : null,
          ),
        const SizedBox(height: 18),
        Text(
          widget.receiverName,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 23,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          _connecting
              ? 'در حال برقراری تماس'
              : _connected
                  ? _formattedDuration()
                  : _status,
          style: const TextStyle(
            color: Color(0xFFFF80B5),
            fontSize: 14,
          ),
        ),
        if (_connecting)
          const Padding(
            padding: EdgeInsets.only(top: 15),
            child: SizedBox(
              width: 23,
              height: 23,
              child: CircularProgressIndicator(
                color: Color(0xFFFF3F91),
                strokeWidth: 2,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildControls() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _roundButton(
              icon: _muted ? Icons.mic_off : Icons.mic,
              label: 'میکروفون',
              active: _muted,
              onTap: _toggleMute,
            ),
            _roundButton(
              icon: _speaker
                  ? Icons.volume_up
                  : Icons.volume_down,
              label: 'بلندگو',
              active: _speaker,
              onTap: _toggleSpeaker,
            ),
            if (_isVideo)
              _roundButton(
                icon: _cameraEnabled
                    ? Icons.videocam
                    : Icons.videocam_off,
                label: 'دوربین',
                active: !_cameraEnabled,
                onTap: _toggleCamera,
              ),
            if (_isVideo)
              _roundButton(
                icon: Icons.cameraswitch,
                label: 'تعویض دوربین',
                onTap: _switchCamera,
              ),
          ],
        ),
        const SizedBox(height: 35),
        InkWell(
          onTap: _endCall,
          borderRadius: BorderRadius.circular(40),
          child: Container(
            width: 68,
            height: 68,
            decoration: const BoxDecoration(
              color: Color(0xFFE51D65),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.call_end,
              color: Colors.white,
              size: 32,
            ),
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'پایان تماس',
          style: TextStyle(
            color: Colors.white,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF230B27),
      body: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(
              child: _isVideo
                  ? _buildRemoteVideo()
                  : _buildBackground(),
            ),

            if (_isVideo &&
                _initialized &&
                _cameraEnabled)
              Positioned(
                top: 18,
                right: 16,
                child: Container(
                  width: 110,
                  height: 155,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: Colors.white54,
                      width: 1.5,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: RTCVideoView(
                    _localRenderer,
                    mirror: _frontCamera,
                    objectFit:
                        RTCVideoViewObjectFit
                            .RTCVideoViewObjectFitCover,
                  ),
                ),
              ),

            Positioned(
              top: 24,
              left: 0,
              right: 0,
              child: _buildCallerInfo(),
            ),

            Positioned(
              left: 0,
              right: 0,
              bottom: 30,
              child: _buildControls(),
            ),
          ],
        ),
      ),
    );
  }
}
