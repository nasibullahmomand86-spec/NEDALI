
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:video_player/video_player.dart';

import '../../../../core/theme/app_colors.dart';
import '../../data/services/chat_service.dart';
import '../../../media/data/services/cloudinary_service.dart';
import '../../../media/data/services/media_download_service.dart';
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
  final TextEditingController _controller = TextEditingController();

  bool _sending = false;
  bool _downloading = false;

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

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('رسانه با موفقیت ارسال شد ❤️'),
          ),
        );
      }
    } catch (e) {
      _showError('آپلود یا ارسال رسانه ناموفق بود: $e');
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

    final extension = format.isNotEmpty
        ? format.toLowerCase()
        : type == 'video'
            ? 'mp4'
            : 'jpg';

    final fileName =
        'nedali_${DateTime.now().millisecondsSinceEpoch}.$extension';

    setState(() => _downloading = true);

    try {
      await _downloadService.downloadMedia(
        url: url,
        fileName: fileName,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('فایل با موفقیت در گالری ذخیره شد ❤️'),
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
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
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
            style: const TextStyle(color: AppColors.text),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageMedia(Map<String, dynamic> data) {
    final type = data['type']?.toString() ?? '';
    final url = data['mediaUrl']?.toString() ?? '';

    if (url.isEmpty) return const SizedBox.shrink();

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
              child: Center(child: CircularProgressIndicator()),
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
        const SizedBox(height: 5),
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

        final members =
            data?['participantIds'] as List? ?? [];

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
                            if (type == 'image' || type == 'video')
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
                  onPressed: _sending ? null : _showMediaOptions,
                  icon: const Icon(
                    Icons.add_circle,
                    color: AppColors.raspberry,
                    size: 29,
                  ),
                ),
                Expanded(
                  child: TextField(
                    controller: _controller,
                    style: const TextStyle(color: AppColors.text),
                    decoration: InputDecoration(
                      hintText: 'پیام خود را بنویسید...',
                      filled: true,
                      fillColor: AppColors.background,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(25),
                      ),
                    ),
                    onSubmitted: (_) => _sendMessage(),
                  ),
                ),
                const SizedBox(width: 9),
                CircleAvatar(
                  backgroundColor: AppColors.cherry,
                  child: IconButton(
                    onPressed: _sending ? null : _sendMessage,
                    icon: const Icon(
                      Icons.send,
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
