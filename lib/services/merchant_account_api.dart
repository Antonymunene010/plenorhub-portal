import 'merchant_api_client.dart';

class MerchantAccountApi {
  MerchantAccountApi(this._client);

  final MerchantApiClient _client;

  Future<Map<String, dynamic>> fetchProfile() async {
    final response = await _client.getJson('${_client.merchantPath}/profile');
    return _client.extractMap(response);
  }

  Future<Map<String, dynamic>> updateProfile(Map<String, dynamic> data) async {
    final response = await _client.putJson('${_client.merchantPath}/profile', body: data);
    return _client.extractMap(response);
  }

  Future<void> changePassword({required String currentPassword, required String newPassword}) async {
    await _client.postJson(_client.merchantScopedPath('/change-password'), body: {
      'current_password': currentPassword,
      'new_password': newPassword,
      'new_password_confirmation': newPassword,
    });
  }

  Future<Map<String, dynamic>> fetchSettings() async {
    final response = await _client.getJson('${_client.merchantPath}/settings');
    return _client.extractMap(response, fallbackKey: 'settings');
  }

  Future<Map<String, dynamic>> updateSettings(Map<String, dynamic> data) async {
    final response = await _client.putJson('${_client.merchantPath}/settings', body: data);
    return _client.extractMap(response);
  }

  Future<String> uploadLogo(List<int> imageBytes, String fileName) async {
    final response = await _client.sendMultipart(
      '${_client.merchantPath}/logo',
      files: [MultipartBinary(fieldName: 'logo', bytes: imageBytes, filename: fileName)],
    );
    return (response['data'] as Map<String, dynamic>?)?['logo_url'] as String? ?? '';
  }

  Future<String> uploadBanner(List<int> imageBytes, String fileName) async {
    final response = await _client.sendMultipart(
      '${_client.merchantPath}/banner',
      files: [MultipartBinary(fieldName: 'banner', bytes: imageBytes, filename: fileName)],
    );
    return (response['data'] as Map<String, dynamic>?)?['banner_url'] as String? ?? '';
  }

  Future<Map<String, dynamic>> fetchDashboard() async {
    final response = await _client.getJson('${_client.merchantPath}/dashboard');
    return _client.extractMap(response);
  }

  Future<Map<String, dynamic>> getPaymentDetails() async {
    final response = await _client.getJson('${_client.merchantPath}/payment-details');
    return _client.extractMap(response);
  }

  Future<void> updatePaymentDetails({
    required String payoutMethod,
    required Map<String, dynamic> payoutDetails,
  }) async {
    await _client.putJson('${_client.merchantPath}/payment-details', body: {
      'payout_method': payoutMethod,
      'payout_details': payoutDetails,
    });
  }

  Future<List<dynamic>> getPayouts({String? status}) async {
    final response = await _client.getJson(
      '${_client.merchantPath}/payouts',
      queryParams: status != null ? {'status': status} : null,
    );
    return response['data'] as List<dynamic>? ?? [];
  }

  Future<Map<String, dynamic>> requestPayout(double amount) async {
    return _client.postJson('${_client.merchantPath}/payouts/request', body: {'amount': amount});
  }

  Future<List<Map<String, dynamic>>> fetchPickupAddresses() async {
    final response = await _client.getJson('${_client.merchantPath}/pickup-addresses');
    return _client.extractList(response);
  }

  Future<Map<String, dynamic>> createPickupAddress(Map<String, dynamic> data) async {
    final response = await _client.postJson('${_client.merchantPath}/pickup-addresses', body: data);
    return _client.extractMap(response);
  }

  Future<Map<String, dynamic>> updatePickupAddress(String addressId, Map<String, dynamic> data) async {
    final response = await _client.putJson('${_client.merchantPath}/pickup-addresses/$addressId', body: data);
    return _client.extractMap(response);
  }

  Future<void> deletePickupAddress(String addressId) async {
    await _client.deleteJson('${_client.merchantPath}/pickup-addresses/$addressId');
  }

  Future<void> setDefaultPickupAddress(String addressId) async {
    await _client.postJson('${_client.merchantPath}/pickup-addresses/$addressId/default');
  }

  Future<Map<String, dynamic>> fetchDefaultParcel() async {
    final response = await _client.getJson(_client.merchantScopedPath('/shipping/default-parcel'));
    return _client.extractMap(response);
  }

