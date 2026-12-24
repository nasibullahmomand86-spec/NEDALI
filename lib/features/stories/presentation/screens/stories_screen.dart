
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:video_player/video_player.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../media/data/services/cloudinary_service.dart';

class StoriesScreen extends StatefulWidget {
  const StoriesScreen({super.key});

  @override
  State<StoriesScreen> createState() => _StoriesScreenState();
}

class _StoriesScreenState extends State<StoriesScreen> {
  final CloudinaryService _cloudinary = CloudinaryService();
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  bool _uploading = false;

  Future<void> _addStory({required bool video}) async {
    if (_uploading) return;

    setState(() => _uploading = true);

    try {
      final media = video
          ? await _cloudinary.uploadVideo()
          : await _cloudinary.uploadImage();

      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        throw Exception('ابتدا وارد حساب خود شوید');
      }

      await _db.collection('stories').add({
        'userId': user.uid,
        'mediaUrl': media['url'],
        'publicId': media['publicId'],
        'type': video ? 'video' : 'image',
        'format': media['format'],
        'createdAt': FieldValue.serverTimestamp(),
        'expiresAt': Timestamp.fromDate(
          DateTime.now().add(const Duration(hours: 24)),
        ),
      });

      _message('استوری با موفقیت منتشر شد ❤️');
    } catch (e) {
      _message('انتشار استوری ناموفق بود: $e');
    } finally {
      if (mounted) {
        setState(() => _uploading = false);
      }
    }
  }

  void _message(String text) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  void _showUploadOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _option(Icons.photo, 'استوری عکس', () {
                Navigator.pop(context);
                _addStory(video: false);
              }),
              _option(Icons.video_library, 'استوری ویدیو', () {
                Navigator.pop(context);
                _addStory(video: true);
              }),
            ],
          ),
        ),
      ),
    );
  }

  Widget _option(
    IconData icon,
    String title,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: AppColors.cherry,
            child: Icon(icon, color: Colors.white, size: 27),
          ),
          const SizedBox(height: 9),
          Text(
            title,
            style: const TextStyle(color: AppColors.text),
          ),
        ],
      ),
    );
  }

  void _openStory(Map<String, dynamic> data) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => StoryViewer(data: data),
      ),
    );
  }

  Widget _storyCard(Map<String, dynamic> data) {
    final type = data['type']?.toString() ?? '';
    final url = data['mediaUrl']?.toString() ?? '';
    final isMine =
        data['userId'] == FirebaseAuth.instance.currentUser?.uid;

    return GestureDetector(
      onTap: () => _openStory(data),
      child: SizedBox(
        width: 100,
        child: Column(
          children: [
            Container(
              width: 84,
              height: 84,
              padding: const EdgeInsets.all(3),
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [
                    AppColors.cherry,
                    AppColors.violet,
                  ],
                ),
              ),
              child: CircleAvatar(
                backgroundColor: AppColors.surface,
                backgroundImage: type == 'image' && url.isNotEmpty
                    ? NetworkImage(url)
                    : null,
                child: type == 'video'
                    ? const Icon(
                        Icons.play_circle_fill,
                        color: AppColors.raspberry,
                        size: 38,
                      )
                    : null,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              isMine ? 'استوری من' : 'کاربر NEDALI',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.text,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'استوری‌های NEDALI',
          style: TextStyle(
            color: AppColors.text,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  AppColors.cherryDark,
                  AppColors.royalPurple,
                ],
              ),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                const CircleAvatar(
                  radius: 30,
                  backgroundColor: AppColors.surface,
                  child: Icon(
                    Icons.add_a_photo_outlined,
                    color: AppColors.raspberry,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 15),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'لحظه‌هایت را شریک بساز',
                        style: TextStyle(
                          color: AppColors.text,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 5),
                      Text(
                        'یک استوری تازه بساز',
                        style: TextStyle(
                          color: AppColors.secondaryText,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: _uploading ? null : _showUploadOptions,
                  icon: const Icon(
                    Icons.add_circle,
                    color: Colors.white,
                    size: 32,
                  ),
                ),
              ],
            ),
          ),
          if (_uploading) ...[
            const SizedBox(height: 15),
            const LinearProgressIndicator(
              color: AppColors.raspberry,
            ),
            const SizedBox(height: 8),
            const Text(
              'در حال آپلود استوری...',
              style: TextStyle(color: AppColors.secondaryText),
            ),
          ],
          const SizedBox(height: 25),
          const Text(
            'استوری‌های دوستان',
            style: TextStyle(
              color: AppColors.text,
              fontSize: 19,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 18),
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _db
                .collection('stories')
                .orderBy('createdAt', descending: true)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const Text(
                  'خطا در دریافت استوری‌ها',
                  style: TextStyle(color: AppColors.secondaryText),
                );
              }

              if (!snapshot.hasData) {
                return const Center(
                  child: CircularProgressIndicator(),
                );
              }

              final stories = snapshot.data!.docs.where((doc) {
                final expiry = doc.data()['expiresAt'];

                return expiry is Timestamp &&
                    expiry.toDate().isAfter(DateTime.now());
              }).toList();

              if (stories.isEmpty) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(35),
                    child: Column(
                      children: [
                        Icon(
                          Icons.auto_awesome,
                          size: 55,
                          color: AppColors.violet,
                        ),
                        SizedBox(height: 12),
                        Text(
                          'هنوز استوری‌ای وجود ندارد',
                          style: TextStyle(
                            color: AppColors.secondaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }

              return Wrap(
                spacing: 10,
                runSpacing: 15,
                children: stories.map((doc) {
                  return _storyCard(doc.data());
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}

class StoryViewer extends StatefulWidget {
  final Map<String, dynamic> data;

  const StoryViewer({
    super.key,
    required this.data,
  });

  @override
  State<StoryViewer> createState() => _StoryViewerState();
}

class _StoryViewerState extends State<StoryViewer> {
  VideoPlayerController? _controller;
  bool _loading = false;
  bool _failed = false;

  bool get _isVideo => widget.data['type'] == 'video';

  @override
  void initState() {
    super.initState();

    if (_isVideo) {
      _initializeVideo();
    }
  }

  Future<void> _initializeVideo() async {
    final url = widget.data['mediaUrl']?.toString() ?? '';

    if (url.isEmpty) {
      setState(() => _failed = true);
      return;
    }

    setState(() => _loading = true);

    final controller = VideoPlayerController.networkUrl(
      Uri.parse(url),
    );

    _controller = controller;

    try {
      await controller.initialize();

      if (!mounted) return;

      await controller.setLooping(true);
      await controller.play();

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

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final url = widget.data['mediaUrl']?.toString() ?? '';

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('استوری NEDALI'),
      ),
      body: Center(
        child: _failed
            ? const Text(
                'نمایش استوری ناموفق بود',
                style: TextStyle(color: Colors.white),
              )
            : _isVideo
                ? _buildVideo()
                : _buildImage(url),
      ),
    );
  }

  Widget _buildImage(String url) {
    return InteractiveViewer(
      child: Image.network(
        url,
        fit: BoxFit.contain,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;

          return const CircularProgressIndicator();
        },
        errorBuilder: (context, error, stack) {
          return const Text(
            'نمایش عکس ناموفق بود',
            style: TextStyle(color: Colors.white),
          );
        },
      ),
    );
  }

  Widget _buildVideo() {
    if (_loading || _controller == null) {
      return const CircularProgressIndicator();
    }

    final controller = _controller!;

    if (!controller.value.isInitialized) {
      return const CircularProgressIndicator();
    }

    return GestureDetector(
      onTap: () {
        setState(() {
          if (controller.value.isPlaying) {
            controller.pause();
          } else {
            controller.play();
          }
        });
      },
      child: Stack(
        alignment: Alignment.center,
        children: [
          AspectRatio(
            aspectRatio: controller.value.aspectRatio,
            child: VideoPlayer(controller),
          ),
          if (!controller.value.isPlaying)
            const Icon(
              Icons.play_circle_fill,
              color: Colors.white,
              size: 65,
            ),
        ],
      ),
    );
  }
}
