import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'models.dart';

class ApiClient {
  static String baseUrl = 'http://127.0.0.1:8000/api/v1';
  static bool useMock = false; // Set to false by default for live integration
  static String? _token;

  static Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString('auth_token');
    useMock = prefs.getBool('use_mock') ?? false;
    baseUrl = prefs.getString('api_url') ?? 'http://127.0.0.1:8000/api/v1';
  }

  static Future<void> saveSettings(bool mock, String url) async {
    useMock = mock;
    baseUrl = url;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('use_mock', mock);
    await prefs.setString('api_url', url);
  }

  static Future<Map<String, String>> _headers() async {
    final headers = <String, String>{
      'Content-Type': 'application/json',
    };
    if (_token != null) {
      headers['Authorization'] = 'Bearer $_token';
    }
    return headers;
  }

  static void _log(String method, String url, {dynamic requestBody, dynamic requestFields, int? statusCode, String? responseBody}) {
    print('----------------------------------------');
    print('[API CLIENT LOG] $method $url');
    if (requestBody != null) {
      print('Request Body: $requestBody');
    }
    if (requestFields != null) {
      print('Request Fields: $requestFields');
    }
    if (statusCode != null) {
      print('Response Status: $statusCode');
    }
    if (responseBody != null) {
      print('Response Body: $responseBody');
    }
    print('----------------------------------------');
  }

  // --- Auth API ---

  static Future<bool> login(String phone, String password) async {
    if (useMock) {
      await Future.delayed(const Duration(milliseconds: 800));
      _token = "mock_jwt_token_for_$phone";
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('auth_token', _token!);
      return true;
    }

    try {
      final body = jsonEncode({'phone_number': phone, 'password': password});
      _log('POST', '$baseUrl/auth/login', requestBody: body);
      final response = await http.post(
        Uri.parse('$baseUrl/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: body,
      );
      _log('POST', '$baseUrl/auth/login', statusCode: response.statusCode, responseBody: response.body);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        _token = data['access_token'];
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('auth_token', _token!);
        return true;
      }
    } catch (e) {
      _log('POST', '$baseUrl/auth/login', responseBody: 'Error: $e');
    }
    return false;
  }

  static Future<bool> register(String phone, String password) async {
    if (useMock) {
      await Future.delayed(const Duration(milliseconds: 800));
      return true;
    }

    try {
      final body = jsonEncode({'phone_number': phone, 'password': password});
      _log('POST', '$baseUrl/auth/register', requestBody: body);
      final response = await http.post(
        Uri.parse('$baseUrl/auth/register'),
        headers: {'Content-Type': 'application/json'},
        body: body,
      );
      _log('POST', '$baseUrl/auth/register', statusCode: response.statusCode, responseBody: response.body);
      return response.statusCode == 201;
    } catch (e) {
      _log('POST', '$baseUrl/auth/register', responseBody: 'Error: $e');
    }
    return false;
  }

  static Future<void> logout() async {
    _token = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
  }

  // --- Categories API ---

  static List<Category> _mockCategories = [
    Category(id: 1, name: 'Computer Science & Algorithms'),
    Category(id: 2, name: 'Organic Chemistry'),
    Category(id: 3, name: 'Microeconomics 101'),
  ];

  static Future<List<Category>> fetchCategories() async {
    if (useMock) {
      await Future.delayed(const Duration(milliseconds: 400));
      return List.from(_mockCategories);
    }

    try {
      _log('GET', '$baseUrl/categories');
      final response = await http.get(Uri.parse('$baseUrl/categories'), headers: await _headers());
      _log('GET', '$baseUrl/categories', statusCode: response.statusCode, responseBody: response.body);
      if (response.statusCode == 200) {
        List data = jsonDecode(response.body);
        return data.map((e) => Category.fromJson(e)).toList();
      }
    } catch (e) {
      _log('GET', '$baseUrl/categories', responseBody: 'Error: $e');
    }
    return [];
  }

  static Future<Category?> createCategory(String name) async {
    if (useMock) {
      await Future.delayed(const Duration(milliseconds: 500));
      final newCat = Category(id: _mockCategories.length + 1, name: name);
      _mockCategories.add(newCat);
      return newCat;
    }

    try {
      final body = jsonEncode({'name': name});
      _log('POST', '$baseUrl/categories', requestBody: body);
      final response = await http.post(
        Uri.parse('$baseUrl/categories'),
        headers: await _headers(),
        body: body,
      );
      _log('POST', '$baseUrl/categories', statusCode: response.statusCode, responseBody: response.body);
      if (response.statusCode == 200 || response.statusCode == 201) {
        return Category.fromJson(jsonDecode(response.body));
      }
    } catch (e) {
      _log('POST', '$baseUrl/categories', responseBody: 'Error: $e');
    }
    return null;
  }

  // --- Ingestion API ---

  static Future<IngestResult?> ingestScreenshot(int categoryId, int day, List<Uint8List> fileBytes, List<String> fileNames, {String? comments}) async {
    if (useMock) {
      await Future.delayed(const Duration(seconds: 2));
      return IngestResult(
        concepts: [
          Concept(id: 101, categoryId: categoryId, dayNumber: day, title: 'Concept A: Fundamentals of Ingestion', description: 'Understanding parsing text blocks from complex multi-layered image templates.', comments: comments),
          Concept(id: 102, categoryId: categoryId, dayNumber: day, title: 'Concept B: Visual Context OCR', description: 'Locating textual and numerical data within sub-grids of screenshots.', comments: comments),
        ],
        questions: [
          Question(id: 201, conceptId: 101, categoryId: categoryId, questionText: 'Explain the main challenges in extracting data from screenshot images.', expectedAnswer: 'OCR accuracy limits, resolution variations, and layout structure loss.', isNumerical: false, dayNumber: day),
          Question(id: 202, conceptId: 102, categoryId: categoryId, questionText: 'How does the OCR algorithm handle nested grids?', expectedAnswer: 'By segmenting the image into bounding boxes and resolving hierarchies.', isNumerical: false, dayNumber: day),
        ],
      );
    }

    try {
      _log('POST (Multipart)', '$baseUrl/ingest/screenshot', requestFields: {
        'category_id': categoryId.toString(),
        'day': day.toString(),
        'file_count': fileBytes.length.toString(),
        'file_names': fileNames.toString(),
        if (comments != null) 'comments': comments,
      });
      var request = http.MultipartRequest('POST', Uri.parse('$baseUrl/ingest/screenshot'));
      request.headers.addAll(await _headers());
      request.fields['category_id'] = categoryId.toString();
      request.fields['day'] = day.toString();
      if (comments != null) {
        request.fields['comments'] = comments;
      }

      for (int i = 0; i < fileBytes.length; i++) {
        final ext = fileNames[i].split('.').last.toLowerCase();
        final mimeSubtype = (ext == 'jpg' || ext == 'jpeg') ? 'jpeg' : 'png';
        request.files.add(http.MultipartFile.fromBytes(
          'files',
          fileBytes[i],
          filename: fileNames[i],
          contentType: MediaType('image', mimeSubtype),
        ));
      }

      var streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);
      _log('POST (Multipart)', '$baseUrl/ingest/screenshot', statusCode: response.statusCode, responseBody: response.body);
      if (response.statusCode == 200) {
        return IngestResult.fromJson(jsonDecode(response.body));
      }
    } catch (e) {
      _log('POST (Multipart)', '$baseUrl/ingest/screenshot', responseBody: 'Error: $e');
    }
    return null;
  }

  static Future<IngestResult?> ingestTranscript(int categoryId, int day, String transcript, List<Uint8List> fileBytes, List<String> fileNames, {String? comments}) async {
    if (useMock) {
      await Future.delayed(const Duration(seconds: 2));
      return IngestResult(
        concepts: [
          Concept(id: 103, categoryId: categoryId, dayNumber: day, title: 'Concept C: Transcript Alignment', description: 'Aligning Udementary slide intervals with text narration transcripts.', comments: comments),
        ],
        questions: [
          Question(id: 203, conceptId: 103, categoryId: categoryId, questionText: 'What is the primary method to sync course slides and text scripts?', expectedAnswer: 'Using timestamps matched with keyframe visual changes.', isNumerical: false, dayNumber: day),
        ],
      );
    }

    try {
      _log('POST (Multipart)', '$baseUrl/ingest/transcript', requestFields: {
        'category_id': categoryId.toString(),
        'day': day.toString(),
        'transcript_preview': transcript.length > 60 ? '${transcript.substring(0, 60)}...' : transcript,
        'file_count': fileBytes.length.toString(),
        'file_names': fileNames.toString(),
        if (comments != null) 'comments': comments,
      });
      var request = http.MultipartRequest('POST', Uri.parse('$baseUrl/ingest/transcript'));
      request.headers.addAll(await _headers());
      request.fields['category_id'] = categoryId.toString();
      request.fields['day'] = day.toString();
      request.fields['transcript'] = transcript;
      if (comments != null) {
        request.fields['comments'] = comments;
      }

      for (int i = 0; i < fileBytes.length; i++) {
        final ext = fileNames[i].split('.').last.toLowerCase();
        final mimeSubtype = (ext == 'jpg' || ext == 'jpeg') ? 'jpeg' : 'png';
        request.files.add(http.MultipartFile.fromBytes(
          'files',
          fileBytes[i],
          filename: fileNames[i],
          contentType: MediaType('image', mimeSubtype),
        ));
      }

      var streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);
      _log('POST (Multipart)', '$baseUrl/ingest/transcript', statusCode: response.statusCode, responseBody: response.body);
      if (response.statusCode == 200) {
        return IngestResult.fromJson(jsonDecode(response.body));
      }
    } catch (e) {
      _log('POST (Multipart)', '$baseUrl/ingest/transcript', responseBody: 'Error: $e');
    }
    return null;
  }

  // --- Numerical API ---

  static Future<NumericalQuestion?> generateNumericalQuestion(int categoryId, int day) async {
    if (useMock) {
      await Future.delayed(const Duration(seconds: 1));
      return NumericalQuestion(
        id: 401,
        categoryId: categoryId,
        dayNumber: day,
        questionText: "Calculate the exact chemical equilibrium constant Kp when 2.0 moles of SO2 and 1.0 mole of O2 react to produce SO3 under 4.0 atmospheres.",
        answerCopy: "The calculated Kp equals 2.67 atmospheres^-0.5.",
        printerFormat: 
            "================================\n"
            "      NUMERICAL ASSIGNMENT      \n"
            "================================\n"
            "Date: ${DateTime.now().toString().substring(0, 10)}\n"
            "Category ID: $categoryId\n"
            "Syllabus Day: $day\n"
            "--------------------------------\n"
            "PROBLEM:\n"
            "Calculate the exact chemical\n"
            "equilibrium constant Kp when\n"
            "2.0 moles of SO2 and 1.0 mole\n"
            "of O2 react to produce SO3\n"
            "under 4.0 atmospheres.\n"
            "--------------------------------\n"
            "ANSWER PREVIEW:\n"
            "Kp = 2.67 atm^-0.5\n"
            "================================"
      );
    }

    try {
      final body = jsonEncode({
        'category_id': categoryId,
        'day': day,
      });
      _log('POST', '$baseUrl/numerical/generate', requestBody: body);
      final response = await http.post(
        Uri.parse('$baseUrl/numerical/generate'),
        headers: await _headers(),
        body: body,
      );
      _log('POST', '$baseUrl/numerical/generate', statusCode: response.statusCode, responseBody: response.body);
      if (response.statusCode == 200) {
        return NumericalQuestion.fromJson(jsonDecode(response.body));
      }
    } catch (e) {
      _log('POST', '$baseUrl/numerical/generate', responseBody: 'Error: $e');
    }
    return null;
  }

  static Future<String> fetchLatestNumericalQuestion(int categoryId) async {
    if (useMock) {
      await Future.delayed(const Duration(milliseconds: 500));
      return "================================\n"
             "      LATEST NUMERICAL          \n"
             "================================\n"
             "Category ID: $categoryId\n"
             "--------------------------------\n"
             "Find the derivative of f(x)=\n"
             "3x^3 + 5x^2 - 12x at x = 4.\n"
             "------------------------\n"
             "Answer: 172\n"
             "================================";
    }

    try {
      _log('GET', '$baseUrl/numerical/latest?category_id=$categoryId');
      final response = await http.get(
        Uri.parse('$baseUrl/numerical/latest?category_id=$categoryId'),
        headers: await _headers(),
      );
      _log('GET', '$baseUrl/numerical/latest', statusCode: response.statusCode, responseBody: response.body);
      if (response.statusCode == 200) {
        return response.body;
      }
    } catch (e) {
      _log('GET', '$baseUrl/numerical/latest', responseBody: 'Error: $e');
    }
    return "";
  }

  // --- Token Analytics API ---

  static Future<TokenUsageSummary?> fetchTokenUsage() async {
    if (useMock) {
      await Future.delayed(const Duration(milliseconds: 800));
      final double budget = 10.0;
      final double currentCost = 3.42;
      return TokenUsageSummary(
        totalInput: 182390,
        totalOutput: 89400,
        totalCost: currentCost,
        remainingBudget: budget - currentCost,
        dailyLogs: [
          TokenLog(id: 1, apiEndpoint: '/api/v1/ingest/screenshot', model: 'gpt-4o', inputTokens: 5200, outputTokens: 1200, cost: 0.025, createdAt: DateTime.now().subtract(const Duration(days: 3))),
          TokenLog(id: 2, apiEndpoint: '/api/v1/sessions/answer', model: 'gpt-4o-mini', inputTokens: 300, outputTokens: 150, cost: 0.0001, createdAt: DateTime.now().subtract(const Duration(days: 2))),
          TokenLog(id: 3, apiEndpoint: '/api/v1/numerical/generate', model: 'gpt-4o', inputTokens: 8500, outputTokens: 2500, cost: 0.046, createdAt: DateTime.now().subtract(const Duration(days: 1))),
          TokenLog(id: 4, apiEndpoint: '/api/v1/ingest/transcript', model: 'gpt-4o', inputTokens: 45000, outputTokens: 12000, cost: 0.23, createdAt: DateTime.now()),
        ],
      );
    }

    try {
      _log('GET', '$baseUrl/tokens/usage');
      final response = await http.get(Uri.parse('$baseUrl/tokens/usage'), headers: await _headers());
      _log('GET', '$baseUrl/tokens/usage', statusCode: response.statusCode, responseBody: response.body);
      if (response.statusCode == 200) {
        return TokenUsageSummary.fromJson(jsonDecode(response.body));
      }
    } catch (e) {
      _log('GET', '$baseUrl/tokens/usage', responseBody: 'Error: $e');
    }
    return null;
  }

  static Future<bool> clearTokenUsage() async {
    if (useMock) {
      await Future.delayed(const Duration(milliseconds: 500));
      return true;
    }

    try {
      _log('DELETE', '$baseUrl/tokens/usage');
      final response = await http.delete(
        Uri.parse('$baseUrl/tokens/usage'),
        headers: await _headers(),
      );
      _log('DELETE', '$baseUrl/tokens/usage', statusCode: response.statusCode, responseBody: response.body);
      return response.statusCode == 200;
    } catch (e) {
      _log('DELETE', '$baseUrl/tokens/usage', responseBody: 'Error: $e');
    }
    return false;
  }

  // --- Screenshot API ---

  static Future<Map<String, dynamic>?> uploadScreenshot(Uint8List fileBytes, String fileName) async {
    if (useMock) {
      await Future.delayed(const Duration(milliseconds: 1000));
      return {
        "status": "success",
        "message": "Screenshot uploaded and scaled successfully (Mock).",
        "original_size": "800x600",
        "scaled_size": "384x288"
      };
    }

    try {
      _log('POST (Multipart)', '$baseUrl/screenshot/upload', requestFields: {
        'filename': fileName,
      });
      var request = http.MultipartRequest('POST', Uri.parse('$baseUrl/screenshot/upload'));
      request.headers.addAll(await _headers());
      final ext = fileName.split('.').last.toLowerCase();
      final mimeSubtype = (ext == 'jpg' || ext == 'jpeg') ? 'jpeg' : 'png';

      request.files.add(http.MultipartFile.fromBytes(
        'file',
        fileBytes,
        filename: fileName,
        contentType: MediaType('image', mimeSubtype),
      ));

      var streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);
      _log('POST (Multipart)', '$baseUrl/screenshot/upload', statusCode: response.statusCode, responseBody: response.body);
      if (response.statusCode == 200 || response.statusCode == 201) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }
    } catch (e) {
      _log('POST (Multipart)', '$baseUrl/screenshot/upload', responseBody: 'Error: $e');
    }
    return null;
  }

  // --- Ingested Materials List & Delete ---

  static Future<List<Concept>> fetchIngestedMaterials(int categoryId) async {
    if (useMock) {
      await Future.delayed(const Duration(milliseconds: 500));
      return [
        Concept(
          id: 1,
          categoryId: categoryId,
          dayNumber: 3,
          title: "B-Tree Indexes (Mock)",
          description: "Explaining node size, fanout, and lookup complexity.",
          comments: "Mocked custom comments",
        )
      ];
    }
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/ingest/?category_id=$categoryId'),
        headers: await _headers(),
      );
      _log('GET', '$baseUrl/ingest/?category_id=$categoryId', statusCode: response.statusCode, responseBody: response.body);
      if (response.statusCode == 200) {
        final list = jsonDecode(response.body) as List;
        return list.map((x) => Concept.fromJson(x as Map<String, dynamic>)).toList();
      }
    } catch (e) {
      _log('GET', '$baseUrl/ingest/?category_id=$categoryId', responseBody: 'Error: $e');
    }
    return [];
  }

  static Future<bool> deleteConcept(int conceptId) async {
    if (useMock) {
      await Future.delayed(const Duration(milliseconds: 500));
      return true;
    }
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/ingest/concepts/$conceptId'),
        headers: await _headers(),
      );
      _log('DELETE', '$baseUrl/ingest/concepts/$conceptId', statusCode: response.statusCode, responseBody: response.body);
      if (response.statusCode == 204) {
        return true;
      }
    } catch (e) {
      _log('DELETE', '$baseUrl/ingest/concepts/$conceptId', responseBody: 'Error: $e');
    }
    return false;
  }

  static Future<List<ConceptImage>?> uploadConceptImages(
      int conceptId, List<Uint8List> fileBytes, List<String> fileNames) async {
    if (useMock) {
      await Future.delayed(const Duration(milliseconds: 1000));
      return [
        ConceptImage(
          id: 991,
          imagePath: "mock_path_1.png",
          imageUrl: "/api/v1/ingest/concepts/images/991",
        ),
      ];
    }

    try {
      _log('POST (Multipart)', '$baseUrl/ingest/concepts/$conceptId/images', requestFields: {
        'file_count': fileBytes.length.toString(),
        'file_names': fileNames.toString(),
      });
      var request = http.MultipartRequest('POST', Uri.parse('$baseUrl/ingest/concepts/$conceptId/images'));
      request.headers.addAll(await _headers());

      for (int i = 0; i < fileBytes.length; i++) {
        final ext = fileNames[i].split('.').last.toLowerCase();
        final mimeSubtype = (ext == 'jpg' || ext == 'jpeg') ? 'jpeg' : 'png';
        request.files.add(http.MultipartFile.fromBytes(
          'files',
          fileBytes[i],
          filename: fileNames[i],
          contentType: MediaType('image', mimeSubtype),
        ));
      }

      var streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);
      _log('POST (Multipart)', '$baseUrl/ingest/concepts/$conceptId/images',
          statusCode: response.statusCode, responseBody: response.body);
      if (response.statusCode == 201 || response.statusCode == 200) {
        final list = jsonDecode(response.body) as List;
        return list.map((x) => ConceptImage.fromJson(x as Map<String, dynamic>)).toList();
      }
    } catch (e) {
      _log('POST (Multipart)', '$baseUrl/ingest/concepts/$conceptId/images', responseBody: 'Error: $e');
    }
    return null;
  }

  static Future<bool> deleteCategoryDayData(int categoryId, int day) async {
    if (useMock) {
      await Future.delayed(const Duration(milliseconds: 500));
      return true;
    }
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/ingest/category/$categoryId/day/$day'),
        headers: await _headers(),
      );
      _log('DELETE', '$baseUrl/ingest/category/$categoryId/day/$day', statusCode: response.statusCode, responseBody: response.body);
      if (response.statusCode == 204 || response.statusCode == 200) {
        return true;
      }
    } catch (e) {
      _log('DELETE', '$baseUrl/ingest/category/$categoryId/day/$day', responseBody: 'Error: $e');
    }
    return false;
  }
}
