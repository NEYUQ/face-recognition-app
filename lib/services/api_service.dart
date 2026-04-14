import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config.dart';
import '../models/checkin_result.dart';
import '../models/checkin_history.dart';

/// Service for communicating with the FastAPI backend.
class ApiService extends ChangeNotifier {
  late Dio _dio;
  String _baseUrl = AppConfig.defaultApiBaseUrl;
  bool _isConnected = false;

  String get baseUrl => _baseUrl;
  bool get isConnected => _isConnected;

  ApiService() {
    _dio = Dio(BaseOptions(
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 30),
      sendTimeout: const Duration(seconds: 30),
    ));
    _loadBaseUrl();
  }

  Future<void> _loadBaseUrl() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('api_base_url');
    if (saved != null && saved.isNotEmpty) {
      _baseUrl = saved;
    }
    _dio.options.baseUrl = _baseUrl;
    notifyListeners();
  }

  Future<void> setBaseUrl(String url) async {
    _baseUrl = url.endsWith('/') ? url.substring(0, url.length - 1) : url;
    _dio.options.baseUrl = _baseUrl;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('api_base_url', _baseUrl);
    notifyListeners();
  }

  /// Check connectivity to the backend.
  Future<bool> checkConnection() async {
    try {
      final response = await _dio.get('/');
      _isConnected = response.statusCode == 200;
    } catch (_) {
      _isConnected = false;
    }
    notifyListeners();
    return _isConnected;
  }

  /// POST /api/checkin — upload face image for check-in.
  Future<CheckinResult> checkin(File imageFile) async {
    final formData = FormData.fromMap({
      'image': await MultipartFile.fromFile(
        imageFile.path,
        filename: 'checkin_${DateTime.now().millisecondsSinceEpoch}.jpg',
      ),
    });

    final response = await _dio.post(
      '/api/checkin',
      data: formData,
    );

    return CheckinResult.fromJson(response.data);
  }

  /// GET /api/checkin/history — fetch check-in history.
  Future<CheckinHistoryResponse> getHistory({
    int limit = 50,
    String? employeeId,
  }) async {
    final queryParams = <String, dynamic>{'limit': limit};
    if (employeeId != null && employeeId.isNotEmpty) {
      queryParams['employee_id'] = employeeId;
    }

    final response = await _dio.get(
      '/api/checkin/history',
      queryParameters: queryParams,
    );

    return CheckinHistoryResponse.fromJson(response.data);
  }
}
