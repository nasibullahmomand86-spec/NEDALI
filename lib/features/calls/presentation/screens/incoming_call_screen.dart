
import 'package:flutter/material.dart';

import '../../data/services/call_service.dart';
import 'call_screen.dart';

class IncomingCallScreen extends StatefulWidget {
  final String callId;
  final String callerId;
  final String callerName;
  final String? callerPhoto;
  final bool videoCall;

  const IncomingCallScreen({
    super.key,
    required this.callId,
    required this.callerId,
    required this.callerName,
    this.callerPhoto,
    this.videoCall = false,
  });

  @override
  State<IncomingCallScreen> createState() =>
      _IncomingCallScreenState();
}

class _IncomingCallScreenState
    extends State<IncomingCallScreen> {
  bool _processing = false;

  static const Color cherry = Color(0xFFE51D65);
  static const Color background = Color(0xFF230B27);

  Future<void> _rejectCall() async {
    if (_processing) return;

    setState(() {
      _processing = true;
    });

    try {
      await CallService().rejectCall(widget.callId);

      if (!mounted) return;

      Navigator.of(context).pop(false);
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _processing = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('رد تماس انجام نشد. دوباره تلاش کنید.'),
          backgroundColor: cherry,
        ),
      );
    }
  }

  void _acceptCall() {
    if (_processing) return;

    setState(() {
      _processing = true;
    });

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => CallScreen(
          receiverId: widget.callerId,
          receiverName: widget.callerName,
          receiverPhoto: widget.callerPhoto,
          videoCall: widget.videoCall,
          incoming: true,
          callId: widget.callId,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Color(0xFF542044),
              Color(0xFF230B27),
              Color(0xFF160819),
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                'NEDALI',
                style: TextStyle(
                  color: Color(0xFFFF80B5),
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 5,
                ),
              ),
              const SizedBox(height: 55),
              CircleAvatar(
                radius: 66,
                backgroundColor: const Color(0xFF7926C9),
                backgroundImage:
                    widget.callerPhoto != null &&
                            widget.callerPhoto!.isNotEmpty
                        ? NetworkImage(widget.callerPhoto!)
                        : null,
                child: widget.callerPhoto == null ||
                        widget.callerPhoto!.isEmpty
                    ? const Icon(
                        Icons.person,
                        color: Colors.white,
                        size: 65,
                      )
                    : null,
              ),
              const SizedBox(height: 25),
              Text(
                widget.callerName,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 27,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                widget.videoCall
                    ? 'تماس تصویری ورودی'
                    : 'تماس صوتی ورودی',
                style: const TextStyle(
                  color: Color(0xFFFF80B5),
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 85),
              if (_processing)
                const Column(
                  children: [
                    CircularProgressIndicator(
                      color: Color(0xFFFF80B5),
                    ),
                    SizedBox(height: 15),
                    Text(
                      'لطفاً منتظر بمانید...',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                      ),
                    ),
                  ],
                )
              else
                Row(
                  mainAxisAlignment:
                      MainAxisAlignment.spaceEvenly,
                  children: [
                    _CallAction(
                      icon: Icons.call_end,
                      label: 'رد تماس',
                      color: const Color(0xFFE53950),
                      onTap: _rejectCall,
                    ),
                    _CallAction(
                      icon: Icons.call,
                      label: 'پاسخ',
                      color: const Color(0xFF22B573),
                      onTap: _acceptCall,
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CallAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _CallAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(40),
          child: Container(
            width: 70,
            height: 70,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              color: Colors.white,
              size: 32,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
          ),
        ),
      ],
    );
  }
}
