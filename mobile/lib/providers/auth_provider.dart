import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';

class AuthProvider with ChangeNotifier {
  String? _token;
  String? _userName;
  String? _role;
  int? _userId;
  String? _farmLocation;
  bool _isLoading = false;
  String? _error;

  String? get token => _token;
  String? get userName => _userName;
  String? get farmLocation => _farmLocation;
  String? get role => _role;
  int? get userId => _userId;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isAuthenticated => _token != null;
  bool get isAdmin => _role == 'admin';

  AuthProvider() {
    _loadStoredAuth();
  }

  Future<void> _loadStoredAuth() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString('token');
    _userName = prefs.getString('userName');
    _role = prefs.getString('role');
    _userId = prefs.getInt('userId');
    _farmLocation = prefs.getString('farm_location');
    notifyListeners();
  }

  Future<bool> login(String email, String password) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final response = await http.post(
        Uri.parse("${ApiService.baseUrl}/auth/login"),
        headers: {"Content-Type": "application/json"},
        body: json.encode({"email": email, "password": password}),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        _token = data['access_token'];
        _userName = data['full_name'];
        _role = data['role'];
        _userId = data['user_id'];
        _farmLocation = data['farm_location'];
        await _saveToPrefs();
        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        final data = json.decode(response.body);
        _error = data['detail'] ?? "Login failed";
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _error = "Cannot reach server. Check the URL in .env and rebuild.";
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> signup(String name, String email, String password) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final response = await http.post(
        Uri.parse("${ApiService.baseUrl}/auth/signup"),
        headers: {"Content-Type": "application/json"},
        body: json.encode({"full_name": name, "email": email, "password": password}),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        _token = data['access_token'];
        _userName = data['full_name'];
        _role = data['role'];
        _userId = data['user_id'];
        _farmLocation = data['farm_location'];
        await _saveToPrefs();
        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        final data = json.decode(response.body);
        _error = data['detail'] ?? "Signup failed";
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _error = "Cannot reach server. Check the URL in .env and rebuild.";
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> updateProfileLocally(String name, String location) async {
    _userName = name;
    _farmLocation = location;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_name', name);
    await prefs.setString('farm_location', location);
    notifyListeners();
  }

  Future<void> logout() async {
    _token = null;
    _userName = null;
    _role = null;
    _userId = null;
    _farmLocation = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    notifyListeners();
  }

  Future<void> _saveToPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', _token!);
    await prefs.setString('userName', _userName!);
    await prefs.setString('role', _role!);
    await prefs.setInt('userId', _userId!);
    if (_farmLocation != null) await prefs.setString('farm_location', _farmLocation!);
  }
}
