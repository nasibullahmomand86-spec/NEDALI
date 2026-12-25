
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';

class CloudinaryService {
  CloudinaryService();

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

  Future<Map<String, dynamic>> uploadAudio(String filePath) async {
    final uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/'
      '$_cloudName/video/upload',
    );

    final request = http.MultipartRequest('POST', uri);
    request.fields['upload_preset'] = _uploadPreset;

    request.files.add(
      await http.MultipartFile.fromPath(
        'file',
        filePath,
        filename: 'nedali_voice.m4a',
      ),
    );

    final response = await request.send();
    final result = await http.Response.fromStream(response);
    final data = jsonDecode(result.body);

    if (result.statusCode < 200 ||
        result.statusCode >= 300) {
      throw Exception(
        data['error']?['message'] ?? 'آپلود صدا ناموفق بود',
      );
    }

    return {
      'url': data['secure_url'],
      'publicId': data['public_id'],
      'resourceType': 'audio',
      'format': data['format'],
      'bytes': data['bytes'],
    };
  }

  Future<Map<String, dynamic>> uploadFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.any,
      allowMultiple: false,
      withData: false,
    );

    if (result == null || result.files.isEmpty) {
      throw Exception('هیچ فایلی انتخاب نشد');
    }

    final file = result.files.single;

    if (file.path == null) {
      throw Exception('مسیر فایل قابل دسترسی نیست');
    }

    final uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/'
      '$_cloudName/raw/upload',
    );

    final request = http.MultipartRequest('POST', uri);
    request.fields['upload_preset'] = _uploadPreset;

    request.files.add(
      await http.MultipartFile.fromPath(
        'file',
        file.path!,
        filename: file.name,
      ),
    );

    final response = await request.send();
    final resultResponse =
        await http.Response.fromStream(response);

    final data = jsonDecode(resultResponse.body);

    if (resultResponse.statusCode < 200 ||
        resultResponse.statusCode >= 300) {
      throw Exception(
        data['error']?['message'] ?? 'آپلود فایل ناموفق بود',
      );
    }

    return {
      'url': data['secure_url'],
      'publicId': data['public_id'],
      'resourceType': 'file',
      'format': data['format'],
      'bytes': data['bytes'],
      'fileName': file.name,
      'mimeType': file.extension,
    };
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
