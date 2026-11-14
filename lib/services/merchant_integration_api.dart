import 'merchant_api_client.dart';

class MerchantIntegrationApi {
  MerchantIntegrationApi(this._client);

  final MerchantApiClient _client;

  Future<String?> initiateShopifyAuth(String shopDomain) async {
    final response = await _client.postJson(
      '${_client.merchantPath}/shopify/auth/init',
      body: {'shop_domain': shopDomain},
    );
    return response['auth_url'] as String?;
  }

  Future<Map<String, dynamic>> getShopifyStatus() async {
    return _client.getJson('${_client.merchantPath}/shopify/status');
  }

  Future<Map<String, dynamic>> importFromShopify({bool preview = true}) async {
    return _client.postJson(
      '${_client.merchantPath}/imports/shopify',
      body: {'type': 'products', 'preview': preview},
      timeout: const Duration(seconds: 120),
    );
  }

  Future<void> disconnectShopify() async {
    await _client.postJson('${_client.merchantPath}/shopify/disconnect');
  }

  Future<Map<String, dynamic>> getWixStatus() async {
    return _client.getJson('${_client.merchantPath}/wix/status');
  }

  Future<String?> initiateWixAuth() async {
    final response = await _client.postJson(
      '${_client.merchantPath}/wix/auth/init',
    );
    return response['auth_url'] as String?;
  }

  Future<Map<String, dynamic>> connectWixStore({
    String? siteId,
    String? siteUrl,
  }) async {
    return _client.postJson(
      '${_client.merchantPath}/wix/connect',
      body: {
        if (siteId != null && siteId.isNotEmpty) 'site_id': siteId,
        if (siteUrl != null && siteUrl.isNotEmpty) 'site_url': siteUrl,
      },
    );
  }

  Future<Map<String, dynamic>> importFromWix({
    bool preview = true,
    String type = 'products',
  }) async {
    return _client.postJson(
      '${_client.merchantPath}/imports/wix',
      body: {'type': type, 'preview': preview},
      timeout: const Duration(seconds: 120),
    );
  }

  Future<void> disconnectWix() async {
    await _client.postJson('${_client.merchantPath}/wix/disconnect');
  }

  Future<Map<String, dynamic>> getWixSettings() async {
    return _client.getJson('${_client.merchantPath}/wix/settings');
  }

  Future<Map<String, dynamic>> updateWixSettings(
    Map<String, dynamic> settings,
  ) async {
    return _client.putJson(
      '${_client.merchantPath}/wix/settings',
      body: settings,
    );
  }

  Future<Map<String, dynamic>> getExportSettings() async {
    return _client.getJson('${_client.merchantPath}/export-settings');
  }

  Future<Map<String, dynamic>> updateExportSettings(
    Map<String, dynamic> settings,
  ) async {
    return _client.putJson(
      '${_client.merchantPath}/export-settings',
      body: settings,
    );
  }

  Future<Map<String, dynamic>> getExportPreview(
    int productId, {
    required String platform,
    double? priceOverride,
  }) async {
    return _client.postJson(
      '${_client.merchantPath}/products/$productId/export-preview',
      body: {
        'platform': platform,
        if (priceOverride != null) 'price_override': priceOverride,
      },
    );
  }

  Future<Map<String, dynamic>> importSelectedProducts({
    required String platform,
    required List<String> productIds,
  }) async {
    return _client.postJson(
      '${_client.merchantPath}/imports/$platform',
      body: {'type': 'products', 'preview': false, 'product_ids': productIds},
      timeout: const Duration(seconds: 120),
    );
  }

  Future<void> deleteAccount(String password) async {
    await _client.postJson(
      _client.merchantScopedPath('/account'),
      body: {
        'confirmation': 'DELETE',
        'password': password,
        '_method': 'DELETE',
      },
    );
  }

  Future<Map<String, dynamic>> exportProduct(
    int productId, {
    required String platform,
    bool publish = true,
    bool force = false,
    double? priceOverride,
  }) async {
    return _client.postJson(
      '${_client.merchantPath}/products/$productId/export',
      body: {
        'platform': platform,
        'publish': publish,
        'force': force,
        if (priceOverride != null) 'price_override': priceOverride,
      },
    );
  }

  Future<Map<String, dynamic>> exportProductsBulk({
    required List<int> productIds,
    required String platform,
    bool publish = true,
    bool force = false,
  }) async {
    return _client.postJson(
      '${_client.merchantPath}/products/export/bulk',
      body: {
        'product_ids': productIds,
        'platform': platform,
        'publish': publish,
        'force': force,
      },
    );
  }

  Future<Map<String, dynamic>> getSyncStatus({String? platform}) async {
    return _client.getJson(
      '${_client.merchantPath}/products/sync-status',
      queryParams: platform != null ? {'platform': platform} : null,
    );
  }

  Future<Map<String, dynamic>> resyncProduct(
    int productId, {
    required String platform,
  }) async {
    return _client.postJson(
      '${_client.merchantPath}/products/$productId/resync',
      body: {'platform': platform},
    );
  }

  Future<Map<String, dynamic>> getShopifyBillingPlans({String? shopDomain}) async {
    final query = (shopDomain != null && shopDomain.isNotEmpty)
        ? '?shop_domain=${Uri.encodeComponent(shopDomain)}'
        : '';
    return _client.getJson('${_client.merchantPath}/shopify/billing/plans$query');
  }

  Future<Map<String, dynamic>> subscribeShopifyPlan(
    String planId, {
    String? returnUrl,
    String? shopDomain,
  }) async {
    return _client.postJson(
      '${_client.merchantPath}/shopify/billing/subscribe',
      body: {
        'plan_id': planId,
        if (returnUrl != null) 'return_url': returnUrl,
        if (shopDomain != null) 'shop_domain': shopDomain,
      },
    );
  }

  Future<Map<String, dynamic>> cancelShopifySubscription() async {
    return _client.postJson('${_client.merchantPath}/shopify/billing/cancel');
  }
}

