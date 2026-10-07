import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:universal_html/html.dart' as html;

import '../../services/image_compress_service.dart';
import '../../services/localization_service.dart';
import '../../services/merchant_api.dart';
import '../../theme/merchant_theme.dart';
import '../widgets/product_card.dart';
import '../widgets/product_models.dart';
import '../widgets/product_image_thumbnail.dart';
import '../widgets/logo_rescale_dialog.dart';
import 'pickup_addresses_screen.dart';

class MerchantProductsScreen extends StatefulWidget {
  const MerchantProductsScreen({super.key});

  @override
  State<MerchantProductsScreen> createState() => _MerchantProductsScreenState();
}

class _MerchantProductsScreenState extends State<MerchantProductsScreen> {
  final _api = MerchantApi.instance;
  final _searchController = TextEditingController();

  bool _isLoading = true;
  String? _error;
  List<Map<String, dynamic>> _products = [];
  String _statusFilter = 'all';
  
  // Pickup address check
  bool _hasPickupAddress = false;
  bool _checkingPickupAddress = true;
  bool _storeSetupComplete = true;
  List<String> _missingStoreFields = [];
  
  // Categories from API
  List<Map<String, dynamic>> _allCategories = [];
  // Merchant's allowed categories (from their application)
  List<String> _merchantCategories = [];

  // Distribution channels
  List<Map<String, dynamic>> _channels = [];
  
  // Bulk selection mode
  bool _selectionMode = false;
  Set<int> _selectedProductIds = {};
  bool _isExportingBulk = false;
  bool _isBulkChannelsUpdating = false;
  
  // Sync status for products (productId -> {shopify: bool, wix: bool})
  Map<int, Map<String, bool>> _syncStatus = {};
  
  // Platform connection status
  bool _shopifyConnected = false;
  bool _wixConnected = false;
  
  String _currencyCode = 'USD';

  @override
  void initState() {
    super.initState();
    _loadMerchantCategories();
    _loadChannels();
    _checkPickupAddresses();
    _loadProducts();
    _loadSyncStatus();
    _loadPlatformConnections();
  }

  Future<void> _loadChannels() async {
    try {
      final channels = await _api.fetchChannels();
      if (mounted) {
        setState(() => _channels = channels);
      }
    } catch (e) {
      debugPrint('Failed to load channels: $e');
    }
  }

  List<String> _defaultChannelKeys() {
    final keys = _channels
        .map((c) => c['channel_key']?.toString() ?? '')
        .where((k) => k.isNotEmpty)
        .toList();
    if (keys.contains('bigk')) return ['bigk'];
    // Safe default even if channel list failed to load — backend also defaults to bigk
    return keys.isNotEmpty ? [keys.first] : <String>['bigk'];
  }

  List<String> _channelKeysFromProduct(Map<String, dynamic>? product) {
    final raw = product?['channel_keys'];
    if (raw is List) {
      final keys = raw.map((e) => e.toString()).where((e) => e.isNotEmpty).toList();
      // Explicit empty means unpublished everywhere — preserve that for edits
      if (product != null) return keys;
    }
    return _defaultChannelKeys();
  }

  String _channelLabel(String key) {
    for (final channel in _channels) {
      final k = channel['channel_key']?.toString() ?? '';
      if (k == key) {
        return channel['name']?.toString() ?? key;
      }
    }
    switch (key) {
      case 'bigk':
        return 'BigK Wallet';
      case 'kincore':
        return 'Kincore';
      case 'shuyi':
        return 'Shuyi';
      case 'numforlife':
        return 'NumForLife';
      default:
        return key;
    }
  }
  
  Future<void> _loadSyncStatus() async {
    try {
      final result = await _api.getSyncStatus();
      final syncsRaw = result['syncs'];
      if (syncsRaw == null) return;
      
      final Map<int, Map<String, bool>> statusMap = {};
      
      // Safely process syncs - could be Map or empty
      void processPlatformSyncs(dynamic platformSyncs, String platformKey) {
        if (platformSyncs is! List) return;
        for (final sync in platformSyncs) {
          if (sync is! Map) continue;
          final productId = sync['product_id'];
          if (productId is! int) continue;
          if (sync['sync_status'] == 'synced') {
            statusMap[productId] = {...(statusMap[productId] ?? {}), platformKey: true};
          }
        }
      }
      
      if (syncsRaw is Map) {
        processPlatformSyncs(syncsRaw['shopify'], 'shopify');
        processPlatformSyncs(syncsRaw['wix'], 'wix');
      }
      
      if (mounted) {
        setState(() => _syncStatus = statusMap);
      }
    } catch (e) {
      debugPrint('Failed to load sync status: $e');
    }
  }
  
  Future<void> _loadPlatformConnections() async {
    try {
      final shopifyStatus = await _api.getShopifyStatus();
      final wixStatus = await _api.getWixStatus();
      
      if (mounted) {
        setState(() {
          _shopifyConnected = shopifyStatus['connected'] == true;
          _wixConnected = wixStatus['connected'] == true;
        });
      }
    } catch (e) {
      debugPrint('Failed to load platform connections: $e');
    }
  }
  
  Future<void> _checkPickupAddresses() async {
    try {
      final addresses = await _api.fetchPickupAddresses();
      if (mounted) {
        setState(() {
          _hasPickupAddress = addresses.isNotEmpty;
          _checkingPickupAddress = false;
        });
      }
    } catch (e) {
      debugPrint('Failed to check pickup addresses: $e');
      if (mounted) {
        setState(() => _checkingPickupAddress = false);
      }
    }
  }
  
  Future<void> _loadMerchantCategories() async {
    try {
      // Fetch all platform categories from API
      final allCategories = await _api.fetchCategories();
      
      // Fetch merchant profile to get their approved categories
      final profile = await _api.fetchProfile();
      final merchantCats = profile['categories'] as List?;
      final setupComplete = profile['store_setup_complete'] as bool? ?? true;
      final missingFields = ((profile['missing_store_fields'] as List?) ?? const []).map((e) => e.toString()).toList();
      
      if (mounted) {
        setState(() {
          _allCategories = allCategories;
          _merchantCategories = merchantCats?.map((c) => c.toString()).toList() ?? [];
          _currencyCode = profile['base_currency'] as String? ?? 'USD';
          _storeSetupComplete = setupComplete;
          _missingStoreFields = missingFields;
        });
      }
    } catch (e) {
      debugPrint('Failed to load categories: $e');
    }
  }
  
