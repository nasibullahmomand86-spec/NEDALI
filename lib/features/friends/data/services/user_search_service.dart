import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class UserSearchService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Future<List<Map<String, dynamic>>> searchUsers(String query) async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      throw Exception('ابتدا وارد حساب شو');
    }

    final search = query.trim().toLowerCase();
    if (search.isEmpty) return [];

    final result = await _db
        .collection('users')
        .orderBy('username')
        .startAt([search])
        .endAt(['$search\uf8ff'])
        .limit(20)
        .get();

    return result.docs
        .where((doc) => doc.id != currentUser.uid)
        .map((doc) => {
              'uid': doc.id,
              ...doc.data(),
            })
        .toList();
  }
}
