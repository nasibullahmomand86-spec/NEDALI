import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

class CloudinaryService {
  CloudinaryService._();

  static const String _cloudName = 'qgxw6pxr';
  static const String _uploadPreset = 'nedali_upload';

  final ImagePicker _picker = ImagePicker();

  Future<Map<String, dynamic>> uploadImage() async {
    final file = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 100,
    );

    if (file == null) {
      throw Exception('هیچ عکسی انتخاب نشد');
    }

    return _upload(file, 'image');
  }

  Future<Map<String, dynamic>> uploadVideo() async {
    final file = await _picker.pickVideo(
      source: ImageSource.gallery,
    );

    if (file == null) {
      throw Exception('هیچ ویدیویی انتخاب نشد');
    }

    return _upload(file, 'video');
  }

  Future<Map<String, dynamic>> _upload(
    XFile file,
    String resourceType,
  ) async {
    final uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/'
      '$_cloudName/$resourceType/upload',
    );

    final request = http.MultipartRequest('POST', uri);

    request.fields['upload_preset'] = _uploadPreset;

    request.files.add(
      await http.MultipartFile.fromPath(
        'file',
        file.path,
        filename: file.name,
      ),
    );

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(
      streamedResponse,
    );

    final data = jsonDecode(response.body);

    if (response.statusCode < 200 ||
        response.statusCode >= 300) {
      throw Exception(
        data['error']?['message'] ?? 'آپلود ناموفق بود',
      );
    }

    return {
      'url': data['secure_url'],
      'publicId': data['public_id'],
      'resourceType': data['resource_type'],
      'format': data['format'],
      'bytes': data['bytes'],
      'width': data['width'],
      'height': data['height'],
    };
  }
}