  Future<Map<String, dynamic>> saveDefaultParcel(Map<String, dynamic> data) async {
    final response = await _client.putJson(_client.merchantScopedPath('/shipping/default-parcel'), body: data);
    return _client.extractMap(response);
  }

  Future<Map<String, dynamic>> fetchCarrierOptions({String? country}) async {
    return _client.getJson(
      _client.merchantScopedPath('/shipping/carriers'),
      queryParams: country != null ? {'country': country} : null,
    );
  }

  Future<List<Map<String, dynamic>>> fetchCarrierConfigs() async {
    final response = await _client.getJson(_client.merchantScopedPath('/shipping/carrier-configs'));
    return _client.extractList(response);
  }

  Future<Map<String, dynamic>> createCarrierConfig(Map<String, dynamic> data) async {
    final response = await _client.postJson(_client.merchantScopedPath('/shipping/carrier-configs'), body: data);
    return _client.extractMap(response);
  }

  Future<Map<String, dynamic>> updateCarrierConfig(int configId, Map<String, dynamic> data) async {
    final response = await _client.putJson(_client.merchantScopedPath('/shipping/carrier-configs/$configId'), body: data);
    return _client.extractMap(response);
  }

  Future<void> deleteCarrierConfig(int configId) async {
    await _client.deleteJson(_client.merchantScopedPath('/shipping/carrier-configs/$configId'));
  }

  Future<List<Map<String, dynamic>>> fetchShippingOptions() async {
    final response = await _client.getJson(_client.merchantScopedPath('/shipping/options'));
    return _client.extractList(response);
  }

  Future<Map<String, dynamic>> createShippingOption(Map<String, dynamic> data) async {
    final response = await _client.postJson(_client.merchantScopedPath('/shipping/options'), body: data);
    return _client.extractMap(response);
  }

  Future<Map<String, dynamic>> updateShippingOption(int optionId, Map<String, dynamic> data) async {
    final response = await _client.putJson(_client.merchantScopedPath('/shipping/options/$optionId'), body: data);
    return _client.extractMap(response);
  }

  Future<void> deleteShippingOption(int optionId) async {
    await _client.deleteJson(_client.merchantScopedPath('/shipping/options/$optionId'));
  }

  Future<Map<String, dynamic>> dispatchOrder(
    int orderId, {
    required String carrier,
    required String trackingNumber,
    String? trackingUrl,
    String? notes,
  }) async {
    final response = await _client.putJson('${_client.merchantPath}/orders/$orderId/dispatch', body: {
      'carrier': carrier,
      'tracking_number': trackingNumber,
      if (trackingUrl != null) 'tracking_url': trackingUrl,
      if (notes != null) 'notes': notes,
    });
    return _client.extractMap(response);
  }

  Future<List<Map<String, dynamic>>> fetchDispatchCarriers() async {
    final response = await _client.getJson('${_client.merchantPath}/dispatch-carriers');
    return _client.extractList(response);
  }

  Future<Map<String, dynamic>> fetchShippingSetupStatus() async {
    final response = await _client.getJson('${_client.merchantPath}/shipping/status');
    return _client.extractMap(response);
  }

  Future<Map<String, dynamic>> updateUserProfile({String? name, String? email}) async {
    final response = await _client.putJson('${_client.merchantPath}/user-profile', body: {
      if (name != null) 'name': name,
      if (email != null) 'email': email,
    });
    return _client.extractMap(response);
  }

  Future<Map<String, dynamic>> fetchStaff() async {
    return _client.getJson('${_client.merchantPath}/staff');
  }

  Future<Map<String, dynamic>> addStaff({
    required String name,
    required String email,
    required String role,
    List<String>? permissions,
  }) async {
    final response = await _client.postJson('${_client.merchantPath}/staff', body: {
      'name': name,
      'email': email,
      'role': role,
      if (permissions != null) 'permissions': permissions,
    });
    return _client.extractMap(response);
  }

  Future<Map<String, dynamic>> updateStaff({
    required int staffId,
    String? name,
    String? email,
    String? role,
    List<String>? permissions,
  }) async {
    final response = await _client.putJson('${_client.merchantPath}/staff/$staffId', body: {
      if (name != null) 'name': name,
      if (email != null) 'email': email,
      if (role != null) 'role': role,
      if (permissions != null) 'permissions': permissions,
    });
    return _client.extractMap(response);
  }

  Future<void> removeStaff(int staffId) async {
    await _client.deleteJson('${_client.merchantPath}/staff/$staffId');
  }
}
