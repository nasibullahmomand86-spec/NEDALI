import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';

class MediaService {
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final ImagePicker _picker = ImagePicker();
  final Uuid _uuid = const Uuid();

  String get _uid {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw Exception('ابتدا وارد حساب شو');
    return user.uid;
  }

  Future<String?> pickAndUploadImage() async {
    final file = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );

    if (file == null) return null;

    return _upload(
      File(file.path),
      'images',
      file.name,
    );
  }

  Future<String?> pickAndUploadVideo() async {
    final file = await _picker.pickVideo(
      source: ImageSource.gallery,
      maxDuration: const Duration(minutes: 5),
    );

    if (file == null) return null;

    return _upload(
      File(file.path),
      'videos',
      file.name,
    );
  }

  Future<String> _upload(
    File file,
    String folder,
    String originalName,
  ) async {
    final fileName = '${_uuid.v4()}_$originalName';

    final reference = _storage
        .ref()
        .child('users')
        .child(_uid)
        .child(folder)
        .child(fileName);

    final snapshot = await reference.putFile(file);
    return snapshot.ref.getDownloadURL();
  }
}
