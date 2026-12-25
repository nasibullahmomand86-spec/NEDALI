
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ChatService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  String get currentUserId {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw Exception('ابتدا وارد حساب شو');
    return user.uid;
  }

  Future<void> sendMessage({
    required String conversationId,
    required String text,
  }) async {
    final message = text.trim();
    if (message.isEmpty) return;

    await _saveMessage(
      conversationId: conversationId,
      data: {
        'text': message,
        'type': 'text',
      },
      lastMessage: message,
    );
  }

  Future<void> sendMediaMessage({
    required String conversationId,
    required Map<String, dynamic> media,
  }) async {
    final type = media['resourceType'] == 'video'
        ? 'video'
        : 'image';

    final url = media['url'];

    if (url == null || url.toString().isEmpty) {
      throw Exception('آدرس رسانه معتبر نیست');
    }

    await _saveMessage(
      conversationId: conversationId,
      data: {
        'text': '',
        'type': type,
        'mediaUrl': url,
        'publicId': media['publicId'],
        'format': media['format'],
        'bytes': media['bytes'],
        'width': media['width'],
        'height': media['height'],
      },
      lastMessage: type == 'video' ? '🎥 ویدیو' : '📷 عکس',
    );
  }

  Future<void> sendVoiceMessage({
    required String conversationId,
    required Map<String, dynamic> audio,
  }) async {
    final url = audio['url'];

    if (url == null || url.toString().isEmpty) {
      throw Exception('آدرس پیام صوتی معتبر نیست');
    }

    await _saveMessage(
      conversationId: conversationId,
      data: {
        'text': '',
        'type': 'voice',
        'mediaUrl': url,
        'publicId': audio['publicId'],
        'format': audio['format'],
        'bytes': audio['bytes'],
      },
      lastMessage: '🎤 پیام صوتی',
    );
  }

  Future<void> sendFileMessage({
    required String conversationId,
    required Map<String, dynamic> file,
  }) async {
    final url = file['url'];

    if (url == null || url.toString().isEmpty) {
      throw Exception('آدرس فایل معتبر نیست');
    }

    final fileName = file['fileName']?.toString() ?? 'فایل';

    await _saveMessage(
      conversationId: conversationId,
      data: {
        'text': '',
        'type': 'file',
        'mediaUrl': url,
        'publicId': file['publicId'],
        'format': file['format'],
        'bytes': file['bytes'],
        'fileName': fileName,
        'mimeType': file['mimeType'],
      },
      lastMessage: '📎 $fileName',
    );
  }

  Future<void> _saveMessage({
    required String conversationId,
    required Map<String, dynamic> data,
    required String lastMessage,
  }) async {
    final conversation =
        _db.collection('conversations').doc(conversationId);

    final messageRef = conversation.collection('messages').doc();

    final batch = _db.batch();

    batch.set(messageRef, {
      ...data,
      'senderId': currentUserId,
      'createdAt': FieldValue.serverTimestamp(),
    });

    batch.update(conversation, {
      'lastMessage': lastMessage,
      'lastMessageSenderId': currentUserId,
      'lastMessageAt': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getMessages(
    String conversationId,
  ) {
    return _db
        .collection('conversations')
        .doc(conversationId)
        .collection('messages')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }
}
