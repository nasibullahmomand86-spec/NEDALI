
import 'package:dio/dio.dart';
import 'package:gal/gal.dart';
import 'package:file_picker/file_picker.dart';

class MediaDownloadService {
  final Dio _dio = Dio();

  Future<void> downloadMedia({
    required String url,
    required String fileName,
  }) async {
    try {
      final response = await _dio.get<List<int>>(
        url,
        options: Options(
          responseType: ResponseType.bytes,
        ),
      );

      final bytes = response.data;

      if (bytes == null || bytes.isEmpty) {
        throw Exception('فایل دانلود نشد');
      }

      final extension = fileName
          .split('.')
          .last
          .toLowerCase();

      const imageExtensions = [
        'jpg',
        'jpeg',
        'png',
        'webp',
        'gif',
        'bmp',
      ];

      const videoExtensions = [
        'mp4',
        'mov',
        'm4v',
        'webm',
        'avi',
      ];

      if (imageExtensions.contains(extension)) {
        await Gal.putImageBytes(
          bytes,
          name: fileName,
        );
      } else if (videoExtensions.contains(extension)) {
        await Gal.putVideoBytes(
          bytes,
          name: fileName,
        );
      } else {
        final savedPath = await FilePicker.platform.saveFile(
          dialogTitle: 'ذخیره فایل NEDALI',
          fileName: fileName,
          bytes: bytes,
        );

        if (savedPath == null) {
          throw Exception('ذخیره فایل لغو شد');
        }
      }
    } catch (e) {
      throw Exception('ذخیره فایل ناموفق بود: $e');
    }
  }
}
