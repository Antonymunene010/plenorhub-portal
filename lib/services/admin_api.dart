import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as raw_http;

import '../config/api_config.dart';
import 'merchant_auth_service.dart';

final http = _AuthCheckClient(raw_http.Client(), MerchantAuthService());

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
    try {
      return await _buildDashboardFallback();
    } catch (fallbackError) {
      debugPrint('[AdminApi] fetchDashboard fallback failed: $fallbackError');
    }

    final response = await http.get(
      Uri.parse('$_baseUrl/admin/dashboard'),
      headers: _headers,
    );
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return _extractMapData(data);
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

  String _extractResponseError(raw_http.Response response, String fallback) {
    try {
      final body = jsonDecode(response.body);
      if (body is Map) {
        final message = body['message']?.toString();
        final errors = body['errors'];
        if (errors is Map && errors.isNotEmpty) {
          final errorList = <String>[];
          for (final entry in errors.entries) {
            final val = entry.value;
            if (val is List) {
              errorList.addAll(val.map((e) => e.toString()));
            } else if (val != null) {
              errorList.add(val.toString());
            }
          }
          if (errorList.isNotEmpty) {
            return errorList.join('\n');
          }
        }
        if (message != null && message.isNotEmpty) {
          return message;
        }
      }
    } catch (_) {}
    return '$fallback: ${response.statusCode}';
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
    throw Exception(_extractResponseError(response, 'Failed to create merchant'));
  }

  Future<void> updateMerchant(dynamic id, Map<String, dynamic> data) async {
    final response = await http.put(
      Uri.parse('$_baseUrl/admin/merchants/$id'),
      headers: _headers,
      body: jsonEncode(data),
    );
    if (response.statusCode != 200) {
      throw Exception(_extractResponseError(response, 'Failed to update merchant'));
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

  Future<void> permanentlyDeleteMerchant(dynamic id) async {
    final response = await http.delete(
      Uri.parse('$_baseUrl/admin/merchants/$id/permanent'),
      headers: _headers,
    );
    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception(
        'Failed to permanently delete merchant: ${response.statusCode}',
      );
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

  Future<void> cancelInvitation(dynamic id) async {
    final response = await http.delete(
      Uri.parse('$_baseUrl/admin/invitations/$id'),
      headers: _headers,
    );
    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception('Failed to cancel invitation: ${response.statusCode}');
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
  Future<List<Map<String, dynamic>>> fetchOrders({String? status, int? perPage}) async {
    final queryParams = <String, String>{
      if (status != null && status != 'all') 'status': status,
      if (perPage != null) 'per_page': '$perPage',
    };

    final uri = Uri.parse('$_baseUrl/admin/orders')
        .replace(queryParameters: queryParams.isNotEmpty ? queryParams : null);

    final response = await http.get(uri, headers: _headers);
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return _extractListData(data);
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
      return _extractListData(data);
    }

    debugPrint('[AdminApi] fetchShipments fallback: ${response.statusCode}');
    final orders = await fetchOrders(perPage: 200);
    return _buildShipmentsFromOrders(orders, status: status);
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

  Map<String, dynamic> _extractMapData(dynamic body) {
    if (body is Map<String, dynamic>) {
      final data = body['data'];
      if (data is Map) {
        return Map<String, dynamic>.from(data);
      }
      return body;
    }
    return <String, dynamic>{};
  }

  List<Map<String, dynamic>> _extractListData(dynamic body) {
    if (body is Map<String, dynamic>) {
      final data = body['data'];
      if (data is List) {
        return data
            .whereType<Map>()
            .map((item) => Map<String, dynamic>.from(item))
            .toList();
      }
      if (data is Map && data['data'] is List) {
        final nested = data['data'] as List<dynamic>;
        return nested
            .whereType<Map>()
            .map((item) => Map<String, dynamic>.from(item))
            .toList();
      }
    }
    return <Map<String, dynamic>>[];
  }

  Future<Map<String, dynamic>> _buildDashboardFallback() async {
    final merchants = await fetchMerchants();
    final applications = await getMerchantApplicationStats();
    final products = await fetchProducts();
    final orders = await fetchOrders(perPage: 200);

    final completedOrders = orders.where((order) {
      final state = order['state']?.toString();
      return state == 'confirmed' ||
          state == 'processing' ||
          state == 'dispatched' ||
          state == 'delivered';
    }).toList();

    final weekStart = DateTime.now().subtract(Duration(days: DateTime.now().weekday - 1));
    final weeklyOrders = orders.where((order) {
      final createdAt = _parseDate(order['created_at'] ?? order['placed_at']);
      return createdAt != null && !createdAt.isBefore(DateTime(weekStart.year, weekStart.month, weekStart.day));
    }).toList();

    final topMerchants = merchants
        .map((merchant) => {
              'id': merchant['id'],
              'name': merchant['name'],
              'logo_url': merchant['logo_url'],
              'order_count': merchant['orders_count'] ?? merchant['order_count'] ?? 0,
            })
        .toList()
      ..sort((a, b) => (_asInt(b['order_count'])).compareTo(_asInt(a['order_count'])));

    return {
      'merchants': {
        'total': merchants.length,
        'active': merchants.where((m) => m['status'] == 'active').length,
      },
      'applications': {
        'pending': _asInt(applications['pending']),
      },
      'products': {
        'total': products.length,
        'active': products.where((p) => p['status'] == 'active').length,
      },
      'orders': {
        'total': orders.length,
        'pending': orders.where((o) => o['state'] == 'pending').length,
        'monthly': weeklyOrders.length,
      },
      'revenue': {
        'total': completedOrders.fold<double>(0, (sum, order) => sum + _asDouble(order['total_fiat'] ?? order['total_amount'] ?? order['total'])),
        'monthly': weeklyOrders
            .where((order) {
              final state = order['state']?.toString();
              return state == 'confirmed' ||
                  state == 'processing' ||
                  state == 'dispatched' ||
                  state == 'delivered';
            })
            .fold<double>(0, (sum, order) => sum + _asDouble(order['total_fiat'] ?? order['total_amount'] ?? order['total'])),
        'by_month': _buildWeeklyRevenue(orders),
      },
      'top_merchants': topMerchants.take(5).toList(),
    };
  }

  List<Map<String, dynamic>> _buildWeeklyRevenue(List<Map<String, dynamic>> orders) {
    final now = DateTime.now();
    final buckets = <Map<String, dynamic>>[];

    for (int i = 7; i >= 0; i--) {
      final anchor = now.subtract(Duration(days: i * 7));
      final start = DateTime(anchor.year, anchor.month, anchor.day)
          .subtract(Duration(days: anchor.weekday - 1));
      final end = start.add(const Duration(days: 7));

      final bucketOrders = orders.where((order) {
        final createdAt = _parseDate(order['created_at'] ?? order['placed_at']);
        final state = order['state']?.toString();
        final completed = state == 'confirmed' ||
            state == 'processing' ||
            state == 'dispatched' ||
            state == 'delivered';
        return completed && createdAt != null && !createdAt.isBefore(start) && createdAt.isBefore(end);
      }).toList();

      buckets.add({
        'month': '${start.year}-${start.month.toString().padLeft(2, '0')}',
        'label': 'W${_weekNumber(start).toString().padLeft(2, '0')}',
        'week_start': start.toIso8601String().split('T').first,
        'revenue': bucketOrders.fold<double>(0, (sum, order) => sum + _asDouble(order['total_fiat'] ?? order['total_amount'] ?? order['total'])),
        'order_count': bucketOrders.length,
      });
    }

    return buckets;
  }

  List<Map<String, dynamic>> _buildShipmentsFromOrders(List<Map<String, dynamic>> orders, {String? status}) {
    return orders
        .where((order) {
          final state = order['state']?.toString() ?? '';
          if (state != 'dispatched' && state != 'delivered') return false;
          if (status != null && status != 'all' && state != status) return false;
          return true;
        })
        .map(_shipmentFromOrder)
        .toList();
  }

  Map<String, dynamic> _shipmentFromOrder(Map<String, dynamic> order) {
    final shipping = order['shipping'] is Map
        ? Map<String, dynamic>.from(order['shipping'] as Map)
        : <String, dynamic>{};

    return {
      'id': order['id'],
      'order_id': order['id'],
      'order_number': order['order_number'],
      'external_id': order['external_id'],
      'state': order['state'],
      'tracking_number': order['tracking_number'],
      'tracking_url': order['tracking_url'],
      'carrier': order['carrier'],
      'label_url': order['label_url'],
      'shipping': shipping,
      'subtotal_fiat': order['subtotal_fiat'],
      'shipping_fee': order['shipping_fee'],
      'total_fiat': order['total_fiat'],
      'total_amount': order['total_amount'] ?? order['total'],
      'item_name': order['item_name'],
      'items_count': order['items_count'] ?? ((order['items'] as List?)?.length ?? 0),
      'items': order['items'] is List ? List<Map<String, dynamic>>.from(order['items']) : <Map<String, dynamic>>[],
      'merchant': order['merchant'] is Map ? Map<String, dynamic>.from(order['merchant'] as Map) : null,
      'customer': order['customer'] is Map ? Map<String, dynamic>.from(order['customer'] as Map) : {
        'id': null,
        'name': shipping['name'],
        'handle': null,
      },
      'created_at': order['created_at'] ?? order['placed_at'],
      'updated_at': order['updated_at'] ?? order['created_at'] ?? order['placed_at'],
    };
  }

  DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString())?.toLocal();
  }

  double _asDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  int _asInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  int _weekNumber(DateTime date) {
    final firstDayOfYear = DateTime(date.year, 1, 1);
    final daysOffset = firstDayOfYear.weekday - 1;
    final firstWeekStart = firstDayOfYear.subtract(Duration(days: daysOffset));
    return ((date.difference(firstWeekStart).inDays) / 7).floor() + 1;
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

  // ========== Disputes Arbitration ==========
  Future<List<Map<String, dynamic>>> fetchDisputes({String? status}) async {
    final queryParams = <String, String>{
      if (status != null && status != 'all') 'status': status,
    };
    final uri = Uri.parse('$_baseUrl/admin/disputes')
        .replace(queryParameters: queryParams.isNotEmpty ? queryParams : null);
    final response = await http.get(uri, headers: _headers);
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return _extractListData(data);
    }
    throw Exception('Failed to load disputes: ${response.statusCode}');
  }

  Future<Map<String, dynamic>> fetchDisputeDetail(int disputeId) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/admin/disputes/$disputeId'),
      headers: _headers,
    );
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return _extractMapData(data);
    }
    throw Exception('Failed to load dispute details: ${response.statusCode}');
  }

  Future<Map<String, dynamic>> arbitrateDispute(int disputeId, {required String decision, required String notes}) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/admin/disputes/$disputeId/arbitrate'),
      headers: _headers,
      body: jsonEncode({
        'decision': decision,
        'notes': notes,
      }),
    );
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    try {
      final body = jsonDecode(response.body);
      if (body is Map && body.containsKey('message')) {
        throw Exception(body['message']);
      }
    } catch (_) {}
    throw Exception('Failed to run arbitration: ${response.statusCode}');
  }

  // ========== Platform Users Management ==========
  Future<List<Map<String, dynamic>>> fetchPlatformUsers({
    String? search,
    String? status,
    bool isAdmin = true,
  }) async {
    final queryParams = <String, String>{
      if (search != null && search.isNotEmpty) 'search': search,
      if (status != null && status != 'all') 'status': status,
      if (isAdmin) 'is_admin': 'true',
    };

    final uri = Uri.parse('$_baseUrl/admin/users')
        .replace(queryParameters: queryParams.isNotEmpty ? queryParams : null);

    final response = await http.get(uri, headers: _headers);
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return _extractListData(data);
    }
    throw Exception('Failed to load users: ${response.statusCode}');
  }

  Future<Map<String, dynamic>> createPlatformUser(Map<String, dynamic> data) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/admin/users'),
      headers: _headers,
      body: jsonEncode(data),
    );
    if (response.statusCode == 200 || response.statusCode == 201) {
      final body = jsonDecode(response.body);
      return _extractMapData(body);
    }
    throw Exception(_extractResponseError(response, 'Failed to create user'));
  }

  Future<void> updatePlatformUser(String id, Map<String, dynamic> data) async {
    final response = await http.put(
      Uri.parse('$_baseUrl/admin/users/$id'),
      headers: _headers,
      body: jsonEncode(data),
    );
    if (response.statusCode != 200) {
      throw Exception('Failed to update user: ${response.statusCode}');
    }
  }

  Future<void> resetPlatformUserPassword(String id, String password) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/admin/users/$id/reset-password'),
      headers: _headers,
      body: jsonEncode({'password': password}),
    );
    if (response.statusCode != 200) {
      throw Exception('Failed to reset password: ${response.statusCode}');
    }
  }

  Future<void> assignPlatformUserRole(String id, String role, {String? clientId}) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/admin/users/$id/role'),
      headers: _headers,
      body: jsonEncode({
        'role': role,
        if (clientId != null) 'client_id': clientId,
      }),
    );
    if (response.statusCode != 200) {
      throw Exception('Failed to assign user role: ${response.statusCode}');
    }
  }

  Future<void> revokePlatformUser(String id) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/admin/users/$id/revoke'),
      headers: _headers,
    );
    if (response.statusCode != 200) {
      throw Exception('Failed to revoke user access: ${response.statusCode}');
    }
  }

  Future<void> deletePlatformUser(String id) async {
    final response = await http.delete(
      Uri.parse('$_baseUrl/admin/users/$id'),
      headers: _headers,
    );
    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception('Failed to delete user: ${response.statusCode}');
    }
  }

  // ========== Roles & Permissions Matrix ==========
  Future<Map<String, dynamic>> fetchRolesMatrix() async {
    final response = await http.get(
      Uri.parse('$_baseUrl/admin/roles/matrix'),
      headers: _headers,
    );
    if (response.statusCode == 200) {
      final body = jsonDecode(response.body);
      return body is Map<String, dynamic> ? body : <String, dynamic>{};
    }
    throw Exception('Failed to load role matrix: ${response.statusCode}');
  }

  Future<void> updateRolePermissions(String role, List<String> permissions) async {
    final response = await http.put(
      Uri.parse('$_baseUrl/admin/roles/$role/permissions'),
      headers: _headers,
      body: jsonEncode({'permissions': permissions}),
    );
    if (response.statusCode != 200) {
      throw Exception(_extractResponseError(response, 'Failed to update role permissions'));
    }
  }

  Future<void> resetRolePermissions(String role) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/admin/roles/$role/reset'),
      headers: _headers,
    );
    if (response.statusCode != 200) {
      throw Exception('Failed to reset role permissions: ${response.statusCode}');
    }
  }
}

class _AuthCheckClient extends raw_http.BaseClient {
  _AuthCheckClient(this._inner, this._authService);
  final raw_http.Client _inner;
  final MerchantAuthService _authService;

  @override
  Future<raw_http.StreamedResponse> send(raw_http.BaseRequest request) async {
    final response = await _inner.send(request);
    if (response.statusCode == 401) {
      await _authService.handleAuthFailure();
    }
    return response;
  }
}
