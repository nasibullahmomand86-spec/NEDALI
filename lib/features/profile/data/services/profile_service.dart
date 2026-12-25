import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ProfileService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  String get _uid {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw Exception('ابتدا وارد حساب شو');
    }
    return user.uid;
  }

  Future<void> createProfile({
    required String name,
    required String username,
  }) async {
    final uid = _uid;
    final user = FirebaseAuth.instance.currentUser!;

    final cleanName = name.trim();
    final cleanUsername = username.trim().toLowerCase();

    if (cleanName.isEmpty ||
        !RegExp(r'^[a-z0-9_]{3,20}$').hasMatch(cleanUsername)) {
      throw Exception('اطلاعات پروفایل معتبر نیست');
    }

    final userRef = _db.collection('users').doc(uid);
    final privateRef = _db.collection('user_private').doc(uid);
    final usernameRef = _db.collection('usernames').doc(cleanUsername);

    await _db.runTransaction((transaction) async {
      final usernameSnapshot = await transaction.get(usernameRef);

      if (usernameSnapshot.exists) {
        final existingUid = usernameSnapshot.data()?['uid'];

        if (existingUid != uid) {
          throw Exception('این نام کاربری قبلاً گرفته شده است');
        }
      }

      transaction.set(usernameRef, {
        'uid': uid,
        'createdAt': FieldValue.serverTimestamp(),
      });

      transaction.set(
        userRef,
        {
          'uid': uid,
          'name': cleanName,
          'username': cleanUsername,
          'bio': '',
          'photoUrl': '',
          'phoneNumber': FieldValue.delete(),
          'createdAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      transaction.set(
        privateRef,
        {
          'uid': uid,
          'phoneNumber': user.phoneNumber,
          'createdAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    });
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
