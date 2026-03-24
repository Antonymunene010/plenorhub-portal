import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import 'merchant_auth_service.dart';

/// API service for PlenorHub admin operations
class AdminApi {
  AdminApi._();
  static final AdminApi instance = AdminApi._();

  final _authService = MerchantAuthService();

  Map<String, String> get _headers {
    final session = _authService.currentSession;
    final token = session?.token;
    // Validate token format (JWT has 3 parts separated by dots)
    final isValidToken = token != null && token.split('.').length == 3;
    return {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      if (isValidToken) 'Authorization': 'Bearer $token',
    };
  }

  String get _baseUrl => ApiConfig.baseUrl;

  // ========== Dashboard ==========
  Future<Map<String, dynamic>> fetchDashboard() async {
    final response = await http.get(
      Uri.parse('$_baseUrl/admin/dashboard'),
      headers: _headers,
    );
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['data'] ?? data;
    }
    throw Exception('Failed to load dashboard: ${response.statusCode}');
  }

  // ========== Merchants ==========
  Future<List<Map<String, dynamic>>> fetchMerchants({
    String? search,
    String? status,
  }) async {
    final queryParams = <String, String>{
      if (search != null && search.isNotEmpty) 'search': search,
      if (status != null && status != 'all') 'status': status,
    };

    final uri = Uri.parse('$_baseUrl/admin/merchants')
        .replace(queryParameters: queryParams.isNotEmpty ? queryParams : null);

    final response = await http.get(uri, headers: _headers);
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return List<Map<String, dynamic>>.from(data['data'] ?? []);
    }
    throw Exception('Failed to load merchants: ${response.statusCode}');
  }

  Future<Map<String, dynamic>> createMerchant(Map<String, dynamic> data) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/admin/merchants'),
      headers: _headers,
      body: jsonEncode(data),
    );
    if (response.statusCode == 200 || response.statusCode == 201) {
      return jsonDecode(response.body);
    }
    throw Exception('Failed to create merchant: ${response.statusCode}');
  }

  Future<void> updateMerchant(dynamic id, Map<String, dynamic> data) async {
    final response = await http.put(
      Uri.parse('$_baseUrl/admin/merchants/$id'),
      headers: _headers,
      body: jsonEncode(data),
    );
    if (response.statusCode != 200) {
      throw Exception('Failed to update merchant: ${response.statusCode}');
    }
  }

  Future<void> deleteMerchant(dynamic id) async {
    final response = await http.delete(
      Uri.parse('$_baseUrl/admin/merchants/$id'),
      headers: _headers,
    );
    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception('Failed to delete merchant: ${response.statusCode}');
    }
  }

  Future<void> suspendMerchant(dynamic id) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/admin/merchants/$id/suspend'),
      headers: _headers,
    );
    if (response.statusCode != 200) {
      throw Exception('Failed to suspend merchant: ${response.statusCode}');
    }
  }

  Future<void> restoreMerchant(dynamic id) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/admin/merchants/$id/restore'),
      headers: _headers,
    );
    if (response.statusCode != 200) {
      throw Exception('Failed to restore merchant: ${response.statusCode}');
    }
  }

  Future<void> inviteMerchant({required String email}) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/admin/merchants/invite'),
      headers: _headers,
      body: jsonEncode({'email': email}),
    );
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception('Failed to invite merchant: ${response.statusCode}');
    }
  }

  Future<Map<String, dynamic>> fetchMerchantDashboard(dynamic merchantId) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/admin/merchants/$merchantId/stats'),
      headers: _headers,
    );
    if (response.statusCode == 200) {
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      // Unwrap 'data' envelope so callers get product_count, order_count, etc. directly
      final data = body['data'];
      if (data is Map) return Map<String, dynamic>.from(data);
      return body;
    }
    throw Exception('Failed to load merchant stats: ${response.statusCode}');
  }

  // ========== Merchant Applications ==========
  Future<List<Map<String, dynamic>>> fetchMerchantApplications({
    String? status,
  }) async {
    final queryParams = <String, String>{
      if (status != null && status != 'all') 'status': status,
    };

    final uri = Uri.parse('$_baseUrl/admin/merchant-applications')
        .replace(queryParameters: queryParams.isNotEmpty ? queryParams : null);

    final response = await http.get(uri, headers: _headers);
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return List<Map<String, dynamic>>.from(data['data'] ?? []);
    }
    throw Exception('Failed to load applications: ${response.statusCode}');
  }

  Future<Map<String, dynamic>> getMerchantApplicationStats() async {
    final response = await http.get(
      Uri.parse('$_baseUrl/admin/merchant-applications/stats'),
      headers: _headers,
    );
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['data'] ?? data;
    }
    // Return default stats if endpoint doesn't exist
    return {'pending': 0, 'approved': 0, 'rejected': 0};
  }

  Future<void> approveMerchantApplication(
    int id, {
    String? role,
    List<String>? categories,
    String? category,
  }) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/admin/merchant-applications/$id/approve'),
      headers: _headers,
      body: jsonEncode({
        if (role != null) 'role': role,
        if (categories != null) 'categories': categories,
        if (category != null) 'category': category,
      }),
    );
    if (response.statusCode == 401) {
      await _authService.handleAuthFailure();
      throw Exception('Session expired. Please log in again.');
    }
    if (response.statusCode != 200) {
      final body = jsonDecode(response.body);
      throw Exception(body['message'] ?? 'Failed to approve application: ${response.statusCode}');
    }
  }

  Future<void> rejectMerchantApplication(int id, {required String reason}) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/admin/merchant-applications/$id/reject'),
      headers: _headers,
      body: jsonEncode({'reason': reason}),
    );
    if (response.statusCode == 401) {
      await _authService.handleAuthFailure();
      throw Exception('Session expired. Please log in again.');
    }
    if (response.statusCode != 200) {
      final body = jsonDecode(response.body);
      throw Exception(body['message'] ?? 'Failed to reject application: ${response.statusCode}');
    }
  }

  // ========== Categories ==========
  Future<List<Map<String, dynamic>>> fetchCategories() async {
    final response = await http.get(
      Uri.parse('$_baseUrl/admin/categories'),
      headers: _headers,
    );
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return List<Map<String, dynamic>>.from(data['data'] ?? data);
    }
    throw Exception('Failed to load categories: ${response.statusCode}');
  }

  Future<void> createCategory(Map<String, dynamic> data) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/admin/categories'),
      headers: _headers,
      body: jsonEncode(data),
    );
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception('Failed to create category: ${response.statusCode}');
    }
  }

  Future<void> updateCategory(int id, Map<String, dynamic> data) async {
    final response = await http.put(
      Uri.parse('$_baseUrl/admin/categories/$id'),
      headers: _headers,
      body: jsonEncode(data),
    );
    if (response.statusCode != 200) {
      throw Exception('Failed to update category: ${response.statusCode}');
    }
  }

  Future<void> deleteCategory(int id) async {
    final response = await http.delete(
      Uri.parse('$_baseUrl/admin/categories/$id'),
      headers: _headers,
    );
    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception('Failed to delete category: ${response.statusCode}');
    }
  }

  // ========== Products ==========
  Future<List<Map<String, dynamic>>> fetchProducts({
    String? search,
    int? merchantId,
    String? status,
  }) async {
    final queryParams = <String, String>{
      if (search != null && search.isNotEmpty) 'search': search,
      if (merchantId != null) 'merchant_id': merchantId.toString(),
      if (status != null && status != 'all') 'status': status,
    };

    final uri = Uri.parse('$_baseUrl/admin/products')
        .replace(queryParameters: queryParams.isNotEmpty ? queryParams : null);

    final response = await http.get(uri, headers: _headers);
    if (response.statusCode == 200) {
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      // Handle paginated response: {data: [...], meta: {...}}
      // Use Map.from() for dart2js compatibility instead of direct List<Map> cast
      final raw = body['data'];
      if (raw is List) {
        return raw
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
      return [];
    }
    throw Exception('Failed to load products: ${response.statusCode} - ${response.body.substring(0, response.body.length.clamp(0, 200))}');
  }

  Future<List<Map<String, dynamic>>> fetchMerchantProducts({int? merchantId}) async {
    return fetchProducts(merchantId: merchantId);
  }

  // ========== Orders ==========
  Future<List<Map<String, dynamic>>> fetchOrders({String? status}) async {
    final queryParams = <String, String>{
      if (status != null && status != 'all') 'status': status,
    };

    final uri = Uri.parse('$_baseUrl/kmall/orders')
        .replace(queryParameters: queryParams.isNotEmpty ? queryParams : null);

    final response = await http.get(uri, headers: _headers);
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return List<Map<String, dynamic>>.from(data['data'] ?? []);
    }
    throw Exception('Failed to load orders: ${response.statusCode}');
  }

  // ========== Shipments ==========
  Future<List<Map<String, dynamic>>> fetchShipments({String? status}) async {
    final uri = Uri.parse('$_baseUrl/admin/shipments').replace(
      queryParameters: status != null && status.isNotEmpty && status != 'all'
          ? {'status': status}
          : null,
    );

    final response = await http.get(
      uri,
      headers: _headers,
    );
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      // Handle paginated response: {data: {data: [...], ...}} or {data: [...]} 
      final responseData = data['data'];
      if (responseData is List) {
        return List<Map<String, dynamic>>.from(responseData);
      } else if (responseData is Map && responseData['data'] is List) {
        // Paginated response with nested data
        return List<Map<String, dynamic>>.from(responseData['data'] ?? []);
      }
      return [];
    }
    throw Exception('Failed to load shipments: ${response.statusCode}');
  }

  Future<void> updateShipmentStatus(int id, String status) async {
    final response = await http.put(
      Uri.parse('$_baseUrl/admin/shipments/$id'),
      headers: _headers,
      body: jsonEncode({'status': status}),
    );
    if (response.statusCode != 200) {
      throw Exception('Failed to update shipment: ${response.statusCode}');
    }
  }

  Future<void> updateShipment(
    int id, {
    String? carrier,
    String? trackingNumber,
  }) async {
    final response = await http.put(
      Uri.parse('$_baseUrl/admin/shipments/$id'),
      headers: _headers,
      body: jsonEncode({
        if (carrier != null) 'carrier': carrier,
        if (trackingNumber != null) 'tracking_number': trackingNumber,
      }),
    );
    if (response.statusCode != 200) {
      throw Exception('Failed to update shipment: ${response.statusCode}');
    }
  }
  // ========== Email Settings ==========

  /// Get all app settings grouped by category.
  /// Returns: { "email": [...], "checkout": [...], ... }
  /// Mirrors the proven BigK admin fetchAppSettings pattern.
  Future<Map<String, dynamic>> fetchAppSettings() async {
    final response = await http.get(
      Uri.parse('$_baseUrl/admin/settings'),
      headers: _headers,
    );
    if (response.statusCode == 200) {
      final body = jsonDecode(response.body);
      final rawData = body['data'];
      if (rawData == null) return {};
      if (rawData is Map) {
        // Deep convert the nested structure
        final result = <String, dynamic>{};
        for (final entry in rawData.entries) {
          final key = entry.key.toString();
          final value = entry.value;
          if (value is List) {
            result[key] = value.map((item) {
              if (item is Map) {
                return Map<String, dynamic>.from(item);
              }
              return item;
            }).toList();
          } else {
            result[key] = value;
          }
        }
        return result;
      }
      return {};
    }
    throw Exception('Failed to load settings: ${response.statusCode}');
  }

  /// Update a single app setting by key.
  Future<void> updateAppSetting(String key, String value) async {
    final response = await http.put(
      Uri.parse('$_baseUrl/admin/settings/$key'),
      headers: _headers,
      body: jsonEncode({'value': value}),
    );
    if (response.statusCode != 200) {
      throw Exception('Failed to update setting: ${response.statusCode}');
    }
  }

  // ========== Payouts ==========

  /// Fetch merchant payout requests
  Future<List<Map<String, dynamic>>> fetchMerchantPayouts({String? status}) async {
    final queryParams = <String, String>{
      if (status != null) 'status': status,
    };
    final uri = Uri.parse('$_baseUrl/admin/payouts')
        .replace(queryParameters: queryParams.isNotEmpty ? queryParams : null);
    final response = await http.get(uri, headers: _headers);
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return List<Map<String, dynamic>>.from(data['data'] ?? []);
    }
    debugPrint('[AdminApi] fetchMerchantPayouts error: ${response.statusCode}');
    return [];
  }

  /// Get payout statistics
  Future<Map<String, dynamic>> fetchPayoutStats() async {
    final response = await http.get(Uri.parse('$_baseUrl/admin/payouts/stats'), headers: _headers);
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['data'] ?? data;
    }
    debugPrint('[AdminApi] fetchPayoutStats error: ${response.statusCode}');
    return {};
  }

  /// Approve a payout request
  Future<Map<String, dynamic>> approvePayout(int payoutId) async {
    final response = await http.post(Uri.parse('$_baseUrl/admin/payouts/$payoutId/approve'), headers: _headers);
    if (response.statusCode == 200) return jsonDecode(response.body);
    debugPrint('[AdminApi] approvePayout error: ${response.statusCode}');
    throw Exception('Failed to approve payout: ${response.statusCode}');
  }

  /// Reject a payout request
  Future<Map<String, dynamic>> rejectPayout(int payoutId, {String? reason}) async {
    final body = <String, dynamic>{};
    if (reason != null && reason.isNotEmpty) body['reason'] = reason;
    final response = await http.post(
      Uri.parse('$_baseUrl/admin/payouts/$payoutId/reject'),
      headers: _headers,
      body: jsonEncode(body),
    );
    if (response.statusCode == 200) return jsonDecode(response.body);
    debugPrint('[AdminApi] rejectPayout error: ${response.statusCode}');
    throw Exception('Failed to reject payout: ${response.statusCode}');
  }
}
