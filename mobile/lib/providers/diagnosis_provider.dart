import 'package:flutter/material.dart';
import '../services/api_service.dart';

class DiagnosisProvider with ChangeNotifier {
  final ApiService _apiService = ApiService();
  
  List<dynamic> _crops = [];
  Map<String, dynamic>? _lastResult;
  bool _isLoading = false;
  String? _error;

  List<dynamic> get crops => _crops;
  Map<String, dynamic>? get lastResult => _lastResult;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> fetchCrops() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _crops = await _apiService.getCrops();
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> performDiagnosis(int cropId, String symptoms) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final result = await _apiService.diagnose(cropId, symptoms);
      if (result.containsKey('error')) {
        _error = result['error'];
        _lastResult = null;
      } else {
        _lastResult = result;
      }
    } catch (e) {
      _error = "An unexpected error occurred.";
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void reset() {
    _lastResult = null;
    _error = null;
    notifyListeners();
  }
}
