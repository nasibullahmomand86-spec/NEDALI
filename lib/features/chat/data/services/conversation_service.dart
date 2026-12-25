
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

  // ساخت گفتگوی خصوصی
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

  // ساخت گروه جدید
  Future<String> createGroupConversation({
    required String name,
    required List<String> memberIds,
  }) async {
    final cleanName = name.trim();

    if (cleanName.length < 2 || cleanName.length > 40) {
      throw Exception('نام گروه باید بین ۲ تا ۴۰ حرف باشد');
    }

    final ids = {
      _currentUserId,
      ...memberIds.where((id) => id.trim().isNotEmpty),
    }.toList();

    if (ids.length < 2) {
      throw Exception('برای ساخت گروه حداقل یک عضو دیگر انتخاب کن');
    }

    if (ids.length > 256) {
      throw Exception('تعداد اعضای گروه بیش از حد مجاز است');
    }

    final reference = _db.collection('conversations').doc();

    await reference.set({
      'participantIds': ids,
      'type': 'group',
      'name': cleanName,
      'createdBy': _currentUserId,
      'admins': [_currentUserId],
      'createdAt': FieldValue.serverTimestamp(),
      'lastMessage': '',
      'lastMessageAt': FieldValue.serverTimestamp(),
    });

    return reference.id;
  }

  // دریافت گفتگوهای من
  Stream<QuerySnapshot<Map<String, dynamic>>> getMyConversations() {
    return _db
        .collection('conversations')
        .where('participantIds', arrayContains: _currentUserId)
        .snapshots();
  }
}
