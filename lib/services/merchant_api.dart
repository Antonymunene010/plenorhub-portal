import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../config/api_config.dart';
import 'merchant_auth_service.dart';

/// API client for merchant portal
/// Uses /kmall/merchant/{merchantId}/ endpoints (same as admin dashboard)
class MerchantApi {
  static final MerchantApi _instance = MerchantApi._internal();
  factory MerchantApi() => _instance;
  MerchantApi._internal();

  static MerchantApi get instance => _instance;

  final MerchantAuthService _authService = MerchantAuthService();

  /// Get merchant ID from current session
  int? get _merchantId => _authService.merchantId;

  /// Get auth headers
  Map<String, String> get _headers => {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
    if (_authService.currentSession != null)
      'Authorization': 'Bearer ${_authService.currentSession!.token}',
  };

  /// Get merchant base path
  String get _merchantPath {
    final id = _merchantId;
    if (id == null) throw Exception('Not authenticated');
    return '/kmall/merchant/$id';
  }

  /// Generic GET request
  Future<Map<String, dynamic>> _get(String path, {Map<String, String>? queryParams}) async {
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}$path').replace(queryParameters: queryParams);
      debugPrint('[MerchantApi] GET $uri');
      final response = await http.get(uri, headers: _headers).timeout(const Duration(seconds: 30));
      
      debugPrint('[MerchantApi] Response: ${response.statusCode}');
      
      if (response.statusCode == 401) {
        await _authService.handleAuthFailure();
        throw Exception('Session expired');
      }
      
      if (response.statusCode != 200) {
        debugPrint('[MerchantApi] Error body: ${response.body}');
        throw Exception('Request failed: ${response.statusCode}');
      }
      
