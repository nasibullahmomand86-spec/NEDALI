import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ProfileService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  String get _uid {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw Exception('ابتدا وارد حساب شو');
    return user.uid;
  }

  Future<void> createProfile({
    required String name,
    required String username,
  }) async {
    await _db.collection('users').doc(_uid).set({
      'uid': _uid,
      'phoneNumber': FirebaseAuth.instance.currentUser?.phoneNumber,
      'name': name.trim(),
      'username': username.trim().toLowerCase(),
      'bio': '',
      'photoUrl': '',
      'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<DocumentSnapshot<Map<String, dynamic>>> getMyProfile() {
    return _db.collection('users').doc(_uid).get();
  }

  Future<void> updateProfile({
    required String name,
    required String bio,
    String? photoUrl,
  }) async {
    final updates = <String, dynamic>{
      'name': name.trim(),
      'bio': bio.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (photoUrl != null) {
      updates['photoUrl'] = photoUrl;
    }

    await _db.collection('users').doc(_uid).update(updates);
  }
}
