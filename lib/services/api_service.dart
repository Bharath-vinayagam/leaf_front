import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

class ApiService {
  static const String _baseUrl = "https://leaf-backend-api-xi.vercel.app";
  static const String _predictEndpoint = "/predict";

  /// Upload image to backend for disease prediction
  static Future<Map<String, dynamic>> predictDisease(File image) async {
    try {
      print('🌐 Sending image to backend: $_baseUrl$_predictEndpoint');

      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$_baseUrl$_predictEndpoint'),
      );

      if (kIsWeb) {
        // ✅ Use XFile.readAsBytes() to safely read Web Blobs without dart:io _Namespace error
        final bytes = await XFile(image.path).readAsBytes();
        request.files.add(
          http.MultipartFile.fromBytes(
            'file',
            bytes,
            filename: 'leaf_scan.jpg',
          ),
        );
      } else {
        // ✅ On Mobile, read directly from file path
        request.files.add(
          await http.MultipartFile.fromPath('file', image.path),
        );
      }

      final response = await request.send();
      final responseBody = await http.Response.fromStream(response);

      print('📡 Response status: ${responseBody.statusCode}');
      print('📄 Response body: ${responseBody.body}');

      if (responseBody.statusCode == 200) {
        final data = json.decode(responseBody.body);
        print('🔍 Parsed data from Vercel backend: $data');

        return {
          'prediction': data['class'] ?? data['prediction'] ?? 'Unknown',
          'confidence': data['confidence'] ?? data['confidence_score'] ?? 0.0,
        };
      } else {
        print('❌ API Error: ${responseBody.statusCode} - ${responseBody.body}');
        throw Exception('Server error ${responseBody.statusCode}: ${responseBody.body}');
      }
    } catch (e) {
      print('💥 Network / API error: $e');
      rethrow;
    }
  }

  /// Mock prediction for offline testing
  static String _getMockPrediction() {
    final diseases = [
      'Healthy Leaf',
      'Early Blight',
      'Late Blight',
      'Leaf Spot Disease',
      'Powdery Mildew',
      'Bacterial Spot',
      'Yellow Leaf Curl Virus',
    ];

    final random = DateTime.now().millisecond % diseases.length;
    return diseases[random];
  }

  /// Formats raw model class names like "Pepper,_bell___healthy" or "Apple___Cedar_apple_rust" into clean readable titles.
  static String cleanDiseaseName(String rawName) {
    if (rawName.isEmpty) return 'Unknown Plant';

    String name = rawName.trim();

    // Replace PlantVillage delimiters
    if (name.contains('___')) {
      final parts = name.split('___');
      final crop = _formatWord(parts[0]);
      final disease = _formatWord(parts.sublist(1).join(' '));
      if (disease.toLowerCase() == 'healthy') {
        return '$crop (Healthy)';
      }
      return '$crop - $disease';
    } else if (name.contains('__')) {
      final parts = name.split('__');
      final crop = _formatWord(parts[0]);
      final disease = _formatWord(parts.sublist(1).join(' '));
      if (disease.toLowerCase() == 'healthy') {
        return '$crop (Healthy)';
      }
      return '$crop - $disease';
    }

    return _formatWord(name);
  }

  static String _formatWord(String input) {
    String res = input
        .replaceAll('_', ' ')
        .replaceAll(',', ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    return res.split(' ').map((word) {
      if (word.isEmpty) return '';
      if (word.toLowerCase() == 'incl.') return '(incl.)';
      return word[0].toUpperCase() + word.substring(1).toLowerCase();
    }).join(' ');
  }

  // 🧑‍🌾 Disease information database
  static const String _openAIApiKey = 'YOUR_OPENAI_API_KEY';

  static Future<Map<String, dynamic>> getDiseaseInfo(String rawDiseaseName) async {
    final cleanName = cleanDiseaseName(rawDiseaseName).toLowerCase();

    // Check comprehensive local database first
    final localMatch = _lookupLocalDiseaseInfo(cleanName, rawDiseaseName);
    if (localMatch != null) {
      return localMatch;
    }

    return await _fetchDiseaseInfoFromOpenAI(rawDiseaseName);
  }

  static Map<String, dynamic>? _lookupLocalDiseaseInfo(String cleanName, String rawName) {
    final isHealthy = cleanName.contains('healthy') || rawName.toLowerCase().contains('healthy');

    if (isHealthy) {
      return {
        'description': 'Your plant appears to be in good health! The leaves show no major symptoms of active fungal or bacterial infection.',
        'symptoms': ['No visible symptoms of disease or stress'],
        'treatments': ['Continue regular watering and appropriate fertilization schedule'],
        'prevention': [
          'Maintain consistent soil moisture without waterlogging',
          'Provide proper plant spacing for air circulation',
          'Inspect leaves periodically for early signs of pests'
        ]
      };
    }

    if (cleanName.contains('cedar apple rust') || rawName.toLowerCase().contains('cedar_apple_rust')) {
      return {
        'description': 'Cedar-apple rust is a fungal disease caused by Gymnosporangium juniperi-virginianae that requires both apple trees and cedar trees to complete its life cycle.',
        'symptoms': [
          'Bright orange or rust-colored leaf spots',
          'Small yellow-orange spots on upper leaf surfaces',
          'Conical tube-like structures under infected leaves'
        ],
        'treatments': [
          'Prune and remove infected leaves and nearby cedar galls',
          'Apply copper-based or sulfur fungicides at bud break',
          'Ensure adequate spacing and sunlight to dry foliage'
        ],
        'prevention': [
          'Plant rust-resistant apple cultivars',
          'Remove eastern red cedar trees in close proximity',
          'Apply preventive fungicide early in the spring season'
        ]
      };
    }

    if (cleanName.contains('scab')) {
      return {
        'description': 'Scab is a velvety fungal disease causing dark lesions on leaves and fruit, leading to premature leaf drop.',
        'symptoms': ['Olive-green to brown dark spots on leaf surfaces', 'Deformed or cracked fruit'],
        'treatments': ['Apply protective fungicides', 'Rake and destroy fallen leaves'],
        'prevention': ['Prune canopy for better air circulation', 'Select scab-resistant varieties']
      };
    }

    if (cleanName.contains('blight') || cleanName.contains('black rot')) {
      return {
        'description': 'Blight or Black Rot is a aggressive plant fungal pathogen causing dark concentric ring spots and leaf wilt.',
        'symptoms': ['Dark brown or black spots on leaves', 'Premature defoliation', 'Wilting shoots'],
        'treatments': ['Remove and burn infected plant parts', 'Apply copper fungicide spray'],
        'prevention': ['Avoid overhead watering', 'Implement strict 3-year crop rotation']
      };
    }

    if (cleanName.contains('powdery mildew') || cleanName.contains('mildew')) {
      return {
        'description': 'Powdery Mildew produces a distinct white flour-like coating over plant foliage, stunting photosynthesis.',
        'symptoms': ['White powdery patches on leaf surfaces', 'Curling or yellowing leaves'],
        'treatments': ['Spray neem oil or potassium bicarbonate', 'Prune crowded branches'],
        'prevention': ['Water at the base of plants', 'Ensure full sunlight exposure']
      };
    }

    if (cleanName.contains('spot') || cleanName.contains('bacterial spot')) {
      return {
        'description': 'Bacterial or Leaf Spot creates small water-soaked lesions that brown and drop out, creating shot-hole symptoms.',
        'symptoms': ['Small dark angular spots with yellow halos', 'Leaf yellowing and leaf drop'],
        'treatments': ['Apply copper-based bactericide sprays', 'Remove heavily affected foliage'],
        'prevention': ['Use pathogen-free seeds', 'Avoid working with wet plants']
      };
    }

    if (cleanName.contains('virus') || cleanName.contains('curl') || cleanName.contains('mosaic')) {
      return {
        'description': 'Viral infection causing stunted growth, yellow mottling, or leaf curling spread by insect vectors.',
        'symptoms': ['Yellow upward leaf curling', 'Mosaic green-yellow patterns', 'Stunted plant growth'],
        'treatments': ['Uproot and destroy infected plants to stop vector spread', 'Control whiteflies & aphids'],
        'prevention': ['Use insect netting or reflective mulches', 'Plant virus-resistant hybrids']
      };
    }

    // Default fallback info
    return {
      'description': 'Plant condition detected: $cleanName. Regular monitoring and proper plant hygiene will help keep your crop healthy.',
      'symptoms': ['Leaf spot, discoloration, or structural changes on foliage'],
      'treatments': ['Prune affected leaves', 'Avoid leaf wetness during watering', 'Consult an agricultural specialist'],
      'prevention': ['Maintain balanced fertilization', 'Ensure proper soil drainage', 'Monitor crops weekly']
    };
  }

  /// Fetch extra disease info using OpenAI (fallback)
  static Future<Map<String, dynamic>> _fetchDiseaseInfoFromOpenAI(String diseaseName) async {
    final url = Uri.parse('https://api.openai.com/v1/chat/completions');
    final prompt =
        'Provide a short description, a list of 3-5 symptoms, a list of 3-5 treatments, and a list of 3-5 prevention tips for the plant disease "$diseaseName". Respond in JSON with keys: description, symptoms, treatments, prevention.';

    final response = await http.post(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $_openAIApiKey',
      },
      body: json.encode({
        'model': 'gpt-3.5-turbo',
        'messages': [
          {'role': 'system', 'content': 'You are a helpful plant pathology assistant.'},
          {'role': 'user', 'content': prompt},
        ],
        'max_tokens': 500,
        'temperature': 0.7,
      }),
    );

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      final content = data['choices'][0]['message']['content'];

      try {
        final info = json.decode(content);
        return {
          'description': info['description'] ?? 'No description available.',
          'symptoms': List<String>.from(info['symptoms'] ?? []),
          'treatments': List<String>.from(info['treatments'] ?? []),
          'prevention': List<String>.from(info['prevention'] ?? []),
        };
      } catch (e) {
        return {
          'description': 'No detailed information available for $diseaseName.',
          'symptoms': ['Unknown symptoms'],
          'treatments': ['Consult a plant expert'],
          'prevention': ['Regular monitoring'],
        };
      }
    } else {
      return {
        'description': 'No detailed information available for $diseaseName.',
        'symptoms': ['Unknown symptoms'],
        'treatments': ['Consult a plant expert'],
        'prevention': ['Regular monitoring'],
      };
    }
  }
}
