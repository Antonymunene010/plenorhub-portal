import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:universal_html/html.dart' as html;

/// Service for importing merchant data from Wix
class WixImportService {
  static final WixImportService _instance = WixImportService._internal();
  factory WixImportService() => _instance;
  WixImportService._internal();

  /// Base URL for API - use environment or fallback to localhost
  /// In production, this should be your deployed server URL
  String get _baseUrl {
    // Try to get from window.location for web, fallback to localhost
    return const String.fromEnvironment('API_BASE_URL', defaultValue: 'http://localhost:8000/api/v1');
  }

  /// Get headers with authorization
  Map<String, String> _headers(String? token) {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  /// Get the current Wix connection status
  Future<Map<String, dynamic>?> getConnectionStatus(String token) async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/wix/status'),
        headers: _headers(token),
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      }
      return null;
    } catch (e) {
      debugPrint('[WixImportService] getConnectionStatus error: $e');
      return null;
    }
  }

  /// Initiate Wix OAuth flow
  Future<String?> initiateAuth(String token) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/wix/auth/init'),
        headers: _headers(token),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data['auth_url'] as String?;
      }
      debugPrint('[WixImportService] initiateAuth failed: ${response.body}');
      return null;
    } catch (e) {
      debugPrint('[WixImportService] initiateAuth error: $e');
      return null;
    }
  }

  /// Open Wix OAuth in browser
  Future<bool> openWixAuth(String token) async {
    final authUrl = await initiateAuth(token);
    if (authUrl == null) return false;

    // Use html.window.open for web compatibility
    html.window.open(authUrl, '_blank');
    return true;
  }

  /// Fetch site data from connected Wix site
  Future<Map<String, dynamic>?> fetchSiteData(String token) async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/wix/site'),
        headers: _headers(token),
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      }
      return null;
    } catch (e) {
      debugPrint('[WixImportService] fetchSiteData error: $e');
      return null;
    }
  }

  /// Import data from connected Wix site
  Future<Map<String, dynamic>?> importFromWix({
    required String token,
    required String type,
    bool preview = true,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/merchant/import/wix'),
        headers: _headers(token),
        body: json.encode({
          'type': type,
          'preview': preview,
        }),
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      }
      debugPrint('[WixImportService] importFromWix failed: ${response.body}');
      return null;
    } catch (e) {
      debugPrint('[WixImportService] importFromWix error: $e');
      return null;
    }
  }

  /// Disconnect Wix site
  Future<bool> disconnect(String token) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/wix/disconnect'),
        headers: _headers(token),
      );
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('[WixImportService] disconnect error: $e');
      return false;
    }
  }
}
