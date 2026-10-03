import 'merchant_api_client.dart';

class MerchantCatalogApi {
  MerchantCatalogApi(this._client);

  final MerchantApiClient _client;

  Future<List<Map<String, dynamic>>> fetchCategories() async {
    final response = await _client.getJson('/categories');
    return _client.extractList(response);
  }

  Future<List<Map<String, dynamic>>> fetchSupportedCurrencies() async {
    final response = await _client.getJson('/currencies');
    return _client.extractList(response);
  }

  Future<Map<String, dynamic>> fetchDashboardOverview() async {
    final response = await _client.getJson('${_client.merchantPath}/dashboard');
    return _client.extractMap(response);
  }

  Future<List<Map<String, dynamic>>> fetchProducts({String? search, String? status, String? channel}) async {
    final queryParams = <String, String>{
      if (search != null && search.isNotEmpty) 'search': search,
      if (status != null && status.isNotEmpty) 'status': status,
      if (channel != null && channel.isNotEmpty) 'channel': channel,
    };
    final response = await _client.getJson(
      '${_client.merchantPath}/products',
      queryParams: queryParams.isEmpty ? null : queryParams,
    );
    return _client.extractList(response, fallbackKey: 'products');
  }

  Future<List<Map<String, dynamic>>> fetchChannels() async {
    final response = await _client.getJson('${_client.merchantPath}/channels');
    return _client.extractList(response);
  }

  Future<Map<String, dynamic>> setProductChannels(
    String productId,
    List<String> channelKeys, {
    String mode = 'set',
  }) async {
    final response = await _client.putJson(
      '${_client.merchantPath}/products/$productId/channels',
      body: {
        'channel_keys': channelKeys,
        'mode': mode,
      },
    );
    return _client.extractMap(response);
  }

  Future<Map<String, dynamic>> bulkSetProductChannels({
    required List<int> productIds,
    required List<String> channelKeys,
    String mode = 'set',
  }) async {
    final response = await _client.postJson(
      '${_client.merchantPath}/products/channels/bulk',
      body: {
        'product_ids': productIds,
        'channel_keys': channelKeys,
        'mode': mode,
      },
    );
    return _client.extractMap(response);
  }

  Future<Map<String, dynamic>> createProduct(Map<String, dynamic> data) async {
    final response = await _client.postJson('${_client.merchantPath}/products', body: data);
    return _client.extractMap(response, fallbackKey: 'product');
  }

  Future<Map<String, dynamic>> createProductWithImage({
    required String name,
    required double price,
    required int inventory,
    String? description,
    String? category,
    String? status,
    List<int>? imageBytes,
    String? imageName,
    bool isPhysical = true,
    double? weight,
    String? weightUnit,
    double? length,
    double? width,
    double? height,
    String? dimensionUnit,
    List<String>? channelKeys,
  }) async {
    final fields = <String, String>{
      'name': name,
      'price': price.toString(),
      'inventory': inventory.toString(),
      'is_physical': isPhysical.toString(),
      if (description != null && description.isNotEmpty) 'description': description,
      if (category != null && category.isNotEmpty) 'category': category,
      if (status != null) 'status': status,
      if (isPhysical && weight != null) 'weight': weight.toString(),
      if (isPhysical && weightUnit != null) 'weight_unit': weightUnit,
      if (isPhysical && length != null) 'length': length.toString(),
      if (isPhysical && width != null) 'width': width.toString(),
      if (isPhysical && height != null) 'height': height.toString(),
      if (isPhysical && dimensionUnit != null) 'dimension_unit': dimensionUnit,
    };

    // Laravel accepts channel_keys[] for multipart arrays
    if (channelKeys != null) {
      for (var i = 0; i < channelKeys.length; i++) {
        fields['channel_keys[$i]'] = channelKeys[i];
      }
    }

    final response = await _client.sendMultipart(
      '${_client.merchantPath}/products',
      fields: fields,
      files: imageBytes != null && imageName != null
          ? [MultipartBinary(fieldName: 'image', bytes: imageBytes, filename: imageName)]
          : const [],
    );
    return _client.extractMap(response);
  }