      return jsonDecode(response.body) as Map<String, dynamic>;
    } catch (e) {
      debugPrint('[MerchantApi] GET $path error: $e');
      rethrow;
    }
  }

  /// Generic POST request
  Future<Map<String, dynamic>> _post(String path, {Map<String, dynamic>? body}) async {
    try {
      debugPrint('[MerchantApi] POST ${ApiConfig.baseUrl}$path');
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}$path'),
        headers: _headers,
        body: body != null ? jsonEncode(body) : null,
      ).timeout(const Duration(seconds: 30));
      
      if (response.statusCode == 401) {
        await _authService.handleAuthFailure();
        throw Exception('Session expired');
      }
      
      if (response.statusCode != 200 && response.statusCode != 201) {
        debugPrint('[MerchantApi] Error body: ${response.body}');
        throw Exception('Request failed: ${response.statusCode}');
      }
      
      return jsonDecode(response.body) as Map<String, dynamic>;
    } catch (e) {
      debugPrint('[MerchantApi] POST $path error: $e');
      rethrow;
    }
  }

  /// Generic PUT request
  Future<Map<String, dynamic>> _put(String path, {Map<String, dynamic>? body}) async {
    try {
      debugPrint('[MerchantApi] PUT ${ApiConfig.baseUrl}$path');
      final response = await http.put(
        Uri.parse('${ApiConfig.baseUrl}$path'),
        headers: _headers,
        body: body != null ? jsonEncode(body) : null,
      ).timeout(const Duration(seconds: 30));
      
      if (response.statusCode == 401) {
        await _authService.handleAuthFailure();
        throw Exception('Session expired');
      }
      
      if (response.statusCode != 200) {
        debugPrint('[MerchantApi] Error body: ${response.body}');
        throw Exception('Request failed: ${response.statusCode}');
      }
      
      return jsonDecode(response.body) as Map<String, dynamic>;
    } catch (e) {
      debugPrint('[MerchantApi] PUT $path error: $e');
      rethrow;
    }
  }

  /// Generic DELETE request
  Future<void> _delete(String path) async {
    try {
      final response = await http.delete(
        Uri.parse('${ApiConfig.baseUrl}$path'),
        headers: _headers,
      ).timeout(const Duration(seconds: 30));
      
      if (response.statusCode == 401) {
        await _authService.handleAuthFailure();
        throw Exception('Session expired');
      }
      
      if (response.statusCode != 200 && response.statusCode != 204) {
        throw Exception('Request failed: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('[MerchantApi] DELETE $path error: $e');
      rethrow;
    }
  }

  // ============ CATEGORIES ============
  
  Future<List<Map<String, dynamic>>> fetchCategories() async {
    final response = await _get('/categories');
    final data = response['data'] as List<dynamic>? ?? [];
    return data.map((e) => e as Map<String, dynamic>).toList();
  }

  /// Fetch supported currencies
  Future<List<Map<String, dynamic>>> fetchSupportedCurrencies() async {
    // Uses the public unified endpoint
    final response = await _get('/currencies');
    final data = response['data'] as List<dynamic>? ?? [];
    return data.map((e) => e as Map<String, dynamic>).toList();
  }

  // ============ DASHBOARD ============

  /// Fetch merchant dashboard overview
  Future<Map<String, dynamic>> fetchDashboardOverview() async {
    final response = await _get('$_merchantPath/dashboard');
    return response['data'] as Map<String, dynamic>? ?? response;
  }

  // ============ PRODUCTS ============

  /// Fetch merchant products
  Future<List<Map<String, dynamic>>> fetchProducts({String? search, String? status}) async {
    final queryParams = <String, String>{};
    if (search != null && search.isNotEmpty) queryParams['search'] = search;
    if (status != null && status.isNotEmpty) queryParams['status'] = status;
    
    final response = await _get('$_merchantPath/products', queryParams: queryParams.isEmpty ? null : queryParams);
    final data = response['data'] as List<dynamic>? ?? response['products'] as List<dynamic>? ?? [];
    return data.map((e) => e as Map<String, dynamic>).toList();
  }

  /// Create a new product
  Future<Map<String, dynamic>> createProduct(Map<String, dynamic> data) async {
    final response = await _post('$_merchantPath/products', body: data);
    return response['data'] as Map<String, dynamic>? ?? response['product'] as Map<String, dynamic>? ?? {};
  }

  /// Create a new product with image upload in a single request
  Future<Map<String, dynamic>> createProductWithImage({
    required String name,
    required double price,
    required int inventory,
    String? description,
    String? category,
    String? status,
    List<int>? imageBytes,
    String? imageName,
    // Shipping fields
    bool isPhysical = true,
    double? weight,
    String? weightUnit,
    double? length,
    double? width,
    double? height,
    String? dimensionUnit,
  }) async {
    try {
      final token = _authService.currentSession?.token;
      if (token == null) throw Exception('Not authenticated');
      
      final mId = _merchantId;
      if (mId == null) throw Exception('No merchant ID');
      
      final uri = Uri.parse('${ApiConfig.baseUrl}$_merchantPath/products');
      debugPrint('[MerchantApi] POST (multipart) $uri');
      
      final request = http.MultipartRequest('POST', uri);
      request.headers['Authorization'] = 'Bearer $token';
      request.headers['Accept'] = 'application/json';
      
      // Add fields
      request.fields['name'] = name;
      request.fields['price'] = price.toString();
      request.fields['inventory'] = inventory.toString();
      if (description != null && description.isNotEmpty) {
        request.fields['description'] = description;
      }
      if (category != null && category.isNotEmpty) {
        request.fields['category'] = category;
      }
      if (status != null) {
        request.fields['status'] = status;
      }
      
      // Shipping fields
      request.fields['is_physical'] = isPhysical.toString();
      if (isPhysical) {
        if (weight != null) request.fields['weight'] = weight.toString();
        if (weightUnit != null) request.fields['weight_unit'] = weightUnit;
        if (length != null) request.fields['length'] = length.toString();
        if (width != null) request.fields['width'] = width.toString();
        if (height != null) request.fields['height'] = height.toString();
        if (dimensionUnit != null) request.fields['dimension_unit'] = dimensionUnit;
      }
      
      // Add image if provided
      if (imageBytes != null && imageName != null) {
        String contentType = 'application/octet-stream';
        final ext = imageName.split('.').last.toLowerCase();
        if (ext == 'jpg' || ext == 'jpeg') {
          contentType = 'image/jpeg';
        } else if (ext == 'png') {
          contentType = 'image/png';
        } else if (ext == 'gif') {
          contentType = 'image/gif';
        } else if (ext == 'webp') {
          contentType = 'image/webp';
        }
        
        request.files.add(http.MultipartFile.fromBytes(
          'image',
          imageBytes,
          filename: imageName,
          contentType: MediaType.parse(contentType),
        ));
      }
      
      final streamedResponse = await request.send().timeout(const Duration(seconds: 60));
      final response = await http.Response.fromStream(streamedResponse);
      
      debugPrint('[MerchantApi] Response: ${response.statusCode}');
      
      if (response.statusCode == 401) {
        await _authService.handleAuthFailure();
        throw Exception('Session expired');
      }
      
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        return data['data'] as Map<String, dynamic>? ?? data;
      } else {
        debugPrint('[MerchantApi] Error: ${response.body}');
        // Try to extract error message from response
        String errorMsg = 'Failed to create product: ${response.statusCode}';
        try {
          final errorData = jsonDecode(response.body) as Map<String, dynamic>;
          if (errorData['message'] != null) {
            errorMsg = errorData['message'].toString();
          }
        } catch (_) {}
        throw Exception(errorMsg);
      }
    } catch (e) {
      debugPrint('[MerchantApi] createProductWithImage error: $e');
      rethrow;
    }
  }

  /// Update a product
  Future<Map<String, dynamic>> updateProduct(String productId, Map<String, dynamic> data) async {
    final response = await _put('$_merchantPath/products/$productId', body: data);
    return response['data'] as Map<String, dynamic>? ?? {};
  }

  /// Delete a product
  Future<void> deleteProduct(String productId) async {
    await _delete('$_merchantPath/products/$productId');
  }

  Future<List<Map<String, dynamic>>> fetchProductVariants(String productId) async {
    final response = await _get('$_merchantPath/products/$productId/variants');
    final data = response['data'] as List<dynamic>? ?? [];
    return data.map((e) => e as Map<String, dynamic>).toList();
  }

  Future<Map<String, dynamic>> setProductImages(String productId, List<String> imageUrls, {String? coverUrl}) async {
    final body = <String, dynamic>{
      'image_url': coverUrl ?? (imageUrls.isNotEmpty ? imageUrls.first : null),
      'images': imageUrls,
    };

    final response = await _put('$_merchantPath/products/$productId', body: body);
    return response['data'] as Map<String, dynamic>? ?? {};
  }

  Future<Map<String, dynamic>> createProductVariant(String productId, Map<String, dynamic> data) async {
    final response = await _post('$_merchantPath/products/$productId/variants', body: data);
    return response['data'] as Map<String, dynamic>? ?? {};
  }

  Future<Map<String, dynamic>> updateProductVariant(String productId, String variantId, Map<String, dynamic> data) async {
    final response = await _put('$_merchantPath/products/$productId/variants/$variantId', body: data);
    return response['data'] as Map<String, dynamic>? ?? {};
  }

  Future<void> deleteProductVariant(String productId, String variantId) async {
    await _delete('$_merchantPath/products/$productId/variants/$variantId');
  }

  /// Upload product image
  Future<Map<String, dynamic>> uploadProductImage(String productId, List<int> imageBytes, String filename) async {
    try {
      final token = _authService.currentSession?.token;
      if (token == null) throw Exception('Not authenticated');
      
      final mId = _merchantId;
      if (mId == null) throw Exception('No merchant ID');
      
      final uri = Uri.parse('${ApiConfig.baseUrl}/kmall/merchant/$mId/products/$productId/image');
      debugPrint('[MerchantApi] UPLOAD $uri (${imageBytes.length} bytes)');
      
      final request = http.MultipartRequest('POST', uri);
      request.headers['Authorization'] = 'Bearer $token';
      request.headers['Accept'] = 'application/json';
      
      // Determine content type from filename extension
      String contentType = 'application/octet-stream';
      final ext = filename.split('.').last.toLowerCase();
      if (ext == 'jpg' || ext == 'jpeg') {
        contentType = 'image/jpeg';
      } else if (ext == 'png') {
        contentType = 'image/png';
      } else if (ext == 'gif') {
        contentType = 'image/gif';
      } else if (ext == 'webp') {
        contentType = 'image/webp';
      }
      
      request.files.add(http.MultipartFile.fromBytes(
        'image',
        imageBytes,
        filename: filename,
        contentType: MediaType.parse(contentType),
      ));
      
      final streamedResponse = await request.send().timeout(const Duration(seconds: 60));
      final response = await http.Response.fromStream(streamedResponse);
      
      debugPrint('[MerchantApi] Upload Response: ${response.statusCode}');
      
      if (response.statusCode == 401) {
        await _authService.handleAuthFailure();
        throw Exception('Session expired');
      }
      
      if (response.statusCode >= 200 && response.statusCode < 300) {
        if (response.body.isEmpty) return {'success': true};
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        return data['data'] as Map<String, dynamic>? ?? data;
      } else {
        final body = response.body;
        debugPrint('[MerchantApi] Upload error: $body');
        throw Exception('Upload failed: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('[MerchantApi] uploadProductImage error: $e');
      rethrow;
    }
  }

  // ============ ORDERS ============

  /// Fetch merchant orders
  Future<List<Map<String, dynamic>>> fetchOrders({String? status}) async {
    final queryParams = <String, String>{};
    if (status != null && status.isNotEmpty) queryParams['status'] = status;
    
    final response = await _get('$_merchantPath/orders', queryParams: queryParams.isEmpty ? null : queryParams);
    // Handle paginated response (data.data) or plain list (data)
    List<dynamic> rawList;
    final raw = response['data'];
    if (raw is Map && raw['data'] is List) {
      rawList = raw['data'] as List<dynamic>;
    } else if (raw is List) {
      rawList = raw;
    } else if (response['orders'] is List) {
      rawList = response['orders'] as List<dynamic>;
    } else {
      rawList = [];
    }
    // Use Map.from() for dart2js compatibility — direct 'as Map<String, dynamic>' fails on JS-native objects
    return rawList
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  /// Update order status
  Future<Map<String, dynamic>> updateOrderStatus(String orderId, String status) async {
    final response = await _put('$_merchantPath/orders/$orderId/status', body: {'status': status});
    return response['data'] as Map<String, dynamic>? ?? {};
  }

  // ============ ANALYTICS ============

  /// Fetch merchant analytics
  Future<Map<String, dynamic>> fetchAnalytics({String? period}) async {
    final queryParams = <String, String>{};
    if (period != null) queryParams['period'] = period;
    
    // Use analytics endpoint if available, otherwise use dashboard
    try {
      final response = await _get('/kmall/analytics', queryParams: queryParams.isEmpty ? null : queryParams);
      return response['data'] as Map<String, dynamic>? ?? response;
    } catch (e) {
      // Fallback to dashboard data
      return fetchDashboardOverview();
    }
  }

  // ============ PROFILE & SETTINGS ============

  /// Fetch merchant profile
  Future<Map<String, dynamic>> fetchProfile() async {
    final response = await _get('$_merchantPath/profile');
    return response['data'] as Map<String, dynamic>? ?? response['merchant'] as Map<String, dynamic>? ?? {};
  }

  /// Update merchant profile
  Future<Map<String, dynamic>> updateProfile(Map<String, dynamic> data) async {
    final response = await _put('$_merchantPath/profile', body: data);
    return response['data'] as Map<String, dynamic>? ?? {};
  }

  /// Change password (if supported)
  Future<void> changePassword({required String currentPassword, required String newPassword}) async {
    await _post('/merchant/change-password', body: {
      'current_password': currentPassword,
      'new_password': newPassword,
      'new_password_confirmation': newPassword,
    });
  }

  /// Fetch merchant settings/config
  Future<Map<String, dynamic>> fetchSettings() async {
    final response = await _get('$_merchantPath/settings');
    return response['data'] as Map<String, dynamic>? ?? response['settings'] as Map<String, dynamic>? ?? {};
  }

  /// Update merchant settings
  Future<Map<String, dynamic>> updateSettings(Map<String, dynamic> data) async {
    final response = await _put('$_merchantPath/settings', body: data);
    return response['data'] as Map<String, dynamic>? ?? {};
  }

  /// Upload merchant logo
  Future<String> uploadLogo(List<int> imageBytes, String fileName) async {
    try {
      final token = _authService.currentSession?.token;
      if (token == null) throw Exception('Not authenticated');
      
      final mId = _merchantId;
      if (mId == null) throw Exception('No merchant ID');
      
      final uri = Uri.parse('${ApiConfig.baseUrl}$_merchantPath/logo');
      debugPrint('[MerchantApi] POST (multipart) $uri');
      
      final request = http.MultipartRequest('POST', uri);
      request.headers['Authorization'] = 'Bearer $token';
      request.headers['Accept'] = 'application/json';
      
      // Determine content type
      String contentType = 'application/octet-stream';
      final ext = fileName.split('.').last.toLowerCase();
      if (ext == 'jpg' || ext == 'jpeg') {
        contentType = 'image/jpeg';
      } else if (ext == 'png') {
        contentType = 'image/png';
      } else if (ext == 'gif') {
        contentType = 'image/gif';
      } else if (ext == 'webp') {
        contentType = 'image/webp';
      }
      
      request.files.add(http.MultipartFile.fromBytes(
        'logo',
        imageBytes,
        filename: fileName,
        contentType: MediaType.parse(contentType),
      ));
      
      final streamedResponse = await request.send().timeout(const Duration(seconds: 60));
      final response = await http.Response.fromStream(streamedResponse);
      
      debugPrint('[MerchantApi] Upload Logo Response: ${response.statusCode}');
      
      if (response.statusCode == 401) {
        await _authService.handleAuthFailure();
        throw Exception('Session expired');
      }
      
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        return data['data']?['logo_url'] as String? ?? '';
      } else {
        debugPrint('[MerchantApi] Error: ${response.body}');
        throw Exception('Failed to upload logo: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('[MerchantApi] uploadLogo error: $e');
      rethrow;
    }
  }

  /// Upload merchant banner
  Future<String> uploadBanner(List<int> imageBytes, String fileName) async {
    try {
      final token = _authService.currentSession?.token;
      if (token == null) throw Exception('Not authenticated');
      
      final mId = _merchantId;
      if (mId == null) throw Exception('No merchant ID');
      
      final uri = Uri.parse('${ApiConfig.baseUrl}$_merchantPath/banner');
      debugPrint('[MerchantApi] POST (multipart) $uri');
      
      final request = http.MultipartRequest('POST', uri);
      request.headers['Authorization'] = 'Bearer $token';
      request.headers['Accept'] = 'application/json';
      
      // Determine content type
      String contentType = 'application/octet-stream';
      final ext = fileName.split('.').last.toLowerCase();
      if (ext == 'jpg' || ext == 'jpeg') {
        contentType = 'image/jpeg';
      } else if (ext == 'png') {
        contentType = 'image/png';
      } else if (ext == 'gif') {
        contentType = 'image/gif';
      } else if (ext == 'webp') {
        contentType = 'image/webp';
      }
      
      request.files.add(http.MultipartFile.fromBytes(
        'banner',
        imageBytes,
        filename: fileName,
        contentType: MediaType.parse(contentType),
      ));
      
      final streamedResponse = await request.send().timeout(const Duration(seconds: 60));
      final response = await http.Response.fromStream(streamedResponse);
      
      debugPrint('[MerchantApi] Upload Banner Response: ${response.statusCode}');
      
      if (response.statusCode == 401) {
        await _authService.handleAuthFailure();
        throw Exception('Session expired');
      }
      
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        return data['data']?['banner_url'] as String? ?? '';
      } else {
        debugPrint('[MerchantApi] Error: ${response.body}');
        throw Exception('Failed to upload banner: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('[MerchantApi] uploadBanner error: $e');
      rethrow;
    }
  }

  // ============== PAYOUT METHODS ==============

  /// Fetch merchant dashboard data (includes balance info)
  Future<Map<String, dynamic>> fetchDashboard() async {
    final result = await _get('/merchant/dashboard');
    return result['data'] as Map<String, dynamic>? ?? {};
  }

  /// Get payment details
  Future<Map<String, dynamic>> getPaymentDetails() async {
    final result = await _get('/merchant/payment-details');
    return result['data'] as Map<String, dynamic>? ?? {};
  }

  /// Update payment details
  Future<void> updatePaymentDetails({
    required String payoutMethod,
    required Map<String, dynamic> payoutDetails,
  }) async {
    await _put('/merchant/payment-details', body: {
      'payout_method': payoutMethod,
      'payout_details': payoutDetails,
    });
  }

  /// Get payout history
  Future<List<dynamic>> getPayouts({String? status}) async {
    final result = await _get('/merchant/payouts', queryParams: {
      if (status != null) 'status': status,
    });
    return result['data'] as List<dynamic>? ?? [];
  }

  /// Request a payout
  Future<Map<String, dynamic>> requestPayout(double amount) async {
    return await _post('/merchant/payouts/request', body: {
      'amount': amount,
    });
  }

  // ============== PICKUP ADDRESSES ==============

  /// Fetch all pickup addresses for merchant
  Future<List<Map<String, dynamic>>> fetchPickupAddresses() async {
    final response = await _get('$_merchantPath/pickup-addresses');
    final data = response['data'] as List<dynamic>? ?? [];
    return data.map((e) => e as Map<String, dynamic>).toList();
  }

  /// Create a new pickup address
  Future<Map<String, dynamic>> createPickupAddress(Map<String, dynamic> data) async {
    final response = await _post('$_merchantPath/pickup-addresses', body: data);
    return response['data'] as Map<String, dynamic>? ?? {};
  }

  /// Update an existing pickup address
  Future<Map<String, dynamic>> updatePickupAddress(String addressId, Map<String, dynamic> data) async {
    final response = await _put('$_merchantPath/pickup-addresses/$addressId', body: data);
    return response['data'] as Map<String, dynamic>? ?? {};
  }

  /// Delete a pickup address
  Future<void> deletePickupAddress(String addressId) async {
    await _delete('$_merchantPath/pickup-addresses/$addressId');
  }

  /// Set a pickup address as default
  Future<void> setDefaultPickupAddress(String addressId) async {
    await _post('$_merchantPath/pickup-addresses/$addressId/set-default');
  }

  // ============== PLATFORM INTEGRATIONS ==============

  /// Initiate Shopify OAuth flow
  Future<String?> initiateShopifyAuth(String shopDomain) async {
    final response = await _post('$_merchantPath/shopify/auth/init', body: {
      'shop_domain': shopDomain,
    });
    return response['auth_url'] as String?;
  }

  /// Get Shopify connection status
  Future<Map<String, dynamic>> getShopifyStatus() async {
    return await _get('$_merchantPath/shopify/status');
  }

  /// Import products from Shopify
  Future<Map<String, dynamic>> importFromShopify({bool preview = true}) async {
    final body = {
      'type': 'products',
      'preview': preview,
    };
    debugPrint('[MerchantApi] importFromShopify body: $body');
    return await _post('/merchant/import/shopify', body: body);
  }

  /// Disconnect Shopify
  Future<void> disconnectShopify() async {
    await _post('$_merchantPath/shopify/disconnect');
  }

  /// Get Wix connection status
  Future<Map<String, dynamic>> getWixStatus() async {
    return await _get('$_merchantPath/wix/status');
  }

  /// Initiate Wix OAuth flow
  Future<String?> initiateWixAuth() async {
    final response = await _post('$_merchantPath/wix/auth/init');
    return response['auth_url'] as String?;
  }

  /// Import products from Wix
  Future<Map<String, dynamic>> importFromWix({bool preview = true, String type = 'products'}) async {
    return await _post('/merchant/import/wix', body: {
      'type': type,
      'preview': preview,
    });
  }

  /// Disconnect Wix
  Future<void> disconnectWix() async {
    await _post('$_merchantPath/wix/disconnect');
  }

  /// Import selected products from Shopify or Wix
  Future<Map<String, dynamic>> importSelectedProducts({
    required String platform,
    required List<String> productIds,
  }) async {
    debugPrint('[MerchantApi] importSelectedProducts: $platform, ${productIds.length} products');
    return await _post('/merchant/import/$platform', body: {
      'type': 'products',
      'preview': false,
      'product_ids': productIds,
    });
  }

  /// Delete merchant account
  Future<void> deleteAccount(String password) async {
    await _post('/merchant/account', body: {
      'confirmation': 'DELETE',
      'password': password,
      '_method': 'DELETE', // Spoofing DELETE method for some servers
    });
  }

  // ==================== PRODUCT EXPORT ====================

  /// Export a single product to Shopify or Wix
  Future<Map<String, dynamic>> exportProduct(
    int productId, {
    required String platform,
    bool publish = true,
  }) async {
    return await _post('/merchant/products/$productId/export', body: {
      'platform': platform,
      'publish': publish,
    });
  }

  /// Bulk export products to Shopify or Wix
  Future<Map<String, dynamic>> exportProductsBulk({
    required List<int> productIds,
    required String platform,
    bool publish = true,
  }) async {
    return await _post('/merchant/products/export/bulk', body: {
      'product_ids': productIds,
      'platform': platform,
      'publish': publish,
    });
  }

  /// Get sync status for products
  Future<Map<String, dynamic>> getSyncStatus({String? platform}) async {
    final queryParams = <String, String>{};
    if (platform != null) queryParams['platform'] = platform;
    return await _get('/merchant/products/sync-status', queryParams: queryParams);
  }

  /// Resync a product (update on platform)
  Future<Map<String, dynamic>> resyncProduct(
    int productId, {
    required String platform,
  }) async {
    return await _post('/merchant/products/$productId/resync', body: {
      'platform': platform,
    });
  }

  // ============== SHIPPING & CARRIERS ==============

  /// Fetch available shipping platforms
  Future<Map<String, dynamic>> fetchCarrierOptions({String? country}) async {
    final queryParams = <String, String>{};
    if (country != null) queryParams['country'] = country;
    return await _get('/merchant/shipping/carriers', queryParams: queryParams.isEmpty ? null : queryParams);
  }

  /// Fetch merchant's carrier configurations
  Future<List<Map<String, dynamic>>> fetchCarrierConfigs() async {
    final response = await _get('/merchant/shipping/carrier-configs');
    final data = response['data'] as List<dynamic>? ?? [];
    return data.map((e) => e as Map<String, dynamic>).toList();
  }

  /// Create a carrier configuration
  Future<Map<String, dynamic>> createCarrierConfig(Map<String, dynamic> data) async {
    final response = await _post('/merchant/shipping/carrier-configs', body: data);
    return response['data'] as Map<String, dynamic>? ?? {};
  }

  /// Update a carrier configuration
  Future<Map<String, dynamic>> updateCarrierConfig(int configId, Map<String, dynamic> data) async {
    final response = await _put('/merchant/shipping/carrier-configs/$configId', body: data);
    return response['data'] as Map<String, dynamic>? ?? {};
  }

  /// Delete a carrier configuration
  Future<void> deleteCarrierConfig(int configId) async {
    await _delete('/merchant/shipping/carrier-configs/$configId');
  }

  /// Fetch merchant's shipping options
  Future<List<Map<String, dynamic>>> fetchShippingOptions() async {
    final response = await _get('/merchant/shipping/options');
    final data = response['data'] as List<dynamic>? ?? [];
    return data.map((e) => e as Map<String, dynamic>).toList();
  }

  /// Create a shipping option
  Future<Map<String, dynamic>> createShippingOption(Map<String, dynamic> data) async {
    final response = await _post('/merchant/shipping/options', body: data);
    return response['data'] as Map<String, dynamic>? ?? {};
  }

  /// Update a shipping option
  Future<Map<String, dynamic>> updateShippingOption(int optionId, Map<String, dynamic> data) async {
    final response = await _put('/merchant/shipping/options/$optionId', body: data);
    return response['data'] as Map<String, dynamic>? ?? {};
  }

  /// Delete a shipping option
  Future<void> deleteShippingOption(int optionId) async {
    await _delete('/merchant/shipping/options/$optionId');
  }

  /// Dispatch an order with tracking info
  Future<Map<String, dynamic>> dispatchOrder(int orderId, {
    required String carrier,
    required String trackingNumber,
    String? trackingUrl,
    String? notes,
  }) async {
    final response = await _put('$_merchantPath/orders/$orderId/dispatch', body: {
      'carrier': carrier,
      'tracking_number': trackingNumber,
      if (trackingUrl != null) 'tracking_url': trackingUrl,
      if (notes != null) 'notes': notes,
    });
    return response['data'] as Map<String, dynamic>? ?? {};
  }

  /// Fetch merchant's active carrier configs for dispatch dropdown
  Future<List<Map<String, dynamic>>> fetchDispatchCarriers() async {
    final response = await _get('$_merchantPath/dispatch-carriers');
    final data = response['data'] as List<dynamic>? ?? [];
    return data.map((e) => e as Map<String, dynamic>).toList();
  }

  /// Get shipping setup status
  Future<Map<String, dynamic>> fetchShippingSetupStatus() async {
    final response = await _get('$_merchantPath/shipping/status');
    return response['data'] as Map<String, dynamic>? ?? {};
  }

  // ============== STAFF MANAGEMENT ==============

  /// Fetch all staff members for merchant
  Future<Map<String, dynamic>> fetchStaff() async {
    final response = await _get('$_merchantPath/staff');
    return response;
  }

  /// Add a new staff member
  Future<Map<String, dynamic>> addStaff({
    required String name,
    required String email,
    required String role,
    List<String>? permissions,
  }) async {
    final response = await _post('$_merchantPath/staff', body: {
      'name': name,
      'email': email,
      'role': role,
      if (permissions != null) 'permissions': permissions,
    });
    return response['data'] as Map<String, dynamic>? ?? {};
  }

  /// Update staff member role/permissions
  Future<Map<String, dynamic>> updateStaff({
    required int staffId,
    String? role,
    List<String>? permissions,
  }) async {
    final response = await _put('$_merchantPath/staff/$staffId', body: {
      if (role != null) 'role': role,
      if (permissions != null) 'permissions': permissions,
    });
    return response['data'] as Map<String, dynamic>? ?? {};
  }

  /// Remove a staff member
  Future<void> removeStaff(int staffId) async {
    await _delete('$_merchantPath/staff/$staffId');
  }
}



