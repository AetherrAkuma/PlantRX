import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:8000',
  );

  Future<List<dynamic>> getCrops() async {
    print("ApiService: Fetching crops from $baseUrl/crops...");
    try {
      final response = await http.get(
        Uri.parse("$baseUrl/crops"),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else if (response.statusCode == 503) {
        final errorData = json.decode(response.body);
        throw "MAINTENANCE: ${errorData['detail']}";
      } else {
        throw "Server error: ${response.statusCode}";
      }
    } catch (e) {
      if (e.toString().contains("MAINTENANCE")) rethrow;
      print("ApiService Connection Error: $e");
      throw "Cannot connect to server. Check if the backend is running.";
    }
  }

  Future<Map<String, dynamic>> diagnose(int cropId, String symptomsText) async {
    print("ApiService: Sending diagnosis request to $baseUrl/diagnose...");
    try {
      final response = await http.post(
        Uri.parse("$baseUrl/diagnose"),
        headers: {"Content-Type": "application/json"},
        body: json.encode({
          "crop_id": cropId,
          "symptoms_text": symptomsText,
        }),
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        final errorData = json.decode(response.body);
        final detail = errorData['detail'] ?? "Unknown error";
        print("ApiService Diagnosis Error: $detail");
        return {"error": detail};
      }
    } catch (e) {
      print("ApiService Connection Error: $e");
      return {"error": "Communication failed. Ensure the server is online."};
    }
  }

  Future<void> logHistory({
    required int userId,
    required int cropId,
    required int treatmentId,
    String? amountUsed,
    String? notes,
    String? imagePath,
  }) async {
    try {
      var request = http.MultipartRequest('POST', Uri.parse("$baseUrl/history"));
      request.fields['user_id'] = userId.toString();
      request.fields['crop_id'] = cropId.toString();
      request.fields['treatment_id'] = treatmentId.toString();
      if (amountUsed != null) request.fields['amount_used'] = amountUsed;
      if (notes != null) request.fields['notes'] = notes;

      if (imagePath != null) {
        request.files.add(await http.MultipartFile.fromPath('image', imagePath));
      }

      final response = await request.send();
      if (response.statusCode != 200) {
        print("ApiService: History log failed with status ${response.statusCode}");
      }
    } catch (e) {
      print("ApiService: History log error: $e");
    }
  }

  Future<List<dynamic>> getUserHistory(int userId) async {
    final response = await http.get(Uri.parse("$baseUrl/history/$userId"));
    if (response.statusCode == 200) return json.decode(response.body);
    throw "Failed to fetch farm history";
  }

  Future<bool> updateProfile(String token, String name, String location) async {
    final response = await http.put(
      Uri.parse("$baseUrl/auth/profile"),
      headers: {
        "Content-Type": "application/json",
        "Authorization": "Bearer $token",
      },
      body: json.encode({"full_name": name, "farm_location": location}),
    );
    return response.statusCode == 200;
  }

  Future<Map<String, dynamic>> changePassword(String token, String currentPw, String newPw) async {
    final response = await http.post(
      Uri.parse("$baseUrl/auth/change-password"),
      headers: {
        "Content-Type": "application/json",
        "Authorization": "Bearer $token",
      },
      body: json.encode({
        "current_password": currentPw,
        "new_password": newPw,
      }),
    );

    if (response.statusCode == 200) {
      return {"success": true};
    } else {
      final data = json.decode(response.body);
      return {"success": false, "error": data['detail'] ?? "Failed to change password"};
    }
  }

  Future<List<dynamic>> getDiseases() async {
    final response = await http.get(Uri.parse("$baseUrl/diseases")).timeout(const Duration(seconds: 10));
    if (response.statusCode == 200) return json.decode(response.body);
    throw "Failed to fetch diseases";
  }

  Future<List<dynamic>> getTreatments(int diseaseId) async {
    final response = await http.get(Uri.parse("$baseUrl/diseases/$diseaseId/treatments")).timeout(const Duration(seconds: 10));
    if (response.statusCode == 200) return json.decode(response.body);
    throw "Failed to fetch treatments";
  }

  Future<void> updateHistoryEntry({
    required int historyId,
    String? amountUsed,
    String? notes,
    String? imagePath,
  }) async {
    var request = http.MultipartRequest('PUT', Uri.parse("$baseUrl/history/$historyId"));
    if (amountUsed != null) request.fields['amount_used'] = amountUsed;
    if (notes != null) request.fields['notes'] = notes;
    if (imagePath != null) {
      request.files.add(await http.MultipartFile.fromPath('image', imagePath));
    }
    final response = await request.send();
    if (response.statusCode != 200) throw "Failed to update history entry";
  }

  Future<void> deleteHistoryEntry(int historyId) async {
    final response = await http.delete(Uri.parse("$baseUrl/history/$historyId"));
    if (response.statusCode != 200) throw "Failed to delete history entry";
  }

  // --- AUTH METHODS ---

  Future<Map<String, dynamic>> login(String email, String password) async {
    try {
      final response = await http.post(
        Uri.parse("$baseUrl/auth/login"),
        headers: {"Content-Type": "application/json"},
        body: json.encode({"email": email, "password": password}),
      ).timeout(const Duration(seconds: 10));
      return json.decode(response.body);
    } catch (_) {
      return {"error": "Cannot reach server. Check the URL in settings."};
    }
  }

  Future<Map<String, dynamic>> signup(String name, String email, String password) async {
    try {
      final response = await http.post(
        Uri.parse("$baseUrl/auth/signup"),
        headers: {"Content-Type": "application/json"},
        body: json.encode({"full_name": name, "email": email, "password": password}),
      ).timeout(const Duration(seconds: 10));
      return json.decode(response.body);
    } catch (_) {
      return {"error": "Cannot reach server. Check the URL in settings."};
    }
  }

  // --- ADMIN METHODS ---

  Future<Map<String, dynamic>> getSystemStatus(String token) async {
    final response = await http.get(
      Uri.parse("$baseUrl/admin/status"),
      headers: {"Authorization": "Bearer $token"},
    );
    if (response.statusCode == 200) return json.decode(response.body);
    throw "Failed to fetch system status";
  }

  Future<void> toggleMaintenance(String token, bool enable) async {
    final response = await http.post(
      Uri.parse("$baseUrl/admin/maintenance?enable=$enable"),
      headers: {"Authorization": "Bearer $token"},
    );
    if (response.statusCode != 200) throw "Failed to toggle maintenance";
  }

  Future<List<dynamic>> getUsers(String token) async {
    final response = await http.get(
      Uri.parse("$baseUrl/admin/users"),
      headers: {"Authorization": "Bearer $token"},
    );
    if (response.statusCode == 200) return json.decode(response.body);
    throw "Failed to fetch users";
  }
}
