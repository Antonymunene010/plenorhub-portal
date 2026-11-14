import 'merchant_account_api.dart';
import 'merchant_api_client.dart';
import 'merchant_catalog_api.dart';
import 'merchant_integration_api.dart';

class MerchantApi {
  MerchantApi._internal()
      : _catalog = MerchantCatalogApi(_sharedClient),
        _account = MerchantAccountApi(_sharedClient),
        _integration = MerchantIntegrationApi(_sharedClient);

  static final MerchantApi _instance = MerchantApi._internal();
  static final MerchantApiClient _sharedClient = MerchantApiClient();

  factory MerchantApi() => _instance;

  static MerchantApi get instance => _instance;

  final MerchantCatalogApi _catalog;
  final MerchantAccountApi _account;
  final MerchantIntegrationApi _integration;

  Future<List<Map<String, dynamic>>> fetchCategories() => _catalog.fetchCategories();

  Future<List<Map<String, dynamic>>> fetchSupportedCurrencies() => _catalog.fetchSupportedCurrencies();

  Future<Map<String, dynamic>> fetchDashboardOverview() => _catalog.fetchDashboardOverview();

  Future<List<Map<String, dynamic>>> fetchProducts({String? search, String? status, String? channel}) =>
      _catalog.fetchProducts(search: search, status: status, channel: channel);

  Future<List<Map<String, dynamic>>> fetchChannels() => _catalog.fetchChannels();

  Future<Map<String, dynamic>> setProductChannels(
    String productId,
    List<String> channelKeys, {
    String mode = 'set',
  }) =>
      _catalog.setProductChannels(productId, channelKeys, mode: mode);

  Future<Map<String, dynamic>> bulkSetProductChannels({
    required List<int> productIds,
    required List<String> channelKeys,
    String mode = 'set',
  }) =>
      _catalog.bulkSetProductChannels(
        productIds: productIds,
        channelKeys: channelKeys,
        mode: mode,
      );

