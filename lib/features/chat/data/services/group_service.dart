
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class GroupService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  String get _uid {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw Exception('ابتدا وارد حساب شو');
    }
    return user.uid;
  }

  DocumentReference<Map<String, dynamic>> _group(String id) {
    return _db.collection('conversations').doc(id);
  }

  Future<Map<String, dynamic>> _getGroup(String id) async {
    final snapshot = await _group(id).get();

    if (!snapshot.exists) {
      throw Exception('گروه پیدا نشد');
    }

    final data = snapshot.data()!;

    if (data['type'] != 'group') {
      throw Exception('این گفتگو گروه نیست');
    }

    final members = List<String>.from(data['participantIds'] ?? []);

    if (!members.contains(_uid)) {
      throw Exception('شما عضو این گروه نیستید');
    }

    return data;
  }

  Future<void> renameGroup({
    required String groupId,
    required String newName,
  }) async {
    final name = newName.trim();

    if (name.length < 2 || name.length > 40) {
      throw Exception('نام گروه باید بین ۲ تا ۴۰ حرف باشد');
    }

    final data = await _getGroup(groupId);
    final admins = List<String>.from(data['admins'] ?? []);

    if (!admins.contains(_uid)) {
      throw Exception('فقط مدیر گروه می‌تواند نام را تغییر دهد');
    }

    await _group(groupId).update({
      'name': name,
    });
  }

  Future<void> addMembers({
    required String groupId,
    required List<String> memberIds,
  }) async {
    final data = await _getGroup(groupId);
    final admins = List<String>.from(data['admins'] ?? []);

    if (!admins.contains(_uid)) {
      throw Exception('فقط مدیر می‌تواند عضو اضافه کند');
    }

    final members = List<String>.from(
      data['participantIds'] ?? [],
    );

    final newMembers = memberIds
        .where((id) => id.trim().isNotEmpty)
        .where((id) => !members.contains(id))
        .toSet()
        .toList();

    if (members.length + newMembers.length > 256) {
      throw Exception('ظرفیت گروه تکمیل است');
    }

    if (newMembers.isEmpty) return;

    await _group(groupId).update({
      'participantIds': FieldValue.arrayUnion(newMembers),
    });
  }

  Future<void> removeMember({
    required String groupId,
    required String memberId,
  }) async {
    final data = await _getGroup(groupId);
    final admins = List<String>.from(data['admins'] ?? []);

    if (!admins.contains(_uid)) {
      throw Exception('فقط مدیر می‌تواند عضو حذف کند');
    }

    if (memberId == _uid) {
      throw Exception('برای خروج از گروه از گزینه خروج استفاده کن');
    }

    final members = List<String>.from(
      data['participantIds'] ?? [],
    );

    if (!members.contains(memberId)) return;

    await _group(groupId).update({
      'participantIds': FieldValue.arrayRemove([memberId]),
      'admins': FieldValue.arrayRemove([memberId]),
    });
  }

  Future<void> promoteAdmin({
    required String groupId,
    required String memberId,
  }) async {
    final data = await _getGroup(groupId);
    final admins = List<String>.from(data['admins'] ?? []);
    final members = List<String>.from(
      data['participantIds'] ?? [],
    );

    if (!admins.contains(_uid)) {
      throw Exception('فقط مدیر می‌تواند مدیر جدید تعیین کند');
    }

    if (!members.contains(memberId)) {
      throw Exception('این شخص عضو گروه نیست');
    }

    await _group(groupId).update({
      'admins': FieldValue.arrayUnion([memberId]),
    });
  }

  Future<void> leaveGroup(String groupId) async {
    final data = await _getGroup(groupId);

    final members = List<String>.from(
      data['participantIds'] ?? [],
    );

    final admins = List<String>.from(data['admins'] ?? []);

    if (members.length <= 1) {
      throw Exception('برای خروج، ابتدا گروه باید مدیریت شود');
    }

    final remainingAdmins = admins.where((id) => id != _uid).toList();

    if (admins.contains(_uid) && remainingAdmins.isEmpty) {
      throw Exception('ابتدا یک مدیر دیگر تعیین کن');
    }

    await _group(groupId).update({
      'participantIds': FieldValue.arrayRemove([_uid]),
      'admins': FieldValue.arrayRemove([_uid]),
    });
  }
}