  /// Get dropdown items for categories
  /// Shows all platform categories if merchant has no restrictions
  /// Otherwise filters to merchant's approved categories
  List<DropdownMenuItem<String>> _getCategoryDropdownItems() {
    if (_allCategories.isEmpty) {
      return [];
    }
    
    // Filter categories to only merchant's approved ones if they have restrictions
    final categoriesToShow = _merchantCategories.isEmpty
        ? _allCategories
        : _allCategories.where((cat) {
            final catName = cat['name'] as String? ?? '';
            return _merchantCategories.contains(catName);
          }).toList();
    
    return categoriesToShow.map((cat) {
      final slug = cat['slug'] as String? ?? '';
      final name = cat['name'] as String? ?? slug;
      return DropdownMenuItem<String>(value: slug, child: Text(name));
    }).toList();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadProducts() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final products = await _api.fetchProducts(
        search: _searchController.text.isNotEmpty ? _searchController.text : null,
        status: _statusFilter != 'all' ? _statusFilter : null,
      );
      setState(() {
        _products = products;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  void _showPickupAddressRequiredDialog() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.location_off, color: MerchantColors.warning),
            const SizedBox(width: 12),
            const Text('Pickup Address Required'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Before adding products, you need to configure at least one pickup address for shipping.',
              style: TextStyle(
                color: isDark ? Colors.white70 : MerchantColors.lightTextSecondary,
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: MerchantColors.primaryTeal.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: MerchantColors.primaryTeal.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline, size: 20, color: MerchantColors.primaryTeal),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Pickup addresses are used to calculate shipping rates for your customers.',
                      style: TextStyle(
                        fontSize: 13,
                        color: isDark ? Colors.white70 : MerchantColors.lightTextPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Later'),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const PickupAddressesScreen()),
              ).then((_) {
                // Recheck pickup addresses when returning
                _checkPickupAddresses();
              });
            },
            icon: const Icon(Icons.add_location_alt, size: 18),
            label: const Text('Add Pickup Address'),
            style: ElevatedButton.styleFrom(
              backgroundColor: MerchantColors.primaryTeal,
            ),
          ),
        ],
      ),
    );
  }

  void _showStoreSetupRequiredDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Complete store profile'),
        content: Text(
          _missingStoreFields.isEmpty
              ? 'Complete your store details before posting products.'
              : 'Complete these fields before posting products: ${_missingStoreFields.join(', ')}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showProductDialog([Map<String, dynamic>? product]) {
    final isEditing = product != null;
    
    // For new products, check if pickup address is configured
    if (!isEditing && !_storeSetupComplete) {
      _showStoreSetupRequiredDialog();
      return;
    }

    if (!isEditing && !_hasPickupAddress && !_checkingPickupAddress) {
      _showPickupAddressRequiredDialog();
      return;
    }
    
    final nameController = TextEditingController(text: product?['name'] as String? ?? '');
    final descriptionController = TextEditingController(text: product?['description'] as String? ?? '');
    final skuController = TextEditingController(text: product?['sku'] as String? ?? '');
    final bool hasExistingSku = (product?['sku'] as String? ?? '').trim().isNotEmpty;
    final priceController = TextEditingController(text: (product?['fiat_price'] as num?)?.toString() ?? (product?['price'] as num?)?.toString() ?? '');
    final inventoryController = TextEditingController(text: (product?['inventory'] as int?)?.toString() ?? '0');
    String status = productEditorStatus(product);
    
    // KCC discount settings
    bool acceptsKccDiscount = product?['accepts_kcc_discount'] as bool? ?? true;
    final maxKccDiscountController = TextEditingController(
      text: (product?['max_kcc_discount_percent'] as num?)?.toString() ?? '',
    );
    
    // Shipping fields
    bool isPhysical = product?['is_physical'] as bool? ?? true;
    final weightController = TextEditingController(text: (product?['weight'] as num?)?.toString() ?? '');
    String weightUnit = product?['weight_unit'] as String? ?? 'kg';
    final lengthController = TextEditingController(text: (product?['length'] as num?)?.toString() ?? '');
    final widthController = TextEditingController(text: (product?['width'] as num?)?.toString() ?? '');
    final heightController = TextEditingController(text: (product?['height'] as num?)?.toString() ?? '');
    String dimensionUnit = product?['dimension_unit'] as String? ?? 'cm';
    
    // Image state
    final imageDrafts = productImageDrafts(product);
    bool imagesDirty = false;
    bool isUploading = false;
    double overallUploadProgress = 0.0;


    // Category state
    String? selectedCategory = product?['category'] as String?;

    // Distribution channels (where product is displayed)
    final selectedChannelKeys = _channelKeysFromProduct(product).toSet();
    
    // Get current category config (mutable copy for custom options)
    // categoryVariantConfig is imported from product_models.dart
    Map<String, List<String>> currentVariantOptions = {};
    // Selected values for each attribute type
    final selectedVariantValues = <String, Set<String>>{};
    
    // Legacy fields for backwards compatibility
    final sizeOptions = <String>['XS', 'S', 'M', 'L', 'XL', 'XXL'];
    final colorOptions = <String>['Black', 'White', 'Red', 'Blue', 'Green', 'Yellow', 'Brown', 'Grey'];
    final selectedSizes = <String>[];
    final selectedColors = <String>[];
    final variantDrafts = <VariantDraft>[];
    final removedVariantIds = <String>{};
    bool variantsLoaded = false;
    bool variantsLoading = false;

    final isDark = Theme.of(context).brightness == Brightness.dark;

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) {
          if (isEditing && !variantsLoaded) {
            variantsLoaded = true;
            variantsLoading = true;
            final productId = product['id'].toString();

            _api.fetchProductVariants(productId).then((variants) {
              if (!dialogContext.mounted) return;

              setDialogState(() {
                variantDrafts.clear();

                for (final v in variants) {
                  final attributes = (v['attributes'] as Map?)?.cast<String, dynamic>() ?? <String, dynamic>{};
                  final size = attributes['size']?.toString() ?? '';
                  final color = attributes['color']?.toString() ?? '';

                  if (size.isNotEmpty && !selectedSizes.contains(size)) {
                    selectedSizes.add(size);
                  }
                  if (color.isNotEmpty && !selectedColors.contains(color)) {
                    selectedColors.add(color);
                  }

                  variantDrafts.add(VariantDraft(
                    id: v['id']?.toString(),
                    size: size,
                    color: color,
                    sku: v['sku']?.toString(),
                    priceAdjustment: (v['price_adjustment'] as num?)?.toDouble() ?? 0,
                    stock: (v['stock'] as num?)?.toInt() ?? 0,
                    isActive: v['is_active'] as bool? ?? true,
                  ));
                }

                variantsLoading = false;
              });
            }).catchError((e) {
              if (!dialogContext.mounted) return;
              setDialogState(() {
                variantsLoading = false;
              });
            });
          }

          return AlertDialog(
          title: Text(isEditing ? context.tr('edit_product') : context.tr('add_product')),
          content: Container(
            width: MediaQuery.of(context).size.width * 0.95,
            constraints: const BoxConstraints(maxWidth: 500),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameController,
                    decoration: InputDecoration(labelText: '${context.tr('product_name')} *'),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: descriptionController,
                    decoration: InputDecoration(labelText: context.tr('description')),
                    maxLines: 3,
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: skuController,
                    enabled: !hasExistingSku,
                    decoration: InputDecoration(
                      labelText: 'SKU (optional)',
                      hintText: isEditing && hasExistingSku
                          ? skuController.text
                          : 'Leave empty to auto-generate',
                      helperText: isEditing && hasExistingSku
                          ? 'SKU cannot be changed once assigned'
                          : null,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: priceController,
                          decoration: InputDecoration(labelText: '${context.tr('price')} ($_currencyCode) *'),
                          keyboardType: TextInputType.number,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: variantDrafts.isNotEmpty
                          ? Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                              decoration: BoxDecoration(
                                color: isDark 
                                    ? Colors.white.withValues(alpha: 0.05)
                                    : Colors.grey.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: isDark 
                                      ? Colors.white.withValues(alpha: 0.1)
                                      : Colors.grey.withValues(alpha: 0.3),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Total Stock',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: isDark ? Colors.white60 : Colors.grey,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${variantDrafts.fold<int>(0, (sum, d) => sum + (int.tryParse(d.stockController.text) ?? 0))}',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      color: isDark ? Colors.white : Colors.black,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          : TextField(
                              controller: inventoryController,
                              decoration: InputDecoration(labelText: '${context.tr('inventory')} *'),
                              keyboardType: TextInputType.number,
                            ),
                      ),
                    ],
                  ),
                  // Helper text for inventory calculation
                  if (variantDrafts.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Row(
                        children: [
                          Icon(
                            Icons.info_outline,
                            size: 14,
                            color: isDark ? Colors.white38 : Colors.grey,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Total stock is calculated from variant quantities',
                              style: TextStyle(
                                fontSize: 12,
                                color: isDark ? Colors.white38 : Colors.grey,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 16),
                  // KCC Discount Settings
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.03)
                          : Colors.teal.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isDark ? Colors.white.withValues(alpha: 0.1) : Colors.teal.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.discount_outlined, size: 18, color: Colors.teal),
                            const SizedBox(width: 8),
                            Text(
                              'KCC Point Discount',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: isDark ? Colors.white : MerchantColors.lightTextPrimary,
                              ),
                            ),
                            const Spacer(),
                            Switch(
                              value: acceptsKccDiscount,
                              activeColor: Colors.teal,
                              onChanged: (val) => setDialogState(() => acceptsKccDiscount = val),
                            ),
                          ],
                        ),
                        Text(
                          'Allow customers to use KCC points for a discount on this product',
                          style: TextStyle(fontSize: 12, color: isDark ? Colors.white38 : Colors.grey),
                        ),
                        if (acceptsKccDiscount) ...[
                          const SizedBox(height: 12),
                          TextField(
                            controller: maxKccDiscountController,
                            decoration: InputDecoration(
                              labelText: 'Max discount % (leave blank for default 30%)',
                              hintText: '30',
                              isDense: true,
                              suffixText: '%',
                            ),
                            keyboardType: TextInputType.number,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Image upload section
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isDark 
                          ? Colors.white.withValues(alpha: 0.03)
                          : MerchantColors.lightBorder.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isDark ? Colors.white.withValues(alpha: 0.1) : MerchantColors.lightBorder,
                      ),
                    ),
                    child: Column(
                      children: [
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Images',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: isDark ? Colors.white : MerchantColors.lightTextPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          height: 128,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: imageDrafts.length + 1,
                            separatorBuilder: (_, __) => const SizedBox(width: 12),
                            itemBuilder: (context, index) {
                              // Add button at index 0 (LEFT side) to stay visible
                              if (index == 0) {
                                return SizedBox(
                                  width: 110,
                                  child: InkWell(
                                    onTap: isUploading
                                        ? null
                                        : () async {
                                            const maxSize = 25 * 1024 * 1024;

                                            Future<void> addOne(Uint8List bytes, String name) async {
                                              if (bytes.length > maxSize) {
                                                if (dialogContext.mounted) {
                                                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                                                    SnackBar(
                                                      content: Text('Image too large. Maximum size is 25MB.'),
                                                      backgroundColor: MerchantColors.warning,
                                                    ),
                                                  );
                                                }
                                                return;
                                              }

                                              final optimizedBytes = await compressImageBytes(bytes, maxDimension: 2048, quality: 0.94);
                                              final lowerName = name.toLowerCase();
                                              final safeName = (lowerName.endsWith('.jpg') || lowerName.endsWith('.jpeg') || lowerName.endsWith('.png') || lowerName.endsWith('.webp') || lowerName.endsWith('.gif'))
                                                  ? name
                                                  : (isPngBytes(optimizedBytes) ? '$name.png' : '$name.jpg');

                                              setDialogState(() {
                                                imageDrafts.add(ImageDraft(bytes: optimizedBytes, name: safeName));
                                                imagesDirty = true;
                                              });
                                            }

                                            if (kIsWeb) {
                                              final input = html.FileUploadInputElement();
                                              input.accept = 'image/*';
                                              input.multiple = true;
                                              input.click();

                                              await input.onChange.first;
                                              final files = input.files;
                                              if (files == null || files.isEmpty) return;

                                              for (final file in files) {
                                                final reader = html.FileReader();
                                                reader.readAsArrayBuffer(file);
                                                await reader.onLoadEnd.first;

                                                final result = reader.result;
                                                if (result is ByteBuffer) {
                                                  await addOne(Uint8List.view(result), file.name);
                                                } else if (result is Uint8List) {
                                                  await addOne(result, file.name);
                                                }
                                              }
                                            } else {
                                              final picked = await FilePicker.platform.pickFiles(
                                                type: FileType.image,
                                                allowMultiple: true,
                                                withData: true,
                                              );
                                              if (picked == null) return;

                                              for (final f in picked.files) {
                                                final bytes = f.bytes;
                                                if (bytes == null) continue;
                                                await addOne(bytes, f.name);
                                              }
                                            }
                                          },
                                    child: Container(
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: isDark ? Colors.white.withValues(alpha: 0.15) : MerchantColors.lightBorder,
                                        ),
                                      ),
                                      child: Center(
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              Icons.add_photo_alternate_outlined,
                                              size: 34,
                                              color: isDark ? Colors.white60 : MerchantColors.lightTextSecondary,
                                            ),
                                            const SizedBox(height: 8),
                                            Text(
                                              'Add',
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: isDark ? Colors.white70 : MerchantColors.lightTextSecondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }

                              // Image tiles start at index 1, so use index - 1 for drafts
                              final imageIndex = index - 1;
                              final d = imageDrafts[imageIndex];
                              return SizedBox(
                                width: 100,
                                height: 128, // Constrain height to prevent overflow
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    ProductImageThumbnail(
                                      isCover: imageIndex == 0,
                                      isUploading: d.isUploading,
                                      uploadProgress: d.uploadProgress,
                                      onSelectCover: isUploading ? null : () {
                                        setDialogState(() {
                                          selectCoverImage(imageDrafts, imageIndex);
                                          imagesDirty = true;
                                        });
                                      },
                                      onEdit: isUploading ? null : () async {
                                        final rescaled = await LogoRescaleDialog.show(
                                          context,
                                          imageBytes: d.bytes,
                                          imageUrl: d.bytes == null ? d.url : null,
                                          title: imageIndex == 0 ? 'Rescale / Crop Cover Photo' : 'Rescale / Crop Product Image',
                                          subtitle: 'Adjust scale, pan, and framing for this product photo.',
                                        );
                                        if (rescaled != null) {
                                          setDialogState(() {
                                            imageDrafts[imageIndex] = ImageDraft(
                                              bytes: rescaled,
                                              name: d.name ?? (imageIndex == 0 ? 'product_cover.png' : 'product_image_${imageIndex + 1}.png'),
                                              url: null,
                                            );
                                            imagesDirty = true;
                                          });
                                        }
                                      },
                                      image: d.bytes != null
                                            ? Image.memory(d.bytes!, fit: BoxFit.cover)
                                            : (d.url != null && d.url!.isNotEmpty)
                                                ? Image.network(
                                                    d.url!,
                                                    fit: BoxFit.cover,
                                                    errorBuilder: (_, __, ___) => Container(
                                                      color: isDark ? Colors.white10 : MerchantColors.lightBorder,
                                                      child: const Icon(Icons.broken_image, size: 32),
                                                    ),
                                                  )
                                                : Container(
                                                    color: isDark ? Colors.white10 : MerchantColors.lightBorder,
                                                    child: const Icon(Icons.image_outlined, size: 32),
                                                  ),
                                    ),
                                    const SizedBox(height: 4),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        IconButton(
                                          onPressed: isUploading || imageIndex == 0
                                              ? null
                                              : () {
                                                  setDialogState(() {
                                                    final tmp = imageDrafts[imageIndex - 1];
                                                    imageDrafts[imageIndex - 1] = imageDrafts[imageIndex];
                                                    imageDrafts[imageIndex] = tmp;
                                                    imagesDirty = true;
                                                  });
                                                },
                                          icon: const Icon(Icons.chevron_left),
                                          iconSize: 18,
                                          padding: EdgeInsets.zero,
                                          constraints: const BoxConstraints(),
                                        ),
                                        const SizedBox(width: 8),
                                        IconButton(
                                          onPressed: isUploading || imageIndex == imageDrafts.length - 1
                                              ? null
                                              : () {
                                                  setDialogState(() {
                                                    final tmp = imageDrafts[imageIndex + 1];
                                                    imageDrafts[imageIndex + 1] = imageDrafts[imageIndex];
                                                    imageDrafts[imageIndex] = tmp;
                                                    imagesDirty = true;
                                                  });
                                                },
                                          icon: const Icon(Icons.chevron_right),
                                          iconSize: 18,
                                          padding: EdgeInsets.zero,
                                          constraints: const BoxConstraints(),
                                        ),
                                        const SizedBox(width: 8),
                                        IconButton(
                                          onPressed: isUploading ? null : () {
                                            setDialogState(() {
                                              imageDrafts.removeAt(imageIndex);
                                              imagesDirty = true;
                                            });
                                          },
                                          icon: const Icon(Icons.close),
                                          color: MerchantColors.error,
                                          iconSize: 18,
                                          padding: EdgeInsets.zero,
                                          constraints: const BoxConstraints(),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              child: Text(
                                'Click an image to make it the cover. Use the crop icon to resize or adjust framing.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: isDark ? Colors.white60 : MerchantColors.lightTextSecondary,
                                ),
                              ),
                            ),
                            if (imageDrafts.isNotEmpty) ...[
                              const SizedBox(width: 8),
                              OutlinedButton.icon(
                                onPressed: isUploading ? null : () async {
                                  final coverDraft = imageDrafts[0];
                                  final rescaled = await LogoRescaleDialog.show(
                                    context,
                                    imageBytes: coverDraft.bytes,
                                    imageUrl: coverDraft.bytes == null ? coverDraft.url : null,
                                    title: 'Rescale / Crop Cover Photo',
                                    subtitle: 'Adjust scale and fit for the product cover photo.',
                                  );
                                  if (rescaled != null) {
                                    setDialogState(() {
                                      imageDrafts[0] = ImageDraft(
                                        bytes: rescaled,
                                        name: coverDraft.name ?? 'product_cover.png',
                                        url: null,
                                      );
                                      imagesDirty = true;
                                    });
                                  }
                                },
                                icon: const Icon(Icons.crop, size: 16),
                                label: const Text('Edit Cover Photo', style: TextStyle(fontSize: 12)),
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                  visualDensity: VisualDensity.compact,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Category dropdown - shows only merchant's approved categories
                  DropdownButtonFormField<String>(
                    value: selectedCategory,
                    decoration: InputDecoration(labelText: 'Category'),
                    items: [
                      DropdownMenuItem(value: null, child: Text('Select category')),
                      // Map merchant's approved categories to dropdown items
                      ..._getCategoryDropdownItems(),
                    ],
                    onChanged: (v) => setDialogState(() {
                      selectedCategory = v;
                      // Reset variant selections when category changes
                      selectedVariantValues.clear();
                      selectedSizes.clear();
                      selectedColors.clear();
                      // Load category-specific options
                      if (v != null && categoryVariantConfig.containsKey(v)) {
                        currentVariantOptions = Map.from(categoryVariantConfig[v]!.map(
                          (key, value) => MapEntry(key, List<String>.from(value)),
                        ));
                        for (final attrName in currentVariantOptions.keys) {
                          selectedVariantValues[attrName] = <String>{};
                        }
                      } else {
                        currentVariantOptions = {};
                      }
                    }),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    value: status,
                    decoration: InputDecoration(
                      labelText: context.tr('status'),
                      helperText: status == 'out_of_stock'
                          ? 'Saving clears inventory for this product and all variants.'
                          : null,
                      helperMaxLines: 2,
                    ),
                    items: [
                      DropdownMenuItem(value: 'active', child: Text(context.tr('in_stock'))),
                      DropdownMenuItem(value: 'out_of_stock', child: Text(context.tr('out_of_stock'))),
                      const DropdownMenuItem(value: 'draft', child: Text('Draft (unpublished)')),
                      const DropdownMenuItem(value: 'archived', child: Text('Archived')),
                    ],
                    onChanged: (v) => setDialogState(() => status = v!),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.03)
                          : MerchantColors.primaryTeal.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.1)
                            : MerchantColors.primaryTeal.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.storefront_outlined,
                              size: 18,
                              color: MerchantColors.primaryTeal,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Where should this product appear?',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: isDark ? Colors.white : MerchantColors.lightTextPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Select every app that may list this product. Unselected apps will not show it. '
                          'BigK Wallet is the main storefront — leave it selected unless you intentionally hide it there.',
                          style: TextStyle(
                            fontSize: 12,
                            height: 1.35,
                            color: isDark ? Colors.white60 : MerchantColors.lightTextSecondary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (_channels.isEmpty)
                          Text(
                            'Channel list unavailable right now. This product will default to BigK Wallet only.',
                            style: TextStyle(
                              fontSize: 12,
                              color: MerchantColors.warning,
                              fontWeight: FontWeight.w600,
                            ),
                          )
                        else
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: _channels.map((channel) {
                              final key = channel['channel_key']?.toString() ?? '';
                              final name = channel['name']?.toString() ?? key;
                              final selected = selectedChannelKeys.contains(key);
                              final isBigk = key == 'bigk';
                              return FilterChip(
                                label: Text(isBigk ? '$name (main)' : name),
                                selected: selected,
                                showCheckmark: true,
                                onSelected: (value) {
                                  setDialogState(() {
                                    if (value) {
                                      selectedChannelKeys.add(key);
                                    } else {
                                      selectedChannelKeys.remove(key);
                                    }
                                  });
                                },
                              );
                            }).toList(),
                          ),
                        if (selectedChannelKeys.isEmpty) ...[
                          const SizedBox(height: 10),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: MerchantColors.warning.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'No channels selected — this product will not appear in any ecosystem app until you choose at least one.',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: isDark ? Colors.amber.shade200 : const Color(0xFF8A5A00),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Shipping Details Section
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.03)
                          : MerchantColors.lightBorder.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isDark ? Colors.white.withValues(alpha: 0.1) : MerchantColors.lightBorder,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Shipping Details',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: isDark ? Colors.white : MerchantColors.lightTextPrimary,
                              ),
                            ),
                            Row(
                              children: [
                                Text(
                                  'Physical Product',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: isDark ? Colors.white60 : MerchantColors.lightTextSecondary,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Switch(
                                  value: isPhysical,
                                  onChanged: (v) => setDialogState(() => isPhysical = v),
                                  activeColor: MerchantColors.primaryTeal,
                                ),
                              ],
                            ),
                          ],
                        ),
                        if (isPhysical) ...[
                          const SizedBox(height: 16),
                          Text(
                            'Weight',
                            style: TextStyle(
                              fontSize: 12,
                              color: isDark ? Colors.white70 : MerchantColors.lightTextSecondary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                flex: 2,
                                child: TextField(
                                  controller: weightController,
                                  decoration: InputDecoration(
                                    hintText: 'Weight',
                                    isDense: true,
                                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                                  ),
                                  keyboardType: TextInputType.numberWithOptions(decimal: true),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  value: weightUnit,
                                  decoration: InputDecoration(
                                    isDense: true,
                                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                                  ),
                                  items: [
                                    DropdownMenuItem(value: 'kg', child: Text('kg')),
                                    DropdownMenuItem(value: 'lb', child: Text('lb')),
                                    DropdownMenuItem(value: 'g', child: Text('g')),
                                    DropdownMenuItem(value: 'oz', child: Text('oz')),
                                  ],
                                  onChanged: (v) => setDialogState(() => weightUnit = v!),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Dimensions (L × W × H)',
                            style: TextStyle(
                              fontSize: 12,
                              color: isDark ? Colors.white70 : MerchantColors.lightTextSecondary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: lengthController,
                                  decoration: InputDecoration(
                                    hintText: 'L',
                                    isDense: true,
                                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                                  ),
                                  keyboardType: TextInputType.numberWithOptions(decimal: true),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 6),
                                child: Text('×', style: TextStyle(color: isDark ? Colors.white60 : Colors.grey)),
                              ),
                              Expanded(
                                child: TextField(
                                  controller: widthController,
                                  decoration: InputDecoration(
                                    hintText: 'W',
                                    isDense: true,
                                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                                  ),
                                  keyboardType: TextInputType.numberWithOptions(decimal: true),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 6),
                                child: Text('×', style: TextStyle(color: isDark ? Colors.white60 : Colors.grey)),
                              ),
                              Expanded(
                                child: TextField(
                                  controller: heightController,
                                  decoration: InputDecoration(
                                    hintText: 'H',
                                    isDense: true,
                                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                                  ),
                                  keyboardType: TextInputType.numberWithOptions(decimal: true),
                                ),
                              ),
                              const SizedBox(width: 8),
                              SizedBox(
                                width: 80,
                                child: DropdownButtonFormField<String>(
                                  value: dimensionUnit,
                                  isExpanded: true,
                                  decoration: InputDecoration(
                                    isDense: true,
                                    contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                                  ),
                                  items: [
                                    DropdownMenuItem(value: 'cm', child: Text('cm', style: TextStyle(fontSize: 13))),
                                    DropdownMenuItem(value: 'in', child: Text('in', style: TextStyle(fontSize: 13))),
                                  ],
                                  onChanged: (v) => setDialogState(() => dimensionUnit = v!),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Required for calculating shipping rates',
                            style: TextStyle(
                              fontSize: 11,
                              fontStyle: FontStyle.italic,
                              color: isDark ? Colors.white38 : Colors.grey,
                            ),
                          ),
                        ] else ...[
                          const SizedBox(height: 8),
                          Text(
                            'Digital product - no shipping required',
                            style: TextStyle(
                              fontSize: 12,
                              fontStyle: FontStyle.italic,
                              color: isDark ? Colors.white38 : Colors.grey,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  // Variants Section - Collapsible
                  Theme(
                    data: Theme.of(dialogContext).copyWith(
                      dividerColor: Colors.transparent,
                      splashColor: Colors.transparent,
                    ),
                    child: ExpansionTile(
                      tilePadding: EdgeInsets.zero,
                      childrenPadding: const EdgeInsets.only(top: 8),
                      initiallyExpanded: variantDrafts.isNotEmpty, // Expand if editing with variants
                      title: Row(
                        children: [
                          Icon(
                            Icons.tune,
                            size: 20,
                            color: isDark ? Colors.white70 : MerchantColors.lightTextSecondary,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Variants (optional)',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: isDark ? Colors.white : MerchantColors.lightTextPrimary,
                            ),
                          ),
                          if (variantDrafts.isNotEmpty) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: MerchantColors.primaryTeal.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '${variantDrafts.length}',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: MerchantColors.primaryTeal,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      subtitle: Text(
                        selectedCategory == null 
                            ? 'Select a category to see variant options'
                            : 'Add size, color, or other product variations',
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark ? Colors.white60 : MerchantColors.lightTextSecondary,
                        ),
                      ),
                      children: [
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.03)
                                : MerchantColors.lightBorder.withValues(alpha: 0.3),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isDark ? Colors.white.withValues(alpha: 0.1) : MerchantColors.lightBorder,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                        const SizedBox(height: 12),
                        // Dynamic variant attributes based on category
                        if (selectedCategory != null && currentVariantOptions.isNotEmpty)
                          ...currentVariantOptions.entries.map((entry) {
                            final attrName = entry.key;
                            final options = entry.value;
                            final selected = selectedVariantValues[attrName] ?? <String>{};
                            
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        attrName,
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w500,
                                          color: isDark ? Colors.white70 : MerchantColors.lightTextSecondary,
                                        ),
                                      ),
                                      const Spacer(),
                                      // Add custom option button
                                      TextButton.icon(
                                        onPressed: () async {
                                          final controller = TextEditingController();
                                          final result = await showDialog<String>(
                                            context: dialogContext,
                                            builder: (ctx) => AlertDialog(
                                              title: Text('Add custom $attrName'),
                                              content: TextField(
                                                controller: controller,
                                                decoration: InputDecoration(
                                                  hintText: 'Enter custom value',
                                                ),
                                                autofocus: true,
                                              ),
                                              actions: [
                                                TextButton(
                                                  onPressed: () => Navigator.pop(ctx),
                                                  child: Text('Cancel'),
                                                ),
                                                ElevatedButton(
                                                  onPressed: () => Navigator.pop(ctx, controller.text.trim()),
                                                  child: Text('Add'),
                                                ),
                                              ],
                                            ),
                                          );
                                          if (result != null && result.isNotEmpty) {
                                            setDialogState(() {
                                              if (!options.contains(result)) {
                                                options.add(result);
                                              }
                                              selected.add(result);
                                            });
                                          }
                                        },
                                        icon: Icon(Icons.add, size: 16),
                                        label: Text('Custom', style: TextStyle(fontSize: 12)),
                                        style: TextButton.styleFrom(
                                          padding: EdgeInsets.symmetric(horizontal: 8),
                                          minimumSize: Size(0, 28),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: options.map((opt) {
                                      final isSelected = selected.contains(opt);
                                      return FilterChip(
                                        label: Text(opt),
                                        selected: isSelected,
                                        showCheckmark: false,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        side: BorderSide(
                                          color: isSelected 
                                              ? MerchantColors.primaryTeal.withValues(alpha: 0.3)
                                              : (isDark ? Colors.white.withValues(alpha: 0.1) : Colors.grey.withValues(alpha: 0.2)),
                                          width: 1,
                                        ),
                                        backgroundColor: isDark 
                                            ? Colors.white.withValues(alpha: 0.08)
                                            : Colors.grey.withValues(alpha: 0.1),
                                        selectedColor: MerchantColors.primaryTeal.withValues(alpha: 0.25),
                                        labelStyle: TextStyle(
                                          color: isSelected 
                                              ? MerchantColors.primaryTeal 
                                              : (isDark ? Colors.white70 : MerchantColors.lightTextPrimary),
                                          fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                                        ),
                                        onSelected: (v) {
                                          setDialogState(() {
                                            if (v) {
                                              selected.add(opt);
                                            } else {
                                              selected.remove(opt);
                                            }
                                          });
                                        },
                                      );
                                    }).toList(),
                                  ),
                                ],
                              ),
                            );
                          }).toList()
                        // Fallback to legacy Size/Color for null/other categories
                        else if (selectedCategory == 'other' || selectedCategory == null) ...[
                          Text(
                            'Sizes',
                            style: TextStyle(
                              fontSize: 12,
                              color: isDark ? Colors.white70 : MerchantColors.lightTextSecondary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: sizeOptions.map((s) {
                              final selected = selectedSizes.contains(s);
                              return FilterChip(
                                label: Text(s),
                                selected: selected,
                                showCheckmark: false,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                side: BorderSide(
                                  color: selected 
                                      ? MerchantColors.primaryTeal.withValues(alpha: 0.3)
                                      : (isDark ? Colors.white.withValues(alpha: 0.1) : Colors.grey.withValues(alpha: 0.2)),
                                  width: 1,
                                ),
                                backgroundColor: isDark 
                                    ? Colors.white.withValues(alpha: 0.08)
                                    : Colors.grey.withValues(alpha: 0.1),
                                selectedColor: MerchantColors.primaryTeal.withValues(alpha: 0.25),
                                labelStyle: TextStyle(
                                  color: selected 
                                      ? MerchantColors.primaryTeal 
                                      : (isDark ? Colors.white70 : MerchantColors.lightTextPrimary),
                                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                                ),
                                onSelected: (v) {
                                  setDialogState(() {
                                    if (v) {
                                      selectedSizes.add(s);
                                    } else {
                                      selectedSizes.remove(s);
                                    }
                                  });
                                },
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Colors',
                            style: TextStyle(
                              fontSize: 12,
                              color: isDark ? Colors.white70 : MerchantColors.lightTextSecondary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: colorOptions.map((c) {
                              final selected = selectedColors.contains(c);
                              return FilterChip(
                                label: Text(c),
                                selected: selected,
                                showCheckmark: false,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                side: BorderSide(
                                  color: selected 
                                      ? MerchantColors.primaryTeal.withValues(alpha: 0.3)
                                      : (isDark ? Colors.white.withValues(alpha: 0.1) : Colors.grey.withValues(alpha: 0.2)),
                                  width: 1,
                                ),
                                backgroundColor: isDark 
                                    ? Colors.white.withValues(alpha: 0.08)
                                    : Colors.grey.withValues(alpha: 0.1),
                                selectedColor: MerchantColors.primaryTeal.withValues(alpha: 0.25),
                                labelStyle: TextStyle(
                                  color: selected 
                                      ? MerchantColors.primaryTeal 
                                      : (isDark ? Colors.white70 : MerchantColors.lightTextPrimary),
                                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                                ),
                                onSelected: (v) {
                                  setDialogState(() {
                                    if (v) {
                                      selectedColors.add(c);
                                    } else {
                                      selectedColors.remove(c);
                                    }
                                  });
                                },
                              );
                            }).toList(),
                          ),
                        ],
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: variantsLoading
                                    ? null
                                    : () {
                                        setDialogState(() {
                                          // Use category-specific attributes if available
                                          if (selectedCategory != null && currentVariantOptions.isNotEmpty) {
                                            // Generate combinations from all selected attribute values
                                            final attrNames = selectedVariantValues.keys.toList();
                                            final selectedLists = attrNames.map((name) {
                                              final set = selectedVariantValues[name] ?? {};
                                              return set.isEmpty ? [''] : set.toList();
                                            }).toList();
                                            
                                            // Cartesian product of all attribute values
                                            void generateCombos(int index, Map<String, String> current) {
                                              if (index == attrNames.length) {
                                                // Check if combo exists
                                                final exists = variantDrafts.any((d) {
                                                  for (final key in current.keys) {
                                                    if (d.attributes[key.toLowerCase()] != current[key]) return false;
                                                  }
                                                  return true;
                                                });
                                                if (!exists && current.values.any((v) => v.isNotEmpty)) {
                                                  variantDrafts.add(VariantDraft(
                                                    size: current['Size'] ?? '',
                                                    color: current['Color'] ?? '',
                                                    customAttributes: Map.from(current),
                                                  ));
                                                }
                                                return;
                                              }
                                              for (final val in selectedLists[index]) {
                                                generateCombos(index + 1, {...current, attrNames[index]: val});
                                              }
                                            }
                                            generateCombos(0, {});
                                          } else {
                                            // Legacy size/color generation
                                            final sizeList = selectedSizes.isEmpty ? <String>[''] : List<String>.from(selectedSizes);
                                            final colorList = selectedColors.isEmpty ? <String>[''] : List<String>.from(selectedColors);

                                            for (final size in sizeList) {
                                              for (final color in colorList) {
                                                final exists = variantDrafts.any((d) => d.size == size && d.color == color);
                                                if (exists) continue;
                                                variantDrafts.add(VariantDraft(size: size, color: color));
                                              }
                                            }
                                          }
                                        });
                                      },
                                child: const Text('Generate combinations'),
                              ),
                            ),
                            const SizedBox(width: 12),
                            IconButton(
                              onPressed: variantsLoading
                                  ? null
                                  : () {
                                      setDialogState(() {
                                        for (final d in variantDrafts) {
                                          if (d.id != null) {
                                            removedVariantIds.add(d.id!);
                                          }
                                          d.dispose();
                                        }
                                        variantDrafts.clear();
                                      });
                                    },
                              tooltip: 'Clear variants',
                              icon: const Icon(Icons.delete_outline),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (variantsLoading)
                          const Center(child: Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator()))
                        else if (variantDrafts.isEmpty)
                          Text(
                            selectedCategory == null 
                                ? 'Select a category first, then choose attributes and generate combinations.'
                                : 'Select attributes above, then generate combinations.',
                            style: TextStyle(
                              fontSize: 12,
                              color: isDark ? Colors.white60 : MerchantColors.lightTextSecondary,
                            ),
                          )
                        else
                          Column(
                            children: variantDrafts.map((d) {
                              return Container(
                                margin: const EdgeInsets.only(bottom: 12),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: isDark 
                                      ? Colors.white.withValues(alpha: 0.05)
                                      : Colors.grey.withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(10),
                                  // No border - modern minimal look
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            d.displayName,
                                            style: TextStyle(
                                              fontWeight: FontWeight.w600,
                                              color: isDark ? Colors.white : MerchantColors.lightTextPrimary,
                                            ),
                                          ),
                                        ),
                                        Switch(
                                          value: d.isActive,
                                          onChanged: (v) => setDialogState(() => d.isActive = v),
                                        ),
                                        IconButton(
                                          onPressed: () {
                                            setDialogState(() {
                                              if (d.id != null) {
                                                removedVariantIds.add(d.id!);
                                              }
                                              d.dispose();
                                              variantDrafts.remove(d);
                                            });
                                          },
                                          icon: const Icon(Icons.close),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: TextField(
                                            controller: d.stockController,
                                            decoration: const InputDecoration(
                                              labelText: 'Stock',
                                              isDense: true,
                                            ),
                                            keyboardType: TextInputType.number,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: TextField(
                                            controller: d.priceAdjustmentController,
                                            decoration: InputDecoration(
                                              labelText: 'Price adj ($_currencyCode)',
                                              isDense: true,
                                            ),
                                            keyboardType: TextInputType.number,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    TextField(
                                      controller: d.skuController,
                                      enabled: d.id == null || d.skuController.text.trim().isEmpty,
                                      decoration: InputDecoration(
                                        labelText: 'SKU (optional)',
                                        hintText: d.id != null && d.skuController.text.trim().isNotEmpty
                                            ? null
                                            : 'Auto-generated if empty',
                                        helperText: d.id != null && d.skuController.text.trim().isNotEmpty
                                            ? 'SKU cannot be changed'
                                            : null,
                                        isDense: true,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                      ], // Close Container Column children
                    ), // Close Container Column (child of Container)
                  ), // Close Container
                        ], // Close ExpansionTile children array
                      ), // Close ExpansionTile
                    ), // Close Theme
                  if (isUploading) ...[
                    const SizedBox(height: 16),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.grey.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Uploading...',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: isDark ? Colors.white70 : MerchantColors.lightTextSecondary,
                                ),
                              ),
                              Text(
                                '${(overallUploadProgress * 100).clamp(0, 100).toInt()}%',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: MerchantColors.primaryTeal,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: overallUploadProgress > 0 ? overallUploadProgress.clamp(0.0, 1.0) : null,
                              minHeight: 6,
                              backgroundColor: isDark ? Colors.white12 : Colors.grey.shade300,
                              valueColor: const AlwaysStoppedAnimation<Color>(MerchantColors.primaryTeal),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ], // Close main Column children (all form fields)
              ), // Close Column
            ), // Close SingleChildScrollView
          ), // Close SizedBox (content of AlertDialog)
          actions: [
            TextButton(
              onPressed: isUploading ? null : () => Navigator.pop(dialogContext),
              child: Text(context.tr('cancel')),
            ),
            ElevatedButton(
              onPressed: isUploading ? null : () async {
                if (nameController.text.isEmpty || priceController.text.isEmpty) {
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    SnackBar(
                      content: Text('Please fill in name and price'),
                      backgroundColor: MerchantColors.error,
                    ),
                  );
                  return;
                }
                
                setDialogState(() {
                  isUploading = true;
                  overallUploadProgress = 0.0;
                });

                void updateOverallProgress() {
                  final pending = imageDrafts.where((img) => img.bytes != null).toList();
                  if (pending.isNotEmpty) {
                    final total = pending.map((img) => img.uploadProgress).fold(0.0, (a, b) => a + b);
                    overallUploadProgress = total / pending.length;
                  }
                }
                
                // Calculate inventory from variant stocks if variants exist
                final computedInventory = status == 'out_of_stock'
                    ? 0
                    : variantDrafts.isNotEmpty
                        ? variantDrafts.fold<int>(0, (sum, d) => sum + (int.tryParse(d.stockController.text) ?? 0))
                        : int.tryParse(inventoryController.text) ?? 0;
                
                final skuText = skuController.text.trim();
                final data = {
                  'name': nameController.text,
                  'description': descriptionController.text,
                  if (skuText.isNotEmpty) 'sku': skuText,
                  'price': double.tryParse(priceController.text) ?? 0,
                  'fiat_price': double.tryParse(priceController.text) ?? 0,
                  'accepts_kcc_discount': acceptsKccDiscount,
                  if (maxKccDiscountController.text.isNotEmpty)
                    'max_kcc_discount_percent': double.tryParse(maxKccDiscountController.text),
                  'inventory': computedInventory,
                  'status': status,
                  if (selectedCategory != null) 'category': selectedCategory,
                  // Shipping fields
                  'is_physical': isPhysical,
                  if (isPhysical && weightController.text.isNotEmpty) 'weight': double.tryParse(weightController.text),
                  if (isPhysical) 'weight_unit': weightUnit,
                  if (isPhysical && lengthController.text.isNotEmpty) 'length': double.tryParse(lengthController.text),
                  if (isPhysical && widthController.text.isNotEmpty) 'width': double.tryParse(widthController.text),
                  if (isPhysical && heightController.text.isNotEmpty) 'height': double.tryParse(heightController.text),
                  if (isPhysical) 'dimension_unit': dimensionUnit,
                  'channel_keys': selectedChannelKeys.toList(),
                };

                try {
                  String productId;
                  if (isEditing) {
                    productId = product['id'].toString();

                    if (imagesDirty) {
                      final uploadTasks = imageDrafts.map((d) async {
                        if (d.url != null && d.url!.trim().isNotEmpty && d.bytes == null) {
                          return d.url!.trim();
                        }
                        if (d.bytes != null && d.name != null) {
                          setDialogState(() {
                            d.isUploading = true;
                            d.uploadProgress = 0.0;
                          });
                          final res = await _api.uploadProductImage(
                            productId,
                            d.bytes!.toList(),
                            d.name!,
                            onProgress: (p) {
                              setDialogState(() {
                                d.uploadProgress = p;
                                updateOverallProgress();
                              });
                            },
                          );
                          setDialogState(() {
                            d.isUploading = false;
                            d.uploadProgress = 1.0;
                            updateOverallProgress();
                          });
                          final url = res['image_url']?.toString();
                          return (url != null && url.trim().isNotEmpty) ? url.trim() : null;
                        }
                        return null;
                      });
                      final results = await Future.wait(uploadTasks);
                      final finalUrls = results.whereType<String>().toList();
                      data['images'] = finalUrls;
                      if (finalUrls.isNotEmpty) {
                        data['image_url'] = finalUrls.first;
                      }
                    }

                    await _api.updateProduct(productId, data);
                  } else {
                    final created = await _api.createProduct(data);
                    final idValue = created['id'];
                    if (idValue == null) {
                      throw Exception('Product created but no id returned');
                    }
                    productId = idValue.toString();

                    if (imageDrafts.isNotEmpty) {
                      final uploadTasks = imageDrafts.map((d) async {
                        if (d.bytes != null && d.name != null) {
                          setDialogState(() {
                            d.isUploading = true;
                            d.uploadProgress = 0.0;
                          });
                          final res = await _api.uploadProductImage(
                            productId,
                            d.bytes!.toList(),
                            d.name!,
                            onProgress: (p) {
                              setDialogState(() {
                                d.uploadProgress = p;
                                updateOverallProgress();
                              });
                            },
                          );
                          setDialogState(() {
                            d.isUploading = false;
                            d.uploadProgress = 1.0;
                            updateOverallProgress();
                          });
                          final url = res['image_url']?.toString();
                          return (url != null && url.trim().isNotEmpty) ? url.trim() : null;
                        }
                        if (d.url != null && d.url!.trim().isNotEmpty) {
                          return d.url!.trim();
                        }
                        return null;
                      });
                      final results = await Future.wait(uploadTasks);
                      final finalUrls = results.whereType<String>().toList();
                      if (finalUrls.isNotEmpty) {
                        await _api.setProductImages(
                          productId,
                          finalUrls,
                          coverUrl: finalUrls.first,
                        );
                      }
                    }
                  }

                  if (removedVariantIds.isNotEmpty || variantDrafts.isNotEmpty) {
                    final deleteTasks = removedVariantIds.map((variantId) => _api.deleteProductVariant(productId, variantId));
                    await Future.wait(deleteTasks);

                    final variantTasks = variantDrafts.map((d) async {
                      final stock = status == 'out_of_stock'
                          ? 0
                          : int.tryParse(d.stockController.text) ?? 0;
                      final priceAdj = double.tryParse(d.priceAdjustmentController.text) ?? 0;
                      final sku = d.skuController.text.trim();

                      final payload = <String, dynamic>{
                        'name': d.displayName,
                        'sku': sku.isEmpty ? null : sku,
                        'price_adjustment': priceAdj,
                        'stock': stock,
                        'attributes': d.attributes,
                        'is_active': d.isActive,
                      };

                      if (d.id == null) {
                        final createdVariant = await _api.createProductVariant(productId, payload);
                        d.id = createdVariant['id']?.toString();
                      } else {
                        await _api.updateProductVariant(productId, d.id!, payload);
                      }
                    });
                    await Future.wait(variantTasks);
                  }
                  
                  if (dialogContext.mounted) {
                    Navigator.pop(dialogContext);
                    _loadProducts();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(isEditing ? context.tr('product_updated') : context.tr('product_added')),
                        backgroundColor: MerchantColors.success,
                      ),
                    );
                  }
                } catch (e) {
                  setDialogState(() {
                    isUploading = false;
                    for (final d in imageDrafts) {
                      d.isUploading = false;
                    }
                  });
                  if (dialogContext.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('${context.tr('error')}: $e'), backgroundColor: MerchantColors.error),
                    );
                  }
                }
              },
              child: isUploading
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${(overallUploadProgress * 100).clamp(0, 100).toInt()}%',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                        ),
                      ],
                    )
                  : Text(context.tr('save')),
            ),
          ],
        );
        },
      ),
    );
  }

  Future<void> _deleteProduct(Map<String, dynamic> product) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(context.tr('delete_product')),
        content: Text(context.tr('delete_product_confirm')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(context.tr('cancel')),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(backgroundColor: MerchantColors.error),
            child: Text(context.tr('delete')),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await _api.deleteProduct(product['id'].toString());
        _loadProducts();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(context.tr('product_deleted')), backgroundColor: MerchantColors.success),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('${context.tr('error')}: $e'), backgroundColor: MerchantColors.error),
          );
        }
      }
    }
  }

  Future<void> _showExportDialog(Map<String, dynamic> product) async {
    final metadata = (product['metadata'] is Map) ? product['metadata'] as Map : {};
    final bool isShopifyExported = metadata['shopify_id'] != null;
    final bool isWixExported = metadata['wix_id'] != null;

    String selectedPlatform = 'shopify';
    if (_wixConnected && !_shopifyConnected) {
      selectedPlatform = 'wix';
    } else if (_shopifyConnected && !_wixConnected) {
      selectedPlatform = 'shopify';
    } else if (_wixConnected && _shopifyConnected) {
      if (isWixExported && !isShopifyExported) {
        selectedPlatform = 'wix';
      } else if (isShopifyExported && !isWixExported) {
        selectedPlatform = 'shopify';
      } else {
        selectedPlatform = 'wix';
      }
    }

    final productIdValue = product['id'];
    final productIdInt = productIdValue is int ? productIdValue : int.parse(productIdValue.toString());

    bool isExporting = false;
    bool isLoadingPreview = false;
    Map<String, dynamic>? previewData;
    String? previewError;
    final overrideController = TextEditingController();
    bool previewLoadedForPlatform = false;
    bool isPreviewExpanded = false;

    await showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          final isDark = Theme.of(context).brightness == Brightness.dark;

          void loadPreview([double? override]) {
            setDialogState(() {
              isLoadingPreview = true;
              previewError = null;
            });
            _api.getExportPreview(
              productIdInt,
              platform: selectedPlatform,
              priceOverride: override,
            ).then((res) {
              setDialogState(() {
                isLoadingPreview = false;
                previewData = res['preview'] is Map ? Map<String, dynamic>.from(res['preview'] as Map) : null;
                previewLoadedForPlatform = true;
              });
            }).catchError((e) {
              setDialogState(() {
                isLoadingPreview = false;
                previewError = e.toString();
                previewLoadedForPlatform = true;
              });
            });
          }

          if (!previewLoadedForPlatform && !isLoadingPreview) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              loadPreview();
            });
          }

          return AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.cloud_upload, color: MerchantColors.primaryTeal),
                SizedBox(width: 12),
                Text('Export Product'),
              ],
            ),
            content: SizedBox(
              width: 520,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Export "${product['name']}" to an external platform:',
                      style: const TextStyle(fontSize: 14),
                    ),
                    const SizedBox(height: 16),
                    // Platform selection
                    Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: isExporting
                                ? null
                                : () {
                                    setDialogState(() {
                                      selectedPlatform = 'shopify';
                                      previewLoadedForPlatform = false;
                                    });
                                    loadPreview();
                                  },
                            child: Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: selectedPlatform == 'shopify'
                                    ? MerchantColors.primaryTeal.withOpacity(0.1)
                                    : Colors.grey.withOpacity(0.05),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: selectedPlatform == 'shopify'
                                      ? MerchantColors.primaryTeal
                                      : Colors.grey.withOpacity(0.3),
                                  width: selectedPlatform == 'shopify' ? 2 : 1,
                                ),
                              ),
                              child: Column(
                                children: [
                                  Icon(
                                    Icons.shopping_bag,
                                    size: 32,
                                    color: selectedPlatform == 'shopify'
                                        ? MerchantColors.primaryTeal
                                        : Colors.grey,
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Shopify',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: selectedPlatform == 'shopify'
                                          ? MerchantColors.primaryTeal
                                          : Colors.grey,
                                    ),
                                  ),
                                  if (isShopifyExported) ...[
                                    const SizedBox(height: 4),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: Colors.green.withOpacity(0.15),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: const Text(
                                        'Exported',
                                        style: TextStyle(fontSize: 10, color: Colors.green, fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: GestureDetector(
                            onTap: isExporting
                                ? null
                                : () {
                                    setDialogState(() {
                                      selectedPlatform = 'wix';
                                      previewLoadedForPlatform = false;
                                    });
                                    loadPreview();
                                  },
                            child: Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: selectedPlatform == 'wix'
                                    ? MerchantColors.primaryTeal.withOpacity(0.1)
                                    : Colors.grey.withOpacity(0.05),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: selectedPlatform == 'wix'
                                      ? MerchantColors.primaryTeal
                                      : Colors.grey.withOpacity(0.3),
                                  width: selectedPlatform == 'wix' ? 2 : 1,
                                ),
                              ),
                              child: Column(
                                children: [
                                  Icon(
                                    Icons.web,
                                    size: 32,
                                    color: selectedPlatform == 'wix'
                                        ? MerchantColors.primaryTeal
                                        : Colors.grey,
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Wix',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: selectedPlatform == 'wix'
                                          ? MerchantColors.primaryTeal
                                          : Colors.grey,
                                    ),
                                  ),
                                  if (isWixExported) ...[
                                    const SizedBox(height: 4),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: Colors.green.withOpacity(0.15),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: const Text(
                                        'Exported',
                                        style: TextStyle(fontSize: 10, color: Colors.green, fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),

                    if (selectedPlatform == 'wix' || selectedPlatform == 'shopify') ...[
                      const SizedBox(height: 16),
                      if (isLoadingPreview)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 20),
                          child: Center(
                            child: Column(
                              children: [
                                SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2)),
                                SizedBox(height: 8),
                                Text('Calculating export pricing & rounding...', style: TextStyle(fontSize: 12)),
                              ],
                            ),
                          ),
                        )
                      else if (previewError != null)
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: MerchantColors.error.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text('Pricing preview error: $previewError', style: TextStyle(color: MerchantColors.error, fontSize: 12)),
                        )
                      else if (previewData != null) ...[
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: isDark ? Colors.white.withOpacity(0.04) : MerchantColors.primaryTeal.withOpacity(0.04),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: isDark ? Colors.white.withOpacity(0.08) : MerchantColors.primaryTeal.withOpacity(0.15),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              InkWell(
                                borderRadius: BorderRadius.circular(6),
                                onTap: () => setDialogState(() => isPreviewExpanded = !isPreviewExpanded),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 2),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.calculate, size: 18, color: MerchantColors.primaryTeal),
                                      const SizedBox(width: 8),
                                      const Expanded(
                                        child: Text(
                                          'Price Conversion & Rounding Preview',
                                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF0C6EFC).withValues(alpha: 0.1),
                                          borderRadius: BorderRadius.circular(4),
                                        ),
                                        child: Text(
                                          'Target: ${previewData!['target_currency']}',
                                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF0C6EFC)),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Icon(
                                        isPreviewExpanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                                        size: 20,
                                        color: isDark ? Colors.white70 : Colors.black54,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              if (isPreviewExpanded) ...[
                                const Divider(height: 18),
                                // PlenorHub Stored Price
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        const Text('PlenorHub Original Price:', style: TextStyle(fontSize: 12, color: Colors.grey)),
                                        Text(
                                          '${previewData!['source_currency']} ${(previewData!['source_price'] as num).toDouble().toStringAsFixed(2)}',
                                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                                        ),
                                      ],
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: Colors.green.withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: const Text('Preserved in PlenorHub', style: TextStyle(fontSize: 10, color: Colors.green, fontWeight: FontWeight.bold)),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                // Exchange Rate
                                Text(
                                  'Exchange rate: 1 ${previewData!['source_currency']} = ${(previewData!['exchange_rate'] as num).toDouble().toStringAsFixed(4)} ${previewData!['target_currency']} (${previewData!['rate_mode'].toString().toUpperCase()})',
                                  style: const TextStyle(fontSize: 11, color: Colors.grey),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Raw converted: ${previewData!['target_currency']} ${(previewData!['raw_converted_price'] as num).toDouble().toStringAsFixed(2)}',
                                  style: const TextStyle(fontSize: 11, color: Colors.grey),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Applied rule: ${previewData!['rounding_method']} (Increment: ${previewData!['rounding_increment']}) → ${previewData!['target_currency']} ${(previewData!['rounded_price'] as num).toDouble().toStringAsFixed(2)}',
                                  style: const TextStyle(fontSize: 11, color: Colors.grey),
                                ),
                                const SizedBox(height: 12),
                                // Manual Override input
                                Row(
                                  children: [
                                    Expanded(
                                      child: TextField(
                                        controller: overrideController,
                                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                        decoration: InputDecoration(
                                          labelText: 'Manual Price Override (${previewData!['target_currency']})',
                                          hintText: 'e.g. 44.90',
                                          isDense: true,
                                          border: const OutlineInputBorder(),
                                          prefixText: '${previewData!['target_currency']} ',
                                        ),
                                        onSubmitted: (val) {
                                          final double? parsed = val.trim().isNotEmpty ? double.tryParse(val.trim()) : null;
                                          loadPreview(parsed);
                                        },
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    OutlinedButton(
                                      onPressed: () {
                                        final double? parsed = overrideController.text.trim().isNotEmpty
                                            ? double.tryParse(overrideController.text.trim())
                                            : null;
                                        loadPreview(parsed);
                                      },
                                      child: const Text('Apply'),
                                    ),
                                    if (overrideController.text.trim().isNotEmpty) ...[
                                      const SizedBox(width: 4),
                                      IconButton(
                                        tooltip: 'Clear override',
                                        icon: const Icon(Icons.clear, size: 18),
                                        onPressed: () {
                                          overrideController.clear();
                                          loadPreview(null);
                                        },
                                      ),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 12),
                                // Final price display
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                  decoration: BoxDecoration(
                                    color: MerchantColors.primaryTeal.withOpacity(0.12),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: MerchantColors.primaryTeal.withOpacity(0.3)),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text('Final Price on ${selectedPlatform == 'shopify' ? 'Shopify' : 'Wix'}:', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500)),
                                          Text(
                                            '${previewData!['target_currency']} ${(previewData!['final_export_price'] as num).toDouble().toStringAsFixed(2)}',
                                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: MerchantColors.primaryTeal),
                                          ),
                                        ],
                                      ),
                                      if (previewData!['is_overridden'] == true)
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: Colors.amber.withOpacity(0.2),
                                            borderRadius: BorderRadius.circular(4),
                                          ),
                                          child: const Text('Manual Override', style: TextStyle(fontSize: 10, color: Colors.amber, fontWeight: FontWeight.bold)),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ],

                    if (isExporting) ...[
                      const SizedBox(height: 16),
                      const Center(child: CircularProgressIndicator()),
                      const SizedBox(height: 8),
                      Center(child: Text('Exporting & verifying with ${selectedPlatform == 'shopify' ? 'Shopify' : 'Wix'}...', style: const TextStyle(fontSize: 12))),
                    ],
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: isExporting ? null : () => Navigator.pop(dialogContext),
                child: const Text('Cancel'),
              ),
              ElevatedButton.icon(
                onPressed: isExporting
                    ? null
                    : () async {
                        setDialogState(() => isExporting = true);
                        try {
                          final bool isCurrentPlatformExported = selectedPlatform == 'shopify' ? isShopifyExported : isWixExported;
                          final double? overridePrice = overrideController.text.trim().isNotEmpty
                              ? double.tryParse(overrideController.text.trim())
                              : null;

                          final result = await _api.exportProduct(
                            productIdInt,
                            platform: selectedPlatform,
                            force: isCurrentPlatformExported,
                            priceOverride: overridePrice,
                          );
                          Navigator.pop(dialogContext);
                          if (mounted) {
                            ScaffoldMessenger.of(this.context).showSnackBar(
                              SnackBar(
                                content: Text(result['message'] ?? 'Product exported successfully!'),
                                backgroundColor: MerchantColors.success,
                              ),
                            );
                            await _loadProducts();
                          }
                        } catch (e) {
                          setDialogState(() => isExporting = false);
                          ScaffoldMessenger.of(dialogContext).showSnackBar(
                            SnackBar(
                              content: Text('Export failed: $e'),
                              backgroundColor: MerchantColors.error,
                            ),
                          );
                        }
                      },
                icon: const Icon(Icons.cloud_upload),
                label: Text(
                  (selectedPlatform == 'shopify' ? isShopifyExported : isWixExported)
                      ? 'Re-export to ${selectedPlatform == 'shopify' ? 'Shopify' : 'Wix'}'
                      : 'Export to ${selectedPlatform == 'shopify' ? 'Shopify' : 'Wix'}',
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: MerchantColors.primaryTeal,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _showBulkChannelsDialog() async {
    if (_selectedProductIds.isEmpty) return;
    if (_channels.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Channels are not available right now. Try again in a moment.'),
            backgroundColor: MerchantColors.warning,
          ),
        );
      }
      return;
    }

    final selected = _defaultChannelKeys().toSet();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    await showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) {
          return AlertDialog(
            title: const Text('Set display channels'),
            content: Container(
              width: MediaQuery.of(dialogContext).size.width * 0.95,
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Apply to ${_selectedProductIds.length} selected product(s).',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.white : MerchantColors.lightTextPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'This replaces each product’s current channel selection. '
                    'Apps not selected will stop showing those products.',
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.35,
                      color: isDark ? Colors.white70 : MerchantColors.lightTextSecondary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: _channels.map((channel) {
                      final key = channel['channel_key']?.toString() ?? '';
                      final name = channel['name']?.toString() ?? key;
                      final isSelected = selected.contains(key);
                      return FilterChip(
                        label: Text(key == 'bigk' ? '$name (main)' : name),
                        selected: isSelected,
                        showCheckmark: true,
                        onSelected: (value) {
                          setDialogState(() {
                            if (value) {
                              selected.add(key);
                            } else {
                              selected.remove(key);
                            }
                          });
                        },
                      );
                    }).toList(),
                  ),
                  if (selected.isEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      'Warning: empty selection unpublishes these products from every app.',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: MerchantColors.warning,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () async {
                  final confirmEmpty = selected.isEmpty
                      ? await showDialog<bool>(
                          context: dialogContext,
                          builder: (ctx) => AlertDialog(
                            title: const Text('Unpublish from all apps?'),
                            content: Text(
                              'None of the selected products will appear in BigK, Kincore, or other apps until channels are set again.',
                            ),
                            actions: [
                              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Go back')),
                              ElevatedButton(
                                onPressed: () => Navigator.pop(ctx, true),
                                style: ElevatedButton.styleFrom(backgroundColor: MerchantColors.error),
                                child: const Text('Unpublish all'),
                              ),
                            ],
                          ),
                        )
                      : true;
                  if (confirmEmpty != true) return;

                  setState(() => _isBulkChannelsUpdating = true);
                  try {
                    await _api.bulkSetProductChannels(
                      productIds: _selectedProductIds.toList(),
                      channelKeys: selected.toList(),
                      mode: 'set',
                    );
                    if (dialogContext.mounted) Navigator.pop(dialogContext);
                    if (mounted) {
                      final labels = selected.isEmpty
                          ? 'no channels (hidden everywhere)'
                          : selected.map(_channelLabel).join(', ');
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Updated ${_selectedProductIds.length} products → $labels'),
                          backgroundColor: MerchantColors.success,
                        ),
                      );
                      setState(() {
                        _selectionMode = false;
                        _selectedProductIds.clear();
                      });
                      _loadProducts();
                    }
                  } catch (e) {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Failed to update channels: $e'),
                          backgroundColor: MerchantColors.error,
                        ),
                      );
                    }
                  } finally {
                    if (mounted) setState(() => _isBulkChannelsUpdating = false);
                  }
                },
                child: const Text('Apply'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _showBulkExportDialog() async {
    String selectedPlatform = _shopifyConnected ? 'shopify' : 'wix';
    bool isExporting = false;
    
    final productCount = _selectedProductIds.length;
    
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: Row(
              children: [
                Icon(Icons.cloud_upload, color: MerchantColors.primaryTeal),
                const SizedBox(width: 12),
                Text('Export $productCount Products'),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!isExporting) ...[
                  const Text(
                    'Select the platform to export your products to:',
                    style: TextStyle(fontSize: 14),
                  ),
                  const SizedBox(height: 16),
                  // Platform selection
                  Row(
                    children: [
                      if (_shopifyConnected)
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setDialogState(() => selectedPlatform = 'shopify'),
                            child: Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: selectedPlatform == 'shopify'
                                    ? const Color(0xFF95BF47).withOpacity(0.15)
                                    : Colors.grey.withOpacity(0.05),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: selectedPlatform == 'shopify'
                                      ? const Color(0xFF95BF47)
                                      : Colors.grey.withOpacity(0.3),
                                  width: selectedPlatform == 'shopify' ? 2 : 1,
                                ),
                              ),
                              child: Column(
                                children: [
                                  Icon(
                                    Icons.shopping_bag,
                                    size: 32,
                                    color: selectedPlatform == 'shopify'
                                        ? const Color(0xFF95BF47)
                                        : Colors.grey,
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Shopify',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: selectedPlatform == 'shopify'
                                          ? const Color(0xFF95BF47)
                                          : Colors.grey,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      if (_shopifyConnected && _wixConnected)
                        const SizedBox(width: 12),
                      if (_wixConnected)
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setDialogState(() => selectedPlatform = 'wix'),
                            child: Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: selectedPlatform == 'wix'
                                    ? const Color(0xFF0C6EFC).withOpacity(0.15)
                                    : Colors.grey.withOpacity(0.05),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: selectedPlatform == 'wix'
                                      ? const Color(0xFF0C6EFC)
                                      : Colors.grey.withOpacity(0.3),
                                  width: selectedPlatform == 'wix' ? 2 : 1,
                                ),
                              ),
                              child: Column(
                                children: [
                                  Icon(
                                    Icons.web,
                                    size: 32,
                                    color: selectedPlatform == 'wix'
                                        ? const Color(0xFF0C6EFC)
                                        : Colors.grey,
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Wix',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: selectedPlatform == 'wix'
                                          ? const Color(0xFF0C6EFC)
                                          : Colors.grey,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 14),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: (selectedPlatform == 'shopify' ? const Color(0xFF95BF47) : const Color(0xFF0C6EFC)).withOpacity(0.08),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: (selectedPlatform == 'shopify' ? const Color(0xFF95BF47) : const Color(0xFF0C6EFC)).withOpacity(0.2)),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.info_outline, size: 18, color: selectedPlatform == 'shopify' ? const Color(0xFF95BF47) : const Color(0xFF0C6EFC)),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Each product price will be converted and rounded according to your ${selectedPlatform == 'shopify' ? 'Shopify' : 'Wix'} store currency settings.',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ] else ...[
                  // Export progress
                  const Center(
                    child: Column(
                      children: [
                        CircularProgressIndicator(),
                        SizedBox(height: 16),
                        Text('Exporting products...', style: TextStyle(fontWeight: FontWeight.w500)),
                      ],
                    ),
                  ),
                ],
              ],
            ),
            actions: [
              TextButton(
                onPressed: isExporting ? null : () => Navigator.pop(dialogContext),
                child: const Text('Cancel'),
              ),
              if (!isExporting)
                ElevatedButton.icon(
                  onPressed: () async {
                    setDialogState(() => isExporting = true);
                    setState(() => _isExportingBulk = true);
                    
                    try {
                      final result = await _api.exportProductsBulk(
                        productIds: _selectedProductIds.toList(),
                        platform: selectedPlatform,
                        force: true,
                      );
                      
                      Navigator.pop(dialogContext);
                      
                      final results = result['results'] as Map<String, dynamic>? ?? {};
                      final exportedCount = results['success'] as int? ?? 0;
                      final failedCount = results['failed'] as int? ?? 0;
                      
                      if (mounted) {
                        ScaffoldMessenger.of(this.context).showSnackBar(
                          SnackBar(
                            content: Text(result['message'] ?? 
                                'Exported $exportedCount products, $failedCount failed'),
                            backgroundColor: failedCount == 0 
                                ? MerchantColors.success 
                                : MerchantColors.warning,
                          ),
                        );
                        
                        // Reset selection mode and reload sync status
                        setState(() {
                          _selectionMode = false;
                          _selectedProductIds.clear();
                          _isExportingBulk = false;
                        });
                        _loadSyncStatus();
                      }
                    } catch (e) {
                      setDialogState(() => isExporting = false);
                      setState(() => _isExportingBulk = false);
                      if (dialogContext.mounted) {
                        ScaffoldMessenger.of(dialogContext).showSnackBar(
                          SnackBar(
                            content: Text('Export failed: $e'),
                            backgroundColor: MerchantColors.error,
                          ),
                        );
                      }
                    }
                  },
                  icon: const Icon(Icons.cloud_upload),
                  label: Text('Export to ${selectedPlatform == 'shopify' ? 'Shopify' : 'Wix'}'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: selectedPlatform == 'shopify' 
                        ? const Color(0xFF95BF47) 
                        : const Color(0xFF0C6EFC),
                    foregroundColor: Colors.white,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bool isMobile = MediaQuery.of(context).size.width < 600;

    final headerTitle = Text(
      _selectionMode 
          ? '${_selectedProductIds.length} selected'
          : context.tr('products'),
      style: TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.bold,
        color: isDark ? Colors.white : MerchantColors.lightTextPrimary,
      ),
    );

    final actionsWrapList = [
      if (_selectionMode) ...[
        if (_selectedProductIds.isNotEmpty && _channels.isNotEmpty)
          OutlinedButton.icon(
            onPressed: _isBulkChannelsUpdating ? null : () => _showBulkChannelsDialog(),
            icon: _isBulkChannelsUpdating
                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.storefront_outlined, size: 18),
            label: Text(_isBulkChannelsUpdating ? 'Updating...' : 'Set Channels'),
          ),
        if (_selectedProductIds.isNotEmpty && (_shopifyConnected || _wixConnected))
          ElevatedButton.icon(
            onPressed: _isExportingBulk ? null : () => _showBulkExportDialog(),
            icon: _isExportingBulk 
                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.cloud_upload, size: 18),
            label: Text(_isExportingBulk ? 'Exporting...' : 'Export Selected'),
            style: ElevatedButton.styleFrom(
              backgroundColor: MerchantColors.primaryTeal,
            ),
          ),
        TextButton.icon(
          onPressed: () {
            setState(() {
              if (_selectedProductIds.length == _products.length) {
                _selectedProductIds.clear();
              } else {
                _selectedProductIds = _products.map((p) => p['id'] as int).toSet();
              }
            });
          },
          icon: Icon(
            _selectedProductIds.length == _products.length 
                ? Icons.deselect 
                : Icons.select_all,
            size: 18,
          ),
          label: Text(_selectedProductIds.length == _products.length ? 'Deselect All' : 'Select All'),
        ),
        OutlinedButton(
          onPressed: () => setState(() {
            _selectionMode = false;
            _selectedProductIds.clear();
          }),
          child: const Text('Cancel'),
        ),
      ] else ...[
        // Toggle selection mode button
        if (_products.isNotEmpty)
          OutlinedButton.icon(
            onPressed: () => setState(() => _selectionMode = true),
            icon: const Icon(Icons.checklist, size: 18),
            label: Text((_shopifyConnected || _wixConnected) ? 'Bulk actions' : 'Select'),
          ),
        ElevatedButton.icon(
          onPressed: _storeSetupComplete ? () => _showProductDialog() : _showStoreSetupRequiredDialog,
          icon: const Icon(Icons.add),
          label: Text(context.tr('add_product')),
        ),
      ],
    ];

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          isMobile
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    headerTitle,
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: actionsWrapList,
                    ),
                  ],
                )
              : Row(
                  children: [
                    Expanded(child: headerTitle),
                    Row(
                      children: actionsWrapList.map((widget) {
                        return Padding(
                          padding: const EdgeInsets.only(left: 8),
                          child: widget,
                        );
                      }).toList(),
                    ),
                  ],
                ),
          const SizedBox(height: 24),

          // Filters
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: '${context.tr('search')}...',
                    prefixIcon: const Icon(Icons.search),
                  ),
                  onSubmitted: (_) => _loadProducts(),
                ),
              ),
              const SizedBox(width: 16),
              DropdownButton<String>(
                value: _statusFilter,
                items: [
                  DropdownMenuItem(value: 'all', child: Text(context.tr('all_products'))),
                  DropdownMenuItem(value: 'active', child: Text(context.tr('active'))),
                  DropdownMenuItem(value: 'out_of_stock', child: Text(context.tr('out_of_stock'))),
                  DropdownMenuItem(value: 'archived', child: Text(context.tr('archived'))),
                ],
                onChanged: (v) {
                  setState(() => _statusFilter = v!);
                  _loadProducts();
                },
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Products grid
          Expanded(
            child: _isLoading
                ? Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(_error!, style: const TextStyle(color: MerchantColors.error)),
                            const SizedBox(height: 16),
                            ElevatedButton(onPressed: _loadProducts, child: Text(context.tr('retry'))),
                          ],
                        ),
                      )
                    : _products.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.inventory_2_outlined, size: 64, color: isDark ? Colors.white24 : Colors.black12),
                                const SizedBox(height: 16),
                                Text(context.tr('no_products'), style: TextStyle(color: isDark ? Colors.white54 : MerchantColors.lightTextSecondary)),
                                const SizedBox(height: 16),
                                ElevatedButton.icon(
                                  onPressed: _storeSetupComplete ? () => _showProductDialog() : _showStoreSetupRequiredDialog,
                                  icon: const Icon(Icons.add),
                                  label: Text(context.tr('add_first_product')),
                                ),
                              ],
                            ),
                          )
                        : GridView.builder(
                            padding: const EdgeInsets.only(bottom: 80),
                            gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                              maxCrossAxisExtent: 320,
                              childAspectRatio: isMobile ? 0.68 : 0.85,
                              crossAxisSpacing: 16,
                              mainAxisSpacing: 16,
                            ),
                            itemCount: _products.length,
                            itemBuilder: (context, index) {
                              final product = _products[index];
                              final rawId = product['id'];
                              final productId = rawId is int ? rawId : int.parse(rawId.toString());
                              final syncStatus = _syncStatus[productId] ?? {};
                              
                              return ProductCard(
                                product: product,
                                isDark: isDark,
                                onEdit: () => _showProductDialog(product),
                                onDelete: () => _deleteProduct(product),
                                onExport: (_storeSetupComplete && (_shopifyConnected || _wixConnected)) 
                                    ? () => _showExportDialog(product)
                                    : null,
                                isSelectionMode: _selectionMode,
                                isSelected: _selectedProductIds.contains(productId),
                                onSelectChanged: (selected) {
                                  setState(() {
                                    if (selected) {
                                      _selectedProductIds.add(productId);
                                    } else {
                                      _selectedProductIds.remove(productId);
                                    }
                                  });
                                },
                                syncedOnShopify: syncStatus['shopify'] == true,
                                syncedOnWix: syncStatus['wix'] == true,
                              );
                            },
                          ),
          ),
        ],
      ),
    );
  }
}


