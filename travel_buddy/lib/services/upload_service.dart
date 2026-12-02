import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'api_client.dart';

// Photo uploads to Cloudinary. The Travel Buddy API signs each upload, so
// the Cloudinary API secret never ships in the app.
class UploadService {
  static final ImagePicker _picker = ImagePicker();

  // Lets the user choose a photo. Returns null if they cancel.
  static Future<File?> pickImage({ImageSource source = ImageSource.gallery}) async {
    final picked = await _picker.pickImage(
      source: source,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 80,
    );
    return picked == null ? null : File(picked.path);
  }

  // Uploads [file] to the "covers" or "receipts" folder and returns the
  // secure https URL to store in Firestore.
  static Future<String> uploadImage(File file, {required String folder}) async {
    final sig = await ApiClient.get('/api/upload-signature', query: {'folder': folder});

    final request = http.MultipartRequest(
      'POST',
      Uri.parse('https://api.cloudinary.com/v1_1/${sig['cloudName']}/image/upload'),
    )
      ..fields['api_key'] = '${sig['apiKey']}'
      ..fields['timestamp'] = '${sig['timestamp']}'
      ..fields['signature'] = '${sig['signature']}'
      ..fields['folder'] = '${sig['folder']}'
      ..files.add(await http.MultipartFile.fromPath('file', file.path));

    final streamed = await request.send().timeout(const Duration(seconds: 60));
    final body = await streamed.stream.bytesToString();
    Map<String, dynamic> json = {};
    try {
      json = jsonDecode(body) as Map<String, dynamic>;
    } on FormatException {
      // handled below
    }

    if (streamed.statusCode != 200 || json['secure_url'] == null) {
      final message = (json['error'] is Map) ? json['error']['message'] : null;
      throw Exception('Photo upload failed${message != null ? ': $message' : ''}.');
    }
    return json['secure_url'] as String;
  }
}