  Future<Map<String, dynamic>> createProduct(Map<String, dynamic> data) => _catalog.createProduct(data);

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
  }) =>
      _catalog.createProductWithImage(
        name: name,
        price: price,
        inventory: inventory,
        description: description,
        category: category,
        status: status,
        imageBytes: imageBytes,
        imageName: imageName,
        isPhysical: isPhysical,
        weight: weight,
        weightUnit: weightUnit,
        length: length,
        width: width,
        height: height,
        dimensionUnit: dimensionUnit,
        channelKeys: channelKeys,
      );

  Future<Map<String, dynamic>> updateProduct(String productId, Map<String, dynamic> data) =>
      _catalog.updateProduct(productId, data);

  Future<void> deleteProduct(String productId) => _catalog.deleteProduct(productId);

  Future<List<Map<String, dynamic>>> fetchProductVariants(String productId) =>
      _catalog.fetchProductVariants(productId);

  Future<Map<String, dynamic>> setProductImages(String productId, List<String> imageUrls, {String? coverUrl}) =>
      _catalog.setProductImages(productId, imageUrls, coverUrl: coverUrl);

  Future<Map<String, dynamic>> createProductVariant(String productId, Map<String, dynamic> data) =>
      _catalog.createProductVariant(productId, data);

  Future<Map<String, dynamic>> updateProductVariant(String productId, String variantId, Map<String, dynamic> data) =>
      _catalog.updateProductVariant(productId, variantId, data);

  Future<void> deleteProductVariant(String productId, String variantId) =>
      _catalog.deleteProductVariant(productId, variantId);

  Future<Map<String, dynamic>> uploadProductImage(
    String productId,
    List<int> imageBytes,
    String filename, {
    void Function(double progress)? onProgress,
  }) =>
      _catalog.uploadProductImage(productId, imageBytes, filename, onProgress: onProgress);

  Future<List<Map<String, dynamic>>> fetchOrders({String? status}) => _catalog.fetchOrders(status: status);

  Future<Map<String, dynamic>> updateOrderStatus(String orderId, String status) =>
      _catalog.updateOrderStatus(orderId, status);

  Future<Map<String, dynamic>> fetchAnalytics({String? period}) => _catalog.fetchAnalytics(period: period);

  Future<Map<String, dynamic>> fetchProfile() => _account.fetchProfile();

  Future<Map<String, dynamic>> updateProfile(Map<String, dynamic> data) => _account.updateProfile(data);

  Future<Map<String, dynamic>> updateUserProfile({String? name, String? email}) =>
      _account.updateUserProfile(name: name, email: email);

  Future<void> changePassword({required String currentPassword, required String newPassword}) =>
      _account.changePassword(currentPassword: currentPassword, newPassword: newPassword);

  Future<Map<String, dynamic>> fetchSettings() => _account.fetchSettings();

  Future<Map<String, dynamic>> updateSettings(Map<String, dynamic> data) => _account.updateSettings(data);

  Future<String> uploadLogo(List<int> imageBytes, String fileName) => _account.uploadLogo(imageBytes, fileName);

  Future<String> uploadBanner(List<int> imageBytes, String fileName) => _account.uploadBanner(imageBytes, fileName);

  Future<Map<String, dynamic>> fetchDashboard() => _account.fetchDashboard();

  Future<Map<String, dynamic>> getPaymentDetails() => _account.getPaymentDetails();

  Future<void> updatePaymentDetails({
    required String payoutMethod,
    required Map<String, dynamic> payoutDetails,
  }) =>
      _account.updatePaymentDetails(
        payoutMethod: payoutMethod,
        payoutDetails: payoutDetails,
      );

  Future<List<dynamic>> getPayouts({String? status}) => _account.getPayouts(status: status);

  Future<Map<String, dynamic>> requestPayout(double amount) => _account.requestPayout(amount);

  Future<List<Map<String, dynamic>>> fetchPickupAddresses() => _account.fetchPickupAddresses();

  Future<Map<String, dynamic>> createPickupAddress(Map<String, dynamic> data) =>
      _account.createPickupAddress(data);

  Future<Map<String, dynamic>> updatePickupAddress(String addressId, Map<String, dynamic> data) =>
      _account.updatePickupAddress(addressId, data);

  Future<void> deletePickupAddress(String addressId) => _account.deletePickupAddress(addressId);

  Future<void> setDefaultPickupAddress(String addressId) => _account.setDefaultPickupAddress(addressId);

  Future<Map<String, dynamic>> fetchDefaultParcel() => _account.fetchDefaultParcel();

  Future<Map<String, dynamic>> saveDefaultParcel(Map<String, dynamic> data) => _account.saveDefaultParcel(data);

  Future<Map<String, dynamic>> fetchCarrierOptions({String? country}) =>
      _account.fetchCarrierOptions(country: country);

  Future<List<Map<String, dynamic>>> fetchCarrierConfigs() => _account.fetchCarrierConfigs();

  Future<Map<String, dynamic>> createCarrierConfig(Map<String, dynamic> data) =>
      _account.createCarrierConfig(data);

  Future<Map<String, dynamic>> updateCarrierConfig(int configId, Map<String, dynamic> data) =>
      _account.updateCarrierConfig(configId, data);

  Future<void> deleteCarrierConfig(int configId) => _account.deleteCarrierConfig(configId);

  Future<List<Map<String, dynamic>>> fetchShippingOptions() => _account.fetchShippingOptions();

  Future<Map<String, dynamic>> createShippingOption(Map<String, dynamic> data) =>
      _account.createShippingOption(data);

  Future<Map<String, dynamic>> updateShippingOption(int optionId, Map<String, dynamic> data) =>
      _account.updateShippingOption(optionId, data);

  Future<void> deleteShippingOption(int optionId) => _account.deleteShippingOption(optionId);

  Future<Map<String, dynamic>> dispatchOrder(
    int orderId, {
    required String carrier,
    required String trackingNumber,
    String? trackingUrl,
    String? notes,
  }) =>
      _account.dispatchOrder(
        orderId,
        carrier: carrier,
        trackingNumber: trackingNumber,
        trackingUrl: trackingUrl,
        notes: notes,
      );

  Future<List<Map<String, dynamic>>> fetchDispatchCarriers() => _account.fetchDispatchCarriers();

  Future<Map<String, dynamic>> fetchShippingSetupStatus() => _account.fetchShippingSetupStatus();

  Future<Map<String, dynamic>> fetchStaff() => _account.fetchStaff();

  Future<Map<String, dynamic>> addStaff({
    required String name,
    required String email,
    required String role,
    List<String>? permissions,
  }) =>
      _account.addStaff(
        name: name,
        email: email,
        role: role,
        permissions: permissions,
      );

  Future<Map<String, dynamic>> updateStaff({
    required int staffId,
    String? name,
    String? email,
    String? role,
    List<String>? permissions,
  }) =>
      _account.updateStaff(
        staffId: staffId,
        name: name,
        email: email,
        role: role,
        permissions: permissions,
      );

  Future<void> removeStaff(int staffId) => _account.removeStaff(staffId);

  Future<String?> initiateShopifyAuth(String shopDomain) => _integration.initiateShopifyAuth(shopDomain);

  Future<Map<String, dynamic>> getShopifyStatus() => _integration.getShopifyStatus();

  Future<Map<String, dynamic>> importFromShopify({bool preview = true}) =>
      _integration.importFromShopify(preview: preview);

  Future<void> disconnectShopify() => _integration.disconnectShopify();

  Future<Map<String, dynamic>> getShopifyBillingPlans({String? shopDomain}) =>
      _integration.getShopifyBillingPlans(shopDomain: shopDomain);

  Future<Map<String, dynamic>> subscribeShopifyPlan(
    String planId, {
    String? returnUrl,
    String? shopDomain,
  }) =>
      _integration.subscribeShopifyPlan(
        planId,
        returnUrl: returnUrl,
        shopDomain: shopDomain,
      );

  Future<Map<String, dynamic>> cancelShopifySubscription() =>
      _integration.cancelShopifySubscription();

  Future<Map<String, dynamic>> getWixStatus() => _integration.getWixStatus();

  Future<String?> initiateWixAuth() => _integration.initiateWixAuth();

  Future<Map<String, dynamic>> connectWixStore({String? siteId, String? siteUrl}) =>
      _integration.connectWixStore(siteId: siteId, siteUrl: siteUrl);

  Future<Map<String, dynamic>> importFromWix({bool preview = true, String type = 'products'}) =>
      _integration.importFromWix(preview: preview, type: type);

  Future<void> disconnectWix() => _integration.disconnectWix();

  Future<Map<String, dynamic>> getWixSettings() => _integration.getWixSettings();

  Future<Map<String, dynamic>> updateWixSettings(Map<String, dynamic> settings) =>
      _integration.updateWixSettings(settings);

  Future<Map<String, dynamic>> getExportSettings() => _integration.getExportSettings();

  Future<Map<String, dynamic>> updateExportSettings(Map<String, dynamic> settings) =>
      _integration.updateExportSettings(settings);

  Future<Map<String, dynamic>> getExportPreview(
    int productId, {
    required String platform,
    double? priceOverride,
  }) =>
      _integration.getExportPreview(
        productId,
        platform: platform,
        priceOverride: priceOverride,
      );

  Future<Map<String, dynamic>> importSelectedProducts({
    required String platform,
    required List<String> productIds,
  }) =>
      _integration.importSelectedProducts(platform: platform, productIds: productIds);

  Future<void> deleteAccount(String password) => _integration.deleteAccount(password);

  Future<Map<String, dynamic>> exportProduct(
    int productId, {
    required String platform,
    bool publish = true,
    bool force = false,
    double? priceOverride,
  }) =>
      _integration.exportProduct(
        productId,
        platform: platform,
        publish: publish,
        force: force,
        priceOverride: priceOverride,
      );

  Future<Map<String, dynamic>> exportProductsBulk({
    required List<int> productIds,
    required String platform,
    bool publish = true,
    bool force = false,
  }) =>
      _integration.exportProductsBulk(
        productIds: productIds,
        platform: platform,
        publish: publish,
        force: force,
      );

  Future<Map<String, dynamic>> getSyncStatus({String? platform}) => _integration.getSyncStatus(platform: platform);

  Future<Map<String, dynamic>> resyncProduct(
    int productId, {
    required String platform,
  }) =>
      _integration.resyncProduct(productId, platform: platform);

  Future<List<Map<String, dynamic>>> fetchDisputes() => _catalog.fetchDisputes();

  Future<Map<String, dynamic>> fetchDisputeDetail(int disputeId) => _catalog.fetchDisputeDetail(disputeId);

  Future<Map<String, dynamic>> respondToDispute(int disputeId, {required String responseType, required String notes}) =>
      _catalog.respondToDispute(disputeId, responseType: responseType, notes: notes);

  Future<Map<String, dynamic>> sendDisputeMessage(int disputeId, {required String message}) =>
      _catalog.sendDisputeMessage(disputeId, message: message);
}



