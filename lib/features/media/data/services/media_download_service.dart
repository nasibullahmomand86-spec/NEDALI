import 'package:dio/dio.dart';
import 'package:gal/gal.dart';

class MediaDownloadService {
  final Dio _dio = Dio();

  Future<void> downloadMedia({
    required String url,
    required String fileName,
  }) async {
    try {
      final response = await _dio.get<List<int>>(
        url,
        options: Options(responseType: ResponseType.bytes),
      );

      final bytes = response.data;

      if (bytes == null || bytes.isEmpty) {
        throw Exception('فایل دانلود نشد');
      }

      final isVideo = fileName.toLowerCase().endsWith('.mp4');

      if (isVideo) {
        await Gal.putVideoBytes(
          bytes,
          name: fileName,
        );
      } else {
        await Gal.putImageBytes(
          bytes,
          name: fileName,
        );
      }
    } catch (e) {
      throw Exception('ذخیره فایل ناموفق بود: $e');
    }
  }
}
