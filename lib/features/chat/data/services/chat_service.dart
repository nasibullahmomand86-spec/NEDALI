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

    final conversation = _db
        .collection('conversations')
        .doc(conversationId);

    final messageRef = conversation.collection('messages').doc();

    final batch = _db.batch();

    batch.set(messageRef, {
      'senderId': currentUserId,
      'text': message,
      'type': 'text',
      'createdAt': FieldValue.serverTimestamp(),
    });

    batch.update(conversation, {
      'lastMessage': message,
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
