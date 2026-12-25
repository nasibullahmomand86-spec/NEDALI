
import 'package:flutter/material.dart';

import 'call_screen.dart';

class IncomingCallScreen extends StatelessWidget {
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
  Widget build(BuildContext context) {
    const cherry = Color(0xFFE51D65);
    const background = Color(0xFF230B27);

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
                backgroundImage: callerPhoto != null
                    ? NetworkImage(callerPhoto!)
                    : null,
                child: callerPhoto == null
                    ? const Icon(
                        Icons.person,
                        color: Colors.white,
                        size: 65,
                      )
                    : null,
              ),
              const SizedBox(height: 25),
              Text(
                callerName,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 27,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                videoCall
                    ? 'تماس تصویری ورودی'
                    : 'تماس صوتی ورودی',
                style: const TextStyle(
                  color: Color(0xFFFF80B5),
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 85),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _CallAction(
                    icon: Icons.call_end,
                    label: 'رد تماس',
                    color: const Color(0xFFE53950),
                    onTap: () {
                      Navigator.of(context).pop(false);
                    },
                  ),
                  _CallAction(
                    icon: Icons.call,
                    label: 'پاسخ',
                    color: const Color(0xFF22B573),
                    onTap: () {
                      Navigator.of(context).pushReplacement(
                        MaterialPageRoute(
                          builder: (_) => CallScreen(
                            receiverId: callerId,
                            receiverName: callerName,
                            receiverPhoto: callerPhoto,
                            videoCall: videoCall,
                            incoming: true,
                            callId: callId,
                          ),
                        ),
                      );
                    },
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
