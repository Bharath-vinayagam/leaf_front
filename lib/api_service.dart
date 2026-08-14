import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

class ApiService {
  static const String _url = "https://leaf-backend-api-xi.vercel.app/predict";

  static Future<String> predictDisease(File image) async {
    final request = http.MultipartRequest('POST', Uri.parse(_url));
    if (kIsWeb) {
      final bytes = await XFile(image.path).readAsBytes();
      request.files.add(http.MultipartFile.fromBytes('file', bytes, filename: 'scan.jpg'));
    } else {
      request.files.add(await http.MultipartFile.fromPath('file', image.path));
    }

    final response = await request.send();
    final resBody = await http.Response.fromStream(response);

    if (resBody.statusCode == 200) {
      final data = json.decode(resBody.body);
      return data['prediction'];
    } else {
      throw Exception('Prediction failed: ${resBody.statusCode}');
    }
  }
}