  Future<Map<String, dynamic>> updateProduct(String productId, Map<String, dynamic> data) async {
    final response = await _client.putJson('${_client.merchantPath}/products/$productId', body: data);
    return _client.extractMap(response);
  }

  Future<void> deleteProduct(String productId) async {
    await _client.deleteJson('${_client.merchantPath}/products/$productId');
  }

  Future<List<Map<String, dynamic>>> fetchProductVariants(String productId) async {
    final response = await _client.getJson('${_client.merchantPath}/products/$productId/variants');
    return _client.extractList(response);
  }

  Future<Map<String, dynamic>> setProductImages(String productId, List<String> imageUrls, {String? coverUrl}) async {
    final response = await _client.putJson(
      '${_client.merchantPath}/products/$productId',
      body: {
        'image_url': coverUrl ?? (imageUrls.isNotEmpty ? imageUrls.first : null),
        'images': imageUrls,
      },
    );
    return _client.extractMap(response);
  }

  Future<Map<String, dynamic>> createProductVariant(String productId, Map<String, dynamic> data) async {
    final response = await _client.postJson('${_client.merchantPath}/products/$productId/variants', body: data);
    return _client.extractMap(response);
  }

  Future<Map<String, dynamic>> updateProductVariant(String productId, String variantId, Map<String, dynamic> data) async {
    final response = await _client.putJson('${_client.merchantPath}/products/$productId/variants/$variantId', body: data);
    return _client.extractMap(response);
  }

  Future<void> deleteProductVariant(String productId, String variantId) async {
    await _client.deleteJson('${_client.merchantPath}/products/$productId/variants/$variantId');
  }

  Future<Map<String, dynamic>> uploadProductImage(
    String productId,
    List<int> imageBytes,
    String filename, {
    void Function(double progress)? onProgress,
  }) async {
    final response = await _client.sendMultipart(
      '${_client.merchantPath}/products/$productId/image',
      files: [MultipartBinary(fieldName: 'image', bytes: imageBytes, filename: filename)],
      onProgress: onProgress,
    );
    return _client.extractMap(response);
  }

  Future<List<Map<String, dynamic>>> fetchOrders({String? status}) async {
    final queryParams = <String, String>{
      if (status != null && status.isNotEmpty) 'status': status,
    };
    final response = await _client.getJson(
      '${_client.merchantPath}/orders',
      queryParams: queryParams.isEmpty ? null : queryParams,
    );
    return _client.extractList(response, fallbackKey: 'orders');
  }

  Future<Map<String, dynamic>> updateOrderStatus(String orderId, String status) async {
    final response = await _client.putJson('${_client.merchantPath}/orders/$orderId/status', body: {'status': status});
    return _client.extractMap(response);
  }

  Future<Map<String, dynamic>> fetchAnalytics({String? period}) async {
    try {
      final response = await _client.getJson(
        '${_client.merchantPath}/analytics',
        queryParams: period != null ? {'period': period} : null,
      );
      return _client.extractMap(response);
    } catch (_) {
      return fetchDashboardOverview();
    }
  }

  Future<List<Map<String, dynamic>>> fetchDisputes() async {
    final response = await _client.getJson('${_client.merchantPath}/disputes');
    return _client.extractList(response, fallbackKey: 'disputes');
  }

  Future<Map<String, dynamic>> fetchDisputeDetail(int disputeId) async {
    final response = await _client.getJson('${_client.merchantPath}/disputes/$disputeId');
    return _client.extractMap(response);
  }

  Future<Map<String, dynamic>> respondToDispute(int disputeId, {required String responseType, required String notes}) async {
    final response = await _client.postJson(
      '${_client.merchantPath}/disputes/$disputeId/respond',
      body: {'response': responseType, 'notes': notes},
    );
    return _client.extractMap(response);
  }

  Future<Map<String, dynamic>> sendDisputeMessage(int disputeId, {required String message}) async {
    final response = await _client.postJson(
      '${_client.merchantPath}/disputes/$disputeId/messages',
      body: {'message': message},
    );
    return _client.extractMap(response);
  }
}
