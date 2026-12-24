import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ConversationService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  String get _currentUserId {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw Exception('ابتدا وارد حساب شو');
    }
    return user.uid;
  }

  Future<String> createPrivateConversation(
    String otherUserId,
  ) async {
    if (otherUserId.isEmpty || otherUserId == _currentUserId) {
      throw Exception('کاربر مقصد معتبر نیست');
    }

    final ids = [_currentUserId, otherUserId]..sort();
    final conversationId = '${ids[0]}_${ids[1]}';

    final reference = _db
        .collection('conversations')
        .doc(conversationId);

    await _db.runTransaction((transaction) async {
      final snapshot = await transaction.get(reference);

      if (!snapshot.exists) {
        transaction.set(reference, {
          'participantIds': ids,
          'type': 'private',
          'createdAt': FieldValue.serverTimestamp(),
          'lastMessage': '',
          'lastMessageAt': FieldValue.serverTimestamp(),
        });
      }
    });

    return conversationId;
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getMyConversations() {
    return _db
        .collection('conversations')
        .where('participantIds', arrayContains: _currentUserId)
        .snapshots();
  }
}
