
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

class CloudinaryService {
  static const String cloudName = 'jywhgxil';
  static const String uploadPreset = 'bibaho_sondhan';
  static const int maxImageSize = 1024 * 1024;

  Future<String> uploadHomeTemplateImage(String filePath) async {
    final file = File(filePath);

    if (!await file.exists()) {
      throw Exception('টেমপ্লেট ছবিটি পাওয়া যায়নি।');
    }

    if (await file.length() > 5 * 1024 * 1024) {
      throw Exception('টেমপ্লেট ছবির আকার ৫ MB-এর বেশি।');
    }

    final extension = filePath.split('.').last.toLowerCase();
    const allowed = ['jpg', 'jpeg', 'png', 'webp'];
    if (!allowed.contains(extension)) {
      throw Exception('শুধু JPG, PNG অথবা WebP টেমপ্লেট আপলোড করুন।');
    }

    final uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/$cloudName/image/upload',
    );
    final request = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = uploadPreset
      ..files.add(await http.MultipartFile.fromPath('file', filePath));

    final response = await request.send();
    final body = await response.stream.bytesToString();
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('টেমপ্লেট আপলোড ব্যর্থ হয়েছে: $body');
    }

    final data = jsonDecode(body) as Map<String, dynamic>;
    final imageUrl = data['secure_url']?.toString();
    if (imageUrl == null || imageUrl.isEmpty) {
      throw Exception('টেমপ্লেট ছবির লিংক পাওয়া যায়নি।');
    }
    return imageUrl;
  }

  Future<String> uploadBiodataImage(String filePath) async {
    final file = File(filePath);

    if (!await file.exists()) {
      throw Exception('ছবিটি পাওয়া যায়নি।');
    }

    if (await file.length() > maxImageSize) {
      throw Exception('ছবির আকার ১ MB-এর বেশি।');
    }

    final extension = filePath.split('.').last.toLowerCase();
    const allowed = ['jpg', 'jpeg', 'png', 'webp'];

    if (!allowed.contains(extension)) {
      throw Exception('শুধু JPG, PNG অথবা WebP ছবি দেওয়া যাবে।');
    }

    final uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/$cloudName/image/upload',
    );

    final request = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = uploadPreset
      ..files.add(
        await http.MultipartFile.fromPath('file', filePath),
      );

    final response = await request.send();
    final body = await response.stream.bytesToString();

    if (response.statusCode < 200 ||
        response.statusCode >= 300) {
      throw Exception('ছবি আপলোড ব্যর্থ হয়েছে: $body');
    }

    final data = jsonDecode(body) as Map<String, dynamic>;
    final imageUrl = data['secure_url']?.toString();

    if (imageUrl == null || imageUrl.isEmpty) {
      throw Exception('ছবির লিংক পাওয়া যায়নি।');
    }

    return imageUrl;
  }
}
