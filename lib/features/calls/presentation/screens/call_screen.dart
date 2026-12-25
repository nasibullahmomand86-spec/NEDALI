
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

  String _status = 'در حال اتصال...';

  @override
  void initState() {
    super.initState();
    _initializeCall();
  }

  Future<void> _initializeCall() async {
    try {
      await _localRenderer.initialize();
      await _remoteRenderer.initialize();

      if (widget.incoming) {
        await _callService.acceptCall(widget.callId!);
      } else {
        await _callService.startCall(
          receiverId: widget.receiverId,
          video: widget.videoCall,
        );
      }

      if (!mounted) return;

      _localRenderer.srcObject = _callService.localStream;

      _callService.remoteStream?.getTracks();

      setState(() {
        _initialized = true;
        _connecting = false;
        _status = 'در انتظار اتصال طرف مقابل...';
      });

      _monitorRemoteStream();
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _connecting = false;
        _status = 'اتصال ناموفق بود';
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('خطا در تماس: $e')),
      );
    }
  }

  void _monitorRemoteStream() async {
    while (mounted && !_ending) {
      final stream = _callService.remoteStream;

      if (stream != null &&
          _remoteRenderer.srcObject != stream) {
        _remoteRenderer.srcObject = stream;

        if (mounted) {
          setState(() {
            _status = 'متصل';
          });
        }

        return;
      }

      await Future.delayed(
        const Duration(milliseconds: 500),
      );
    }
  }

  Future<void> _toggleMute() async {
    final stream = _callService.localStream;

    if (stream == null) return;

    for (final track in stream.getAudioTracks()) {
      track.enabled = _muted;
    }

    setState(() {
      _muted = !_muted;
    });
  }

  Future<void> _toggleCamera() async {
    final stream = _callService.localStream;

    if (stream == null) return;

    for (final track in stream.getVideoTracks()) {
      track.enabled = !_cameraEnabled;
    }

    setState(() {
      _cameraEnabled = !_cameraEnabled;
    });
  }

  Future<void> _switchCamera() async {
    final stream = _callService.localStream;

    if (stream == null) return;

    final tracks = stream.getVideoTracks();

    if (tracks.isEmpty) return;

    await Helper.switchCamera(tracks.first);

    setState(() {
      _frontCamera = !_frontCamera;
    });
  }

  Future<void> _toggleSpeaker() async {
    await Helper.setSpeakerphoneOn(!_speaker);

    setState(() {
      _speaker = !_speaker;
    });
  }

  Future<void> _endCall() async {
    if (_ending) return;

    _ending = true;

    try {
      await _callService.endCall();
    } catch (_) {}

    if (!mounted) return;

    Navigator.of(context).pop();
  }

  @override
  void dispose() {
    _ending = true;

    _localRenderer.srcObject = null;
    _remoteRenderer.srcObject = null;

    _localRenderer.dispose();
    _remoteRenderer.dispose();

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

  @override
  Widget build(BuildContext context) {
    final isVideo = widget.videoCall;

    return Scaffold(
      backgroundColor: const Color(0xFF230B27),
      body: SafeArea(
        child: Stack(
          children: [
            if (isVideo && _initialized)
              Positioned.fill(
                child: RTCVideoView(
                  _remoteRenderer,
                  objectFit:
                      RTCVideoViewObjectFit
                          .RTCVideoViewObjectFitCover,
                ),
              )
            else
              Positioned.fill(
                child: Container(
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
                ),
              ),

            if (isVideo &&
                !_connecting &&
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
              child: Column(
                children: [
                  if (!isVideo || _connecting)
                    CircleAvatar(
                      radius: 54,
                      backgroundColor:
                          const Color(0xFF7926C9),
                      backgroundImage:
                          widget.receiverPhoto != null
                              ? NetworkImage(
                                  widget.receiverPhoto!,
                                )
                              : null,
                      child: widget.receiverPhoto == null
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
              ),
            ),

            Positioned(
              left: 0,
              right: 0,
              bottom: 30,
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment:
                        MainAxisAlignment.spaceEvenly,
                    children: [
                      _roundButton(
                        icon: _muted
                            ? Icons.mic_off
                            : Icons.mic,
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
                      if (isVideo)
                        _roundButton(
                          icon: _cameraEnabled
                              ? Icons.videocam
                              : Icons.videocam_off,
                          label: 'دوربین',
                          active: !_cameraEnabled,
                          onTap: _toggleCamera,
                        ),
                      if (isVideo)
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
              ),
            ),
          ],
        ),
      ),
    );
  }
}
