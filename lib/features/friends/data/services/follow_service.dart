import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FollowService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  String get _uid {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw Exception('ابتدا وارد حساب شو');
    return user.uid;
  }

  Future<void> followUser(String targetUserId) async {
    if (targetUserId.isEmpty || targetUserId == _uid) {
      throw Exception('کاربر نامعتبر است');
    }

    final followRef = _db
        .collection('users')
        .doc(_uid)
        .collection('following')
        .doc(targetUserId);

    final followerRef = _db
        .collection('users')
        .doc(targetUserId)
        .collection('followers')
        .doc(_uid);

    final batch = _db.batch();

    batch.set(followRef, {
      'userId': targetUserId,
      'createdAt': FieldValue.serverTimestamp(),
    });

    batch.set(followerRef, {
      'userId': _uid,
      'createdAt': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }

  Future<void> unfollowUser(String targetUserId) async {
    final followRef = _db
        .collection('users')
        .doc(_uid)
        .collection('following')
        .doc(targetUserId);

    final followerRef = _db
        .collection('users')
        .doc(targetUserId)
        .collection('followers')
        .doc(_uid);

    final batch = _db.batch();
    batch.delete(followRef);
    batch.delete(followerRef);

    await batch.commit();
  }

  Stream<bool> isFollowing(String targetUserId) {
    return _db
        .collection('users')
        .doc(_uid)
        .collection('following')
        .doc(targetUserId)
        .snapshots()
        .map((snapshot) => snapshot.exists);
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getFollowers() {
    return _db
        .collection('users')
        .doc(_uid)
        .collection('followers')
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getFollowing() {
    return _db
        .collection('users')
        .doc(_uid)
        .collection('following')
        .snapshots();
  }
}
