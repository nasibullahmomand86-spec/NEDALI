
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:video_player/video_player.dart';
import 'package:just_audio/just_audio.dart';

import '../../../../core/theme/app_colors.dart';
import '../../data/services/chat_service.dart';
import '../../data/services/voice_record_service.dart';
import '../../../media/data/services/cloudinary_service.dart';
import '../../../media/data/services/media_download_service.dart';
import '../../../calls/presentation/screens/call_screen.dart';
import 'group_info_screen.dart';

class ChatScreen extends StatefulWidget {
  final String conversationId;
  final String title;

  const ChatScreen({
    super.key,
    required this.conversationId,
    this.title = 'گفتگو',
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final ChatService _chatService = ChatService();
  final CloudinaryService _cloudinaryService = CloudinaryService();
  final MediaDownloadService _downloadService = MediaDownloadService();
  final VoiceRecordService _voiceRecordService = VoiceRecordService();

  final TextEditingController _controller = TextEditingController();

  bool _sending = false;
  bool _downloading = false;
  bool _recording = false;
  bool _startingCall = false;

  Future<void> _startCall({required bool video}) async {
    if (_startingCall) return;

    setState(() => _startingCall = true);

    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('conversations')
          .doc(widget.conversationId)
          .get();

      if (!snapshot.exists) {
        throw Exception('گفتگو پیدا نشد');
      }

      final data = snapshot.data()!;

      if (data['type'] == 'group') {
        throw Exception('تماس گروهی هنوز آماده نشده است');
      }

      final participants = List<String>.from(
        data['participantIds'] ?? [],
      );

      final myId = FirebaseAuth.instance.currentUser?.uid;

      if (myId == null) {
        throw Exception('ابتدا وارد حساب خود شوید');
      }

      final otherUsers = participants
          .where((id) => id != myId)
          .toList();

      if (otherUsers.length != 1) {
        throw Exception('مخاطب تماس پیدا نشد');
      }

      final receiverId = otherUsers.first;

      if (!mounted) return;

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => CallScreen(
            receiverId: receiverId,
            receiverName: widget.title,
            videoCall: video,
          ),
        ),
      );
    } catch (e) {
      _showError('شروع تماس ناموفق بود: $e');
    } finally {
      if (mounted) {
        setState(() => _startingCall = false);
      }
    }
  }

  Future<void> _sendMessage() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _sending) return;

    setState(() => _sending = true);
    _controller.clear();

    try {
      await _chatService.sendMessage(
        conversationId: widget.conversationId,
        text: text,
      );
    } catch (e) {
      _controller.text = text;
      _showError('ارسال پیام ناموفق بود');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _uploadMedia({required bool video}) async {
    if (_sending) return;

    setState(() => _sending = true);

    try {
      final media = video
          ? await _cloudinaryService.uploadVideo()
          : await _cloudinaryService.uploadImage();

      await _chatService.sendMediaMessage(
        conversationId: widget.conversationId,
        media: media,
      );
    } catch (e) {
      _showError('آپلود یا ارسال رسانه ناموفق بود: $e');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _uploadFile() async {
    if (_sending) return;

    setState(() => _sending = true);

    try {
      final file = await _cloudinaryService.uploadFile();

      await _chatService.sendFileMessage(
        conversationId: widget.conversationId,
        file: file,
      );
    } catch (e) {
      _showError('آپلود یا ارسال فایل ناموفق بود: $e');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _startVoiceRecording() async {
    if (_sending || _recording) return;

    try {
      await _voiceRecordService.startRecording();

      if (mounted) {
        setState(() => _recording = true);
      }
    } catch (e) {
      _showError('شروع ضبط صدا ناموفق بود: $e');
    }
  }

  Future<void> _stopAndSendVoice() async {
    if (!_recording || _sending) return;

    setState(() {
      _recording = false;
      _sending = true;
    });

    try {
      final path = await _voiceRecordService.stopRecording();

      if (path == null || !await File(path).exists()) {
        throw Exception('فایل ضبط‌شده پیدا نشد');
      }

      final audio = await _cloudinaryService.uploadAudio(path);

      await _chatService.sendVoiceMessage(
        conversationId: widget.conversationId,
        audio: audio,
      );

      try {
        await File(path).delete();
      } catch (_) {}
    } catch (e) {
      _showError('ارسال پیام صوتی ناموفق بود: $e');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _downloadMedia(Map<String, dynamic> data) async {
    if (_downloading) return;

    final url = data['mediaUrl']?.toString() ?? '';
    final type = data['type']?.toString() ?? '';
    final format = data['format']?.toString() ?? '';

    if (url.isEmpty) {
      _showError('آدرس فایل پیدا نشد');
      return;
    }

    String fileName;

    if (type == 'file') {
      fileName = data['fileName']?.toString() ?? 'nedali_file';

      if (!fileName.contains('.') && format.isNotEmpty) {
        fileName = '$fileName.$format';
      }
    } else {
      final extension = format.isNotEmpty
          ? format.toLowerCase()
          : type == 'video'
              ? 'mp4'
              : type == 'voice'
                  ? 'm4a'
                  : 'jpg';

      fileName =
          'nedali_${DateTime.now().millisecondsSinceEpoch}.$extension';
    }

    setState(() => _downloading = true);

    try {
      await _downloadService.downloadMedia(
        url: url,
        fileName: fileName,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('فایل ذخیره شد'),
          ),
        );
      }
    } catch (e) {
      _showError('ذخیره فایل ناموفق بود: $e');
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  void _showError(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void _showMediaOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Wrap(
            alignment: WrapAlignment.spaceAround,
            spacing: 24,
            runSpacing: 20,
            children: [
              _mediaOption(
                icon: Icons.photo,
                title: 'ارسال عکس',
                onTap: () {
                  Navigator.pop(context);
                  _uploadMedia(video: false);
                },
              ),
              _mediaOption(
                icon: Icons.video_library,
                title: 'ارسال ویدیو',
                onTap: () {
                  Navigator.pop(context);
                  _uploadMedia(video: true);
                },
              ),
              _mediaOption(
                icon: Icons.attach_file,
                title: 'ارسال فایل',
                onTap: () {
                  Navigator.pop(context);
                  _uploadFile();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _mediaOption({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: SizedBox(
        width: 85,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 27,
              backgroundColor: AppColors.cherry,
              child: Icon(icon, color: Colors.white),
            ),
            const SizedBox(height: 8),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.text),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFileMessage(Map<String, dynamic> data) {
    final fileName = data['fileName']?.toString() ?? 'فایل';
    final bytes = data['bytes'];
    final sizeText = bytes is num
        ? '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB'
        : 'فایل پیوست';

    return Container(
      width: 240,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.background.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.insert_drive_file_rounded,
            color: AppColors.pink,
            size: 35,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  fileName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  sizeText,
                  style: const TextStyle(
                    color: AppColors.secondaryText,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'دانلود فایل',
            onPressed: _downloading
                ? null
                : () => _downloadMedia(data),
            icon: const Icon(
              Icons.download_rounded,
              color: AppColors.raspberry,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageMedia(Map<String, dynamic> data) {
    final type = data['type']?.toString() ?? '';
    final url = data['mediaUrl']?.toString() ?? '';

    if (type == 'file') {
      return _buildFileMessage(data);
    }

    if (url.isEmpty) return const SizedBox.shrink();

    if (type == 'voice') {
      return VoiceMessagePlayer(url: url);
    }

    Widget mediaWidget;

    if (type == 'image') {
      mediaWidget = ClipRRect(
        borderRadius: BorderRadius.circular(13),
        child: Image.network(
          url,
          width: 240,
          fit: BoxFit.cover,
          loadingBuilder: (context, child, progress) {
            if (progress == null) return child;

            return const SizedBox(
              width: 240,
              height: 170,
              child: Center(
                child: CircularProgressIndicator(),
              ),
            );
          },
          errorBuilder: (context, error, stackTrace) {
            return const Text(
              'نمایش عکس ناموفق بود',
              style: TextStyle(color: AppColors.text),
            );
          },
        ),
      );
    } else if (type == 'video') {
      mediaWidget = InlineVideoPlayer(url: url);
    } else {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        mediaWidget,
        TextButton.icon(
          onPressed: _downloading
              ? null
              : () => _downloadMedia(data),
          icon: const Icon(
            Icons.download_rounded,
            color: AppColors.pink,
          ),
          label: Text(
            _downloading ? 'در حال ذخیره...' : 'ذخیره در گالری',
            style: const TextStyle(color: AppColors.text),
          ),
        ),
      ],
    );
  }

  Widget _buildAppBar() {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('conversations')
          .doc(widget.conversationId)
          .snapshots(),
      builder: (context, snapshot) {
        final data = snapshot.data?.data();
        final isGroup = data?['type'] == 'group';

        final title = isGroup
            ? data?['name']?.toString() ?? 'گروه'
            : widget.title;

        final members = data?['participantIds'] as List? ?? [];

        return AppBar(
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title),
              if (isGroup)
                Text(
                  '${members.length} عضو',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.secondaryText,
                  ),
                ),
            ],
          ),
          actions: [
            if (!isGroup) ...[
              IconButton(
                tooltip: 'تماس صوتی',
                onPressed: _startingCall
                    ? null
                    : () => _startCall(video: false),
                icon: const Icon(
                  Icons.call,
                  color: AppColors.raspberry,
                ),
              ),
              IconButton(
                tooltip: 'تماس تصویری',
                onPressed: _startingCall
                    ? null
                    : () => _startCall(video: true),
                icon: const Icon(
                  Icons.videocam,
                  color: AppColors.raspberry,
                ),
              ),
            ],
            if (isGroup)
              IconButton(
                tooltip: 'اطلاعات گروه',
                icon: const Icon(
                  Icons.info_outline,
                  color: AppColors.raspberry,
                ),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => GroupInfoScreen(
                        groupId: widget.conversationId,
                      ),
                    ),
                  );
                },
              ),
          ],
        );
      },
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    _voiceRecordService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _buildAppBar(),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _chatService.getMessages(widget.conversationId),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(
                    child: Text(
                      'خطا در دریافت پیام‌ها',
                      style: TextStyle(
                        color: AppColors.secondaryText,
                      ),
                    ),
                  );
                }

                if (!snapshot.hasData) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                final messages = snapshot.data!.docs;

                if (messages.isEmpty) {
                  return const Center(
                    child: Text(
                      'گفتگوی خود را آغاز کنید 🍒',
                      style: TextStyle(
                        color: AppColors.secondaryText,
                      ),
                    ),
                  );
                }

                return ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.all(16),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final data = messages[index].data();

                    final isMe =
                        data['senderId'] == _chatService.currentUserId;

                    final type = data['type']?.toString() ?? 'text';
                    final timestamp = data['createdAt'];

                    final time = timestamp is Timestamp
                        ? TimeOfDay.fromDateTime(
                            timestamp.toDate(),
                          ).format(context)
                        : '';

                    return Align(
                      alignment: isMe
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        constraints: const BoxConstraints(
                          maxWidth: 280,
                        ),
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          gradient: isMe
                              ? const LinearGradient(
                                  colors: [
                                    AppColors.cherryDark,
                                    AppColors.royalPurple,
                                  ],
                                )
                              : null,
                          color: isMe ? null : AppColors.surface,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: AppColors.border,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            if (type == 'image' ||
                                type == 'video' ||
                                type == 'voice' ||
                                type == 'file')
                              _buildMessageMedia(data),
                            if (type == 'text')
                              Text(
                                data['text']?.toString() ?? '',
                                style: const TextStyle(
                                  color: AppColors.text,
                                  fontSize: 16,
                                ),
                              ),
                            const SizedBox(height: 5),
                            Text(
                              time,
                              style: const TextStyle(
                                color: AppColors.secondaryText,
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              border: Border(
                top: BorderSide(color: AppColors.border),
              ),
            ),
            child: Row(
              children: [
                IconButton(
                  onPressed: _sending || _recording
                      ? null
                      : _showMediaOptions,
                  icon: const Icon(
                    Icons.add_circle,
                    color: AppColors.raspberry,
                    size: 29,
                  ),
                ),
                Expanded(
                  child: _recording
                      ? const Text(
                          'در حال ضبط پیام صوتی...',
                          style: TextStyle(
                            color: AppColors.raspberry,
                          ),
                        )
                      : TextField(
                          controller: _controller,
                          style: const TextStyle(
                            color: AppColors.text,
                          ),
                          decoration: InputDecoration(
                            hintText: 'پیام خود را بنویسید...',
                            filled: true,
                            fillColor: AppColors.background,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(25),
                            ),
                          ),
                          onChanged: (_) => setState(() {}),
                          onSubmitted: (_) => _sendMessage(),
                        ),
                ),
                const SizedBox(width: 8),
                if (_controller.text.trim().isNotEmpty && !_recording)
                  CircleAvatar(
                    backgroundColor: AppColors.cherry,
                    child: IconButton(
                      onPressed: _sending ? null : _sendMessage,
                      icon: const Icon(
                        Icons.send,
                        color: Colors.white,
                      ),
                    ),
                  )
                else
                  CircleAvatar(
                    backgroundColor: _recording
                        ? AppColors.raspberry
                        : AppColors.cherry,
                    child: IconButton(
                      onPressed: _sending
                          ? null
                          : _recording
                              ? _stopAndSendVoice
                              : _startVoiceRecording,
                      icon: Icon(
                        _recording ? Icons.stop : Icons.mic,
                        color: Colors.white,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (_sending)
            const LinearProgressIndicator(
              color: AppColors.raspberry,
              backgroundColor: AppColors.surface,
            ),
        ],
      ),
    );
  }
}

class VoiceMessagePlayer extends StatefulWidget {
  final String url;

  const VoiceMessagePlayer({
    super.key,
    required this.url,
  });

  @override
  State<VoiceMessagePlayer> createState() =>
      _VoiceMessagePlayerState();
}

class _VoiceMessagePlayerState extends State<VoiceMessagePlayer> {
  late final AudioPlayer _player;
  bool _loading = true;
  bool _failed = false;

  @override
  void initState() {
    super.initState();

    _player = AudioPlayer();
    _loadAudio();
  }

  Future<void> _loadAudio() async {
    try {
      await _player.setUrl(widget.url);

      if (mounted) {
        setState(() => _loading = false);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _failed = true;
        });
      }
    }
  }

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds.remainder(60);

    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) {
      return const Text(
        'پخش پیام صوتی ممکن نیست',
        style: TextStyle(color: AppColors.text),
      );
    }

    if (_loading) {
      return const SizedBox(
        width: 220,
        height: 55,
        child: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return SizedBox(
      width: 230,
      child: Row(
        children: [
          StreamBuilder<PlayerState>(
            stream: _player.playerStateStream,
            builder: (context, snapshot) {
              final playing = snapshot.data?.playing ?? false;

              return IconButton(
                onPressed: () {
                  if (playing) {
                    _player.pause();
                  } else {
                    _player.play();
                  }
                },
                icon: Icon(
                  playing
                      ? Icons.pause_circle_filled
                      : Icons.play_circle_fill,
                  color: AppColors.raspberry,
                  size: 38,
                ),
              );
            },
          ),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                StreamBuilder<Duration>(
                  stream: _player.positionStream,
                  builder: (context, snapshot) {
                    final position =
                        snapshot.data ?? Duration.zero;

                    final duration =
                        _player.duration ?? Duration.zero;

                    final max = duration.inMilliseconds > 0
                        ? duration.inMilliseconds.toDouble()
                        : 1.0;

                    return Slider(
                      value: position.inMilliseconds
                          .toDouble()
                          .clamp(0.0, max),
                      max: max,
                      activeColor: AppColors.raspberry,
                      onChanged: (value) {
                        _player.seek(
                          Duration(milliseconds: value.toInt()),
                        );
                      },
                    );
                  },
                ),
                StreamBuilder<Duration>(
                  stream: _player.positionStream,
                  builder: (context, snapshot) {
                    return Align(
                      alignment: Alignment.centerRight,
                      child: Text(
                        _formatDuration(
                          snapshot.data ?? Duration.zero,
                        ),
                        style: const TextStyle(
                          color: AppColors.secondaryText,
                          fontSize: 10,
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class InlineVideoPlayer extends StatefulWidget {
  final String url;

  const InlineVideoPlayer({
    super.key,
    required this.url,
  });

  @override
  State<InlineVideoPlayer> createState() =>
      _InlineVideoPlayerState();
}

class _InlineVideoPlayerState extends State<InlineVideoPlayer> {
  late final VideoPlayerController _controller;
  bool _initialized = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();

    _controller = VideoPlayerController.networkUrl(
      Uri.parse(widget.url),
    );

    _initialize();
  }

  Future<void> _initialize() async {
    try {
      await _controller.initialize();

      if (mounted) {
        setState(() => _initialized = true);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _failed = true);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) {
      return const SizedBox(
        width: 240,
        height: 160,
        child: Center(
          child: Text(
            'پخش ویدیو ناموفق بود',
            style: TextStyle(color: AppColors.text),
          ),
        ),
      );
    }

    if (!_initialized) {
      return const SizedBox(
        width: 240,
        height: 160,
        child: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return SizedBox(
      width: 240,
      child: Column(
        children: [
          AspectRatio(
            aspectRatio: _controller.value.aspectRatio,
            child: VideoPlayer(_controller),
          ),
          IconButton(
            onPressed: () {
              setState(() {
                if (_controller.value.isPlaying) {
                  _controller.pause();
                } else {
                  _controller.play();
                }
              });
            },
            icon: Icon(
              _controller.value.isPlaying
                  ? Icons.pause_circle
                  : Icons.play_circle,
              color: Colors.white,
              size: 38,
            ),
          ),
        ],
      ),
    );
  }
}
