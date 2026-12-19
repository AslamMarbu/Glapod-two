import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:Edmaster/storage/local_storage_service.dart';
import 'package:Edmaster/constants/api_constants.dart';
import '../models/question_year_model.dart';
import 'package:dio/dio.dart';
import 'dio_client.dart';
import 'dart:io';
import 'package:http_parser/http_parser.dart';
import 'package:flutter/foundation.dart';

class StudentService {
  static Future<void> syncStudentProfile() async {
    try {
      final token = await LocalStorageService.getToken();
      if (token == null) return;

      final response = await http.get(
        Uri.parse("$baseUrl/api/profile"),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (data['status'] == true && data['user'] != null) {
          // USE THE MERGE FUNCTION
          // This keeps your Token but updates EVERYTHING else
          await LocalStorageService.updateStudentFromProfile(data['user']);
        }
      } else if (response.statusCode == 401) {
        // Session expired - clear everything
        await LocalStorageService.logOut();
      }
    } catch (e) {}
  }

  static final Dio _dio = Dio();
  static const String baseUrl = ApiConstants.baseUrl;

  static Future<List<dynamic>> fetchClasses() async {
    try {
      String? token = await LocalStorageService.getToken();

      if (token == null) {
        throw Exception("Token not found");
      }

      final response = await http.get(
        Uri.parse("$baseUrl/api/class/all"),
        headers: {
          "Authorization": "Bearer $token",
          "Content-Type": "application/json",
          "Accept": "application/json",
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        if (data["status"] == true && data["allclass"] != null) {
          return data["allclass"];
        } else {
          return [];
        }
      } else {
        throw Exception("Failed to load classes: ${response.statusCode}");
      }
    } catch (e) {
      throw Exception("API Error: $e");
    }
  }

  static Future<Map<String, dynamic>> updateProfile({
    required String name,
    required String email,
    required String classId,
    XFile? imageFile,
  }) async {
    try {
      final token = await LocalStorageService.getToken();

      final uri = Uri.parse("$baseUrl/api/profile/update");

      final request = http.MultipartRequest("POST", uri);

      request.headers.addAll({
        "Authorization": "Bearer $token",
        "Accept": "application/json",
      });

      request.fields['name'] = name;
      request.fields['email'] = email;
      request.fields['class_id'] = classId;

      // Profile image
      if (imageFile != null) {
        final bytes = await imageFile.readAsBytes();

        request.files.add(
          http.MultipartFile.fromBytes(
            'image',
            bytes,
            filename: imageFile.name,
          ),
        );
      }

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      debugPrint("PROFILE STATUS => ${response.statusCode}");
      debugPrint("PROFILE BODY => ${response.body}");

      final Map<String, dynamic> data;

      try {
        data = json.decode(response.body);
      } catch (_) {
        return {"status": false, "message": "Invalid response from server"};
      }

      if (response.statusCode >= 200 &&
          response.statusCode < 300 &&
          data["status"] != false) {
        final user = data["user"];

        if (user == null) {
          return {
            "status": false,
            "message":
                "Profile updated but user data was not returned by server",
          };
        }

        return {
          "status": true,
          "message": data["message"] ?? "Profile updated successfully",
          "student": user,
        };
      }

      return {
        "status": false,
        "message":
            data["message"] ?? "Profile update failed (${response.statusCode})",
      };
    } catch (e, stackTrace) {
      debugPrint("PROFILE UPDATE ERROR => $e");
      debugPrint("PROFILE UPDATE STACK => $stackTrace");

      return {"status": false, "message": "Network error: $e"};
    }
  }

  static Future<List<dynamic>> fetchSubjects(String classId) async {
    try {
      // 🔹 DioClient handles the cache & token internally
      final response = await DioClient.instance.get(
        '/api/study/get-subjects/$classId',
      );

      // 🔹 Dio already converted the JSON string to a Map
      final data = response.data;

      if (data is Map && data.containsKey('subjects')) {
        return data['subjects'] ?? [];
      }

      return data is List ? data : [];
    } catch (e) {
      return [];
    }
  }

  static Future<Map<String, dynamic>?> fetchAllLanguages() async {
    try {
      final token = await LocalStorageService.getToken();
      final response = await http.get(
        Uri.parse("$baseUrl/api/language/all"),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  // 2. Fetch Videos using Path Parameters: /api/study/videos/37/1
  static Future<List<dynamic>> fetchStudyVideos(
    dynamic chapterId,
    dynamic languageId,
  ) async {
    try {
      // 1. Build the path (DioClient handles the baseUrl)
      final String path =
          "/api/study/videos/${chapterId.toString()}/${languageId.toString()}";

      final response = await DioClient.instance.get(path);

      // 3. Dio automatically decodes JSON into a Map/List
      final data = response.data;

      if (data is Map && data.containsKey('videos')) {
        return data['videos'] ?? [];
      } else if (data is List) {
        return data;
      }

      return [];
    } catch (e) {
      return [];
    }
  }

  static Future<List<dynamic>> fetchNotes(dynamic chapterId) async {
    try {
      final response = await DioClient.instance.get(
        '/api/study/notes/${chapterId.toString()}',
      );

      final data = response.data;

      if (data is Map && data.containsKey('notes')) {
        final List<dynamic> notesList = data['notes'] ?? [];

        // Ensures each item is a Map<String, dynamic> to prevent TypeErrors in UI
        return notesList.map((e) => Map<String, dynamic>.from(e)).toList();
      }

      return [];
    } catch (e) {
      return [];
    }
  }

  static Future<Map<String, dynamic>> getChapterSolutions(
    dynamic classId,
    dynamic subjectId,
    dynamic chapterId,
  ) async {
    try {
      // 1. Build the path (DioClient handles the baseUrl)
      final String path =
          '/api/textbook-solutions/${classId.toString()}/${subjectId.toString()}/${chapterId.toString()}';

      // 2. Execute GET request
      // The Interceptor adds the Auth token and checks/saves the 12-hour cache automatically
      final response = await DioClient.instance.get(path);

      // 3. Return the data (Dio already parsed the JSON into a Map)
      if (response.statusCode == 200) {
        return response.data is Map
            ? response.data
            : {"status": true, "data": response.data};
      }

      return {"status": false, "message": "Server Error"};
    } catch (e) {
      // In Dio, errors (like 404 or 500) are caught in the catch block
      return {"status": false, "message": e.toString()};
    }
  }

  // 1. Fetch Chapters List
  static Future<Map<String, dynamic>> getChaptersList(
    String subjectId,
    String classId,
  ) async {
    try {
      final response = await DioClient.instance.get(
        "/api/question-bank/chapters/list/$classId/$subjectId",
      );
      return response.data;
    } catch (e) {
      return {"status": false, "message": e.toString()};
    }
  }

  // 2. Fetch Mark/Type List
  static Future<Map<String, dynamic>> getQuestionMarkList(
    String subjectId,
    String classId,
  ) async {
    try {
      final response = await DioClient.instance.get(
        "/api/question-bank/mark/list/$classId/$subjectId/",
      );
      print(response.data);
      return response.data;
    } catch (e) {
      return {"status": false, "message": e.toString()};
    }
  }

  // NOT USING START
  static Future<Map<String, dynamic>> getQuestionsByChapterCache(
    String subjectId,
    String classId,
    String chapterId,
  ) async {
    try {
      final response = await DioClient.instance.get(
        "/api/question-bank/chapter/$classId/$subjectId/$chapterId",
      );
      print(response.data);
      return response.data;
    } catch (e) {
      return {"status": false, "message": e.toString()};
    }
  }

  static Future<Map<String, dynamic>> getQuestionsByMarkCache(
    String subjectId,
    String classId,
    String mark,
  ) async {
    final token = await LocalStorageService.getToken();
    final response = await http.get(
      Uri.parse("$baseUrl/api/question-bank/mark/$classId/$subjectId/$mark"),
      headers: {'Authorization': 'Bearer $token'},
    );
    return jsonDecode(response.body);
  }

  // NOT USING END
  static Future<Map<String, dynamic>> getQuestionsByChapter(
    String subjectId,
    String classId,
    String chapterId,
  ) async {
    try {
      final response = await DioClient.instance.get(
        "/api/question-bank/chapter/$classId/$subjectId/$chapterId",
        options: Options(
          headers: {
            'Cache-Control': 'no-cache, no-store, must-revalidate',
            'Pragma': 'no-cache',
            'Expires': '0',
          },
        ),
      );
      return response.data;
    } catch (e) {
      return {"status": false, "message": e.toString()};
    }
  }

  static Future<Map<String, dynamic>> getQuestionsByMark(
    String subjectId,
    String classId,
    String mark,
  ) async {
    final token = await LocalStorageService.getToken();
    final response = await http.get(
      Uri.parse("$baseUrl/api/question-bank/mark/$classId/$subjectId/$mark"),
      headers: {
        'Authorization': 'Bearer $token',
        'Cache-Control': 'no-cache, no-store, must-revalidate',
        'Pragma': 'no-cache',
        'Expires': '0',
      },
    );
    return jsonDecode(response.body);
  }

  // Fetch the Years for a specific subject
  Future<QuestionYearModel?> fetchYears(int subjectId) async {
    try {
      // DioClient handles the baseUrl, Bearer token, and 12-hour caching automatically
      final response = await DioClient.instance.get(
        "/api/solved-papers/$subjectId",
      );

      if (response.statusCode == 200) {
        // Dio returns the data already decoded as a Map
        return QuestionYearModel.fromJson(response.data);
      }
    } catch (e) {}
    return null;
  }

  // Fetch the specific sets for a Subject + Year combination
  Future<List<dynamic>?> fetchPaperSets(String subjectId, String year) async {
    try {
      // DioClient handles the baseUrl and automatic Auth token injection
      final response = await DioClient.instance.get(
        "/api/solved-papers/list/$subjectId/$year",
      );

      if (response.statusCode == 200) {
        // Dio automatically parses the JSON body into a Map
        final data = response.data;

        if (data is Map && data.containsKey('data')) {
          return data['data']; // Returns the list of paper sets
        }
      }
    } catch (e) {}
    return null;
  }

  static Future<List<dynamic>> fetchSolvedPapers(String classId) async {
    try {
      // DioClient handles baseUrl, Token, and 12-hour caching automatically
      final response = await DioClient.instance.get(
        '/api/solved-papers/all/$classId',
      );

      if (response.statusCode == 200) {
        final data = response.data;
        // Dio parses JSON automatically. We extract the 'data' list.
        if (data is Map && data.containsKey('data')) {
          return data['data'] ?? [];
        }
        return data is List ? data : [];
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  // 🔹 Make this static too if your other providers call it similarly
  static Future<List<dynamic>> fetchYearWisePapers(
    String subjectId,
    String year,
  ) async {
    try {
      final response = await DioClient.instance.get(
        '/api/solved-papers/$subjectId/$year',
      );

      if (response.statusCode == 200) {
        final data = response.data;
        if (data is Map && data.containsKey('data')) {
          return data['data'] ?? [];
        }
        return data is List ? data : [];
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  static Future<bool> toggleBookmark(String type, String id) async {
    try {
      final token = await LocalStorageService.getToken();
      final url = Uri.parse("$baseUrl/api/bookmark/$type/$id");

      final response = await http.post(
        url,
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['status'] == true || data['status'] == 1;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  // Add this inside StudentService class in lib/services/student_service.dart

  static Future<List<dynamic>> fetchGuessNameCategories() async {
    try {
      final token = await LocalStorageService.getToken();
      final response = await http.get(
        Uri.parse("$baseUrl/api/prediction/guess-name/category"),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data["status"] == true) {
          return data["categories"] ?? [];
        }
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  // 1. Guess Name Question
  static Future<Map<String, dynamic>> fetchGuessNameQuestion(
    int categoryId,
    String level, {
    String? status, // Optional status parameter
  }) async {
    try {
      final token = await LocalStorageService.getToken();

      Map<String, dynamic> map = {
        'cate_id': categoryId.toString(),
        'level': level,
      };

      // If status is provided, add it to the map
      if (status != null) {
        map['status'] = status;
      }

      FormData formData = FormData.fromMap(map);

      Response response = await _dio.post(
        "$baseUrl/api/prediction/guess-name/question",
        data: formData,
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
            'Accept': 'application/json',
          },
        ),
      );

      return response.data;
    } catch (e) {
      return {
        "status": false,
        "message": "Connection error",
        "completed": false,
      };
    }
  }

  static Future<Map<String, dynamic>> submitGuessNameFeedback({
    required String guessNameId,
    required String feedback,
  }) async {
    try {
      final token = await LocalStorageService.getToken();
      final response = await http.post(
        Uri.parse(
          "${ApiConstants.baseUrl}/api/prediction/guess-name/submit-feedback",
        ),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({"guess_name_id": guessNameId, "feedback": feedback}),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        return {"status": false, "message": "Failed to submit feedback"};
      }
    } catch (e) {
      return {"status": false, "message": "API Error: $e"};
    }
  }

  static Future<Map<String, dynamic>> getGuessNameQuestionGrid({
    required int categoryId,
    required String level,
  }) async {
    try {
      final token = await LocalStorageService.getToken();
      final response = await http.post(
        Uri.parse(
          "${ApiConstants.baseUrl}/api/prediction/guess-name/question/all",
        ),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          "cate_id": categoryId, //
          "level": level, //
        }),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        return {"status": false, "message": "Failed to load grid data"};
      }
    } catch (e) {
      return {"status": false, "message": "API Error: $e"};
    }
  }

  // 2. Past Tense Question
  static Future<Map<String, dynamic>> fetchPastTenseQuestion(
    String level, {
    String? status, // Optional status parameter
  }) async {
    try {
      final token = await LocalStorageService.getToken();

      Map<String, dynamic> map = {'level': level};

      // Add status if it exists
      if (status != null) {
        map['status'] = status;
      }

      FormData formData = FormData.fromMap(map);

      Response response = await _dio.post(
        "$baseUrl/api/prediction/find-tense/question",
        data: formData,
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
            'Accept': 'application/json',
          },
        ),
      );

      return response.data;
    } catch (e) {
      rethrow;
    }
  }

  // 3. Opposite Words Question
  static Future<Map<String, dynamic>> fetchOppositeQuestion(
    String level, {
    String? status, // Optional status parameter
  }) async {
    try {
      final token = await LocalStorageService.getToken();

      Map<String, dynamic> map = {'level': level};

      // Add status if it exists
      if (status != null) {
        map['status'] = status;
      }

      FormData formData = FormData.fromMap(map);

      Response response = await _dio.post(
        "$baseUrl/api/prediction/opposite-words/question",
        data: formData,
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
            'Accept': 'application/json',
          },
        ),
      );

      return response.data;
    } catch (e) {
      return {
        "status": false,
        "message": "Connection error: Please check your internet.",
        "completed": false,
      };
    }
  }

  // 4. Synonyms Question
  static Future<Map<String, dynamic>> fetchSynonymQuestion(
    String level, {
    String? status,
  }) async {
    try {
      final token = await LocalStorageService.getToken();

      Map<String, dynamic> params = {'level': level};

      if (status != null) {
        params['status'] = status;
      }

      Response response = await _dio.get(
        "$baseUrl/api/prediction/synonyms",
        queryParameters: params,
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
            'Accept': 'application/json',
          },
        ),
      );

      debugPrint("SYNONYM API RESPONSE: ${response.data}");

      return response.data;
    } catch (e) {
      debugPrint("SYNONYM API ERROR: $e");

      return {
        "status": false,
        "message": "Connection error: Please check your internet.",
        "completed": false,
      };
    }
  }

  static Future<Map<String, dynamic>> fetchNotifications() async {
    try {
      final token = await LocalStorageService.getToken();

      // We must parse the URL string into a Uri object for the http package
      final url = Uri.parse("$baseUrl/api/notifications");

      final response = await http.get(
        url,
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(response.body);

        // Checking your specific "status": true logic
        if (data['status'] == true || data['status'] == 1) {
          return data;
        } else {
          throw Exception(data['message'] ?? "Failed to load notifications");
        }
      } else {
        throw Exception("Server Error: ${response.statusCode}");
      }
    } catch (e) {
      rethrow;
    }
  }

  static Future<Map<String, dynamic>?> fetchBookmarks() async {
    try {
      final token = await LocalStorageService.getToken();
      final response = await http.get(
        Uri.parse("$baseUrl/api/bookmark/list"),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  static Future<List<dynamic>> fetchSamplePapers(
    String classId,
    String subjectId,
  ) async {
    try {
      final token = await LocalStorageService.getToken();
      final response = await http.get(
        // Corrected URL structure based on your prompt
        Uri.parse(
          "$baseUrl/api/study/subjects/sample-papers/$classId/$subjectId",
        ),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['status'] == true) {
          return data['papers'] ?? [];
        }
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  static Future<List<dynamic>> fetchEnglishMasterCategories() async {
    final token = await LocalStorageService.getToken();

    final response = await http.get(
      Uri.parse('$baseUrl/api/english-master/list'),
      headers: {'Accept': 'application/json', 'Authorization': 'Bearer $token'},
    );

    debugPrint('English Master status: ${response.statusCode}');

    debugPrint('English Master body: ${response.body}');

    if (response.statusCode == 200) {
      final dynamic decoded = jsonDecode(response.body);

      if (decoded is Map<String, dynamic>) {
        final dynamic data = decoded['data'];

        if (data is List) {
          return data;
        }
      }

      return [];
    }

    throw Exception(
      'Failed to load English Master categories. '
      'Status: ${response.statusCode}',
    );
  }

  static Future<List<dynamic>> fetchMedMasterPdfs() async {
    final response = await DioClient.instance.get('/api/med-master/list');

    debugPrint('Med Master API response: ${response.data}');

    if (response.statusCode == 200) {
      final dynamic responseData = response.data;

      if (responseData is Map<String, dynamic>) {
        final dynamic data = responseData['data'];

        if (data is List) {
          return data;
        }
      }
    }

    throw Exception('Failed to fetch Med Master categories.');
  }

  // ============================================================
  // GK MASTER - CATEGORIES
  // ============================================================

  static Future<List<dynamic>> fetchGKMasterCategories() async {
    try {
      final token = await LocalStorageService.getToken();

      final response = await http.get(
        Uri.parse('$baseUrl/api/gk-master/categories'),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      debugPrint('GK Master Categories Status: ${response.statusCode}');

      debugPrint('GK Master Categories Body: ${response.body}');

      if (response.statusCode == 200) {
        final dynamic decoded = jsonDecode(response.body);

        if (decoded is Map<String, dynamic>) {
          final dynamic categories = decoded['categories'];

          if (categories is List) {
            return categories;
          }
        }

        return [];
      }

      throw Exception(
        'Failed to load GK Master categories. '
        'Status: ${response.statusCode}',
      );
    } catch (e) {
      debugPrint('GK Master Categories Error: $e');

      rethrow;
    }
  }

  // ============================================================
  // GK MASTER - CATEGORY IMAGES
  // ============================================================

  static Future<Map<String, dynamic>> fetchGKMasterCategoryContents(
    dynamic categoryId,
  ) async {
    try {
      final token = await LocalStorageService.getToken();

      final response = await http.get(
        Uri.parse(
          '$baseUrl/api/gk-master/categories/${categoryId.toString()}/images',
        ),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      debugPrint('GK Master Images Status: ${response.statusCode}');

      debugPrint('GK Master Images Body: ${response.body}');

      if (response.statusCode == 200) {
        final dynamic decoded = jsonDecode(response.body);

        if (decoded is Map<String, dynamic>) {
          return decoded;
        }

        return {'status': false, 'message': 'Invalid response format.'};
      }

      try {
        final dynamic decoded = jsonDecode(response.body);

        if (decoded is Map<String, dynamic>) {
          return {
            'status': false,
            'message':
                decoded['message']?.toString() ??
                'Server error: ${response.statusCode}',
          };
        }
      } catch (_) {}

      return {
        'status': false,
        'message': 'Server error: ${response.statusCode}',
      };
    } catch (e) {
      debugPrint('GK Master Images Error: $e');

      return {'status': false, 'message': 'Connection error: $e'};
    }
  }

  static Future<List<dynamic>> fetchWordMasterPages() async {
    final response = await DioClient.instance.get('/api/word-master-pages');

    final data = response.data;

    if (response.statusCode == 200 && data['status'] == true) {
      return List<dynamic>.from(data['pages'] ?? []);
    }

    return [];
  }

  static Future<Map<String, dynamic>> fetchAntonyms({
    String search = '',
    int page = 1,
    int perPage = 50,
  }) async {
    final token = await LocalStorageService.getToken();

    final uri = Uri.parse('$baseUrl/api/english-master/antonyms').replace(
      queryParameters: {
        'search': search,
        'page': page.toString(),
        'per_page': perPage.toString(),
      },
    );

    final response = await http.get(
      uri,
      headers: {'Accept': 'application/json', 'Authorization': 'Bearer $token'},
    );

    if (response.statusCode == 200) {
      final decoded = jsonDecode(response.body);

      if (decoded is Map<String, dynamic> && decoded['status'] == true) {
        return decoded;
      }

      throw Exception(decoded is Map ? decoded['message'] : 'Invalid response');
    }

    throw Exception('Failed to fetch antonyms: ${response.statusCode}');
  }

  static Future<Map<String, dynamic>> fetchSynonyms({
    String search = '',
    int page = 1,
    int perPage = 50,
  }) async {
    final token = await LocalStorageService.getToken();

    final uri = Uri.parse('$baseUrl/api/english-master/synonyms').replace(
      queryParameters: {
        'search': search,
        'page': page.toString(),
        'per_page': perPage.toString(),
      },
    );

    final response = await http.get(
      uri,
      headers: {'Accept': 'application/json', 'Authorization': 'Bearer $token'},
    );

    if (response.statusCode == 200) {
      final decoded = jsonDecode(response.body);

      if (decoded is Map<String, dynamic> && decoded['status'] == true) {
        return decoded;
      }

      throw Exception(decoded is Map ? decoded['message'] : 'Invalid response');
    }

    throw Exception('Failed to fetch synonyms: ${response.statusCode}');
  }

  static Future<Map<String, dynamic>> fetchWordFamilies({
    int page = 1,
    int perPage = 50,
    String search = '',
  }) async {
    try {
      final response = await DioClient.instance.get(
        '/api/english-master/word-families',
        queryParameters: {
          'page': page,
          'per_page': perPage,
          if (search.trim().isNotEmpty) 'search': search.trim(),
        },
      );

      final data = response.data;

      if (response.statusCode == 200 && data is Map) {
        return Map<String, dynamic>.from(data);
      }

      return {
        'status': false,
        'message': 'Failed to load Word Families.',
        'data': [],
      };
    } catch (e) {
      debugPrint('Fetch Word Families error: $e');

      return {
        'status': false,
        'message': 'Unable to connect to the server.',
        'data': [],
      };
    }
  }

  // ============================================================
  // ENGLISH MASTER - VERB FORMS (PAGINATED + SEARCH)
  // ============================================================
  static Future<Response<dynamic>> fetchEnglishMasterVerbForms({
    int page = 1,
    int perPage = 50,
    String search = '',
  }) async {
    final token = await LocalStorageService.getToken();
    if (token == null || token.trim().isEmpty) {
      throw Exception('Login token not found. Please log in again.');
    }

    final response = await _dio.get<dynamic>(
      '$baseUrl/api/english-master/verb-forms',
      queryParameters: {
        'page': page,
        'per_page': perPage,
        if (search.trim().isNotEmpty) 'search': search.trim(),
      },
      options: Options(
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer ${token.trim()}',
        },
        responseType: ResponseType.json,
      ),
    );

    debugPrint('English Master Verb Forms status: ${response.statusCode}');
    debugPrint('English Master Verb Forms body: ${response.data}');
    return response;
  }

  // ============================================================
  // CHAPTER QUESTION BANK - FETCH QUESTION AND ANSWER PDF
  // ============================================================

  static Future<Map<String, dynamic>> fetchChapterQuestionBank(
    dynamic chapterId,
  ) async {
    try {
      final response = await DioClient.instance.get(
        '/api/student/chapter-question-bank/${chapterId.toString()}',
        options: Options(
          headers: {
            'Accept': 'application/json',
            'Cache-Control': 'no-cache',
            'Pragma': 'no-cache',
          },
        ),
      );

      final data = response.data;

      if (data is Map) {
        if (data['status'] == true) {
          final bank = data['question_bank'];

          if (bank == null) {
            return {
              'status': true,
              'question_bank': null,
              'message': data['message'] ?? 'No question bank found.',
            };
          }

          return {
            'status': true,
            'question_bank': Map<String, dynamic>.from(bank),
          };
        }

        return {
          'status': false,
          'message': data['message'] ?? 'Failed to load question bank.',
        };
      }

      return {'status': false, 'message': 'Invalid server response.'};
    } catch (e) {
      debugPrint('CHAPTER QUESTION BANK API ERROR: $e');

      return {
        'status': false,
        'message': 'Unable to load Chapter Question Bank. Please try again.',
      };
    }
  }

  static Future<List<dynamic>> fetchMenuContents(
    dynamic chapterId,
    dynamic menuId,
  ) async {
    try {
      final response = await DioClient.instance.get(
        '/api/study/chapter-menu-contents/'
        '${chapterId.toString()}/${menuId.toString()}',
      );

      final data = response.data;

      if (data is Map && data['status'] == true) {
        final contents = data['contents'];

        if (contents is List) {
          return contents.map((item) {
            final Map<String, dynamic> content = Map<String, dynamic>.from(
              item,
            );

            return {
              ...content,
              'note_url': content['files'],
              'title': content['title'],
            };
          }).toList();
        }
      }

      return [];
    } catch (e) {
      debugPrint('FETCH MENU CONTENTS ERROR: $e');
      return [];
    }
  }
}
