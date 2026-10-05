import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:universal_html/html.dart' as html;

import '../../services/image_compress_service.dart';
import '../../services/localization_service.dart';
import '../../services/merchant_api.dart';
import '../../services/merchant_auth_service.dart';
import '../../services/settings_service.dart';
import '../../theme/merchant_theme.dart';
import '../widgets/logo_rescale_dialog.dart';
import 'payout_settings_screen.dart';
import 'pickup_addresses_screen.dart';
import 'shipping_settings_screen.dart';
import '../../data/address_data.dart';

class MerchantSettingsScreen extends StatefulWidget {
  const MerchantSettingsScreen({super.key, this.onProfileSaved});

  final VoidCallback? onProfileSaved;

  @override
  State<MerchantSettingsScreen> createState() => _MerchantSettingsScreenState();
}

class _MerchantSettingsScreenState extends State<MerchantSettingsScreen>
    with SingleTickerProviderStateMixin {
  final _api = MerchantApi.instance;
  final _authService = MerchantAuthService();
  final _settings = SettingsService.instance;

  late TabController _tabController;

  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _phoneController = TextEditingController();
  final _contactPersonController = TextEditingController();
  final _cityController = TextEditingController();
  final _cashbackController = TextEditingController();
  final _categoryFieldKey = GlobalKey();

  bool _isLoading = true;
  bool _isSaving = false;
  bool _isUploadingLogo = false;
  bool _isUploadingBanner = false;
  bool _categoriesExpanded = false;
  int _validationShakeTick = 0;
  String? _error;
  String? _currentLogoUrl;
  String? _currentBannerUrl;
  String? _profileName;
  final Set<String> _invalidFields = {};

  List<Map<String, dynamic>> _currencies = [];
  List<Map<String, dynamic>> _categories = [];
  Set<String> _selectedCategories = {};
  String? _selectedCurrency;
  String? _selectedCountryCode;
  String? _selectedState;

  // Integration states
  bool _shopifyConnected = false;
  String? _shopifyShopDomain;
  bool _loadingShopifyStatus = false;
  bool _importingShopify = false;
  bool _wixConnected = false;
  bool _loadingWixStatus = false;
  Map<String, dynamic>? _wixCurrencySettings;
  Map<String, dynamic>? _exportPricingSettings;
  Map<String, dynamic>? _exportPricingStores;
  StreamSubscription? _messageSubscription;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadProfile();
    _loadIntegrationStatus();

    try {
      _messageSubscription = html.window.onMessage.listen((event) {
        try {
          String? type;
          if (event.data is Map) {
            type = (event.data as Map)['type']?.toString();
          } else if (event.data is String) {
            final raw = event.data as String;
            if (raw.contains('WIX_CONNECTED') || raw.contains('SHOPIFY_CONNECTED')) {
              try {
                final decoded = jsonDecode(raw);
                if (decoded is Map) {
                  type = decoded['type']?.toString();
                }
              } catch (_) {
                if (raw.contains('WIX_CONNECTED')) type = 'WIX_CONNECTED';
                if (raw.contains('SHOPIFY_CONNECTED')) type = 'SHOPIFY_CONNECTED';
              }
            }
          } else if (event.data != null) {
            final raw = event.data.toString();
            if (raw.contains('WIX_CONNECTED')) type = 'WIX_CONNECTED';
            if (raw.contains('SHOPIFY_CONNECTED')) type = 'SHOPIFY_CONNECTED';
          }

          if (type == 'WIX_CONNECTED' || type == 'SHOPIFY_CONNECTED') {
            _loadIntegrationStatus();
          }
        } catch (e) {
          debugPrint('[Integrations] Message listener parse error: $e');
        }
      });
    } catch (e) {
      debugPrint('[Integrations] Message listener init: $e');
    }
  }

  Future<void> _loadIntegrationStatus() async {
    setState(() {
      _loadingShopifyStatus = true;
      _loadingWixStatus = true;
    });

    // Load Shopify status
    try {
      final status = await _api.getShopifyStatus();

      setState(() {
        _shopifyConnected = status['connected'] == true;
        _shopifyShopDomain = status['shop_domain'] as String?;
      });
    } catch (e) {
      debugPrint('[Integrations] Error loading Shopify status: $e');
    }
    setState(() => _loadingShopifyStatus = false);

    // Load Wix status
    try {
      final wixStatus = await _api.getWixStatus();
      final isConn = wixStatus['connected'] == true;
      Map<String, dynamic>? currencySettings;
      if (wixStatus['currency_settings'] is Map) {
        currencySettings = Map<String, dynamic>.from(wixStatus['currency_settings'] as Map);
      }

      setState(() {
        _wixConnected = isConn;
        _wixCurrencySettings = currencySettings;
      });

      if (isConn && currencySettings == null) {
        try {
          final settingsRes = await _api.getWixSettings();
          if (settingsRes['settings'] is Map) {
            setState(() {
              _wixCurrencySettings = Map<String, dynamic>.from(settingsRes['settings'] as Map);
            });
          }
        } catch (_) {}
      }
    } catch (e) {
      debugPrint('[Integrations] Error loading Wix status: $e');
    }
    setState(() => _loadingWixStatus = false);

    // Load unified export settings
    try {
      final exportRes = await _api.getExportSettings();
      if (exportRes['settings'] is Map) {
        setState(() {
          _exportPricingSettings = Map<String, dynamic>.from(exportRes['settings'] as Map);
          if (exportRes['stores'] is Map) {
            _exportPricingStores = Map<String, dynamic>.from(exportRes['stores'] as Map);
          }
        });
      }
    } catch (e) {
      debugPrint('[Integrations] Error loading export settings: $e');
    }
  }

  @override
  void dispose() {
    _messageSubscription?.cancel();
    _tabController.dispose();
    _nameController.dispose();
    _descriptionController.dispose();
    _phoneController.dispose();
    _contactPersonController.dispose();
    _cityController.dispose();
    _cashbackController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final profile = await _api.fetchProfile();
      setState(() {
        _nameController.text = profile['name'] as String? ?? '';
        _profileName = profile['name'] as String?;
        _descriptionController.text = profile['description'] as String? ?? '';
        _phoneController.text = profile['phone'] as String? ?? '';
        _contactPersonController.text =
            profile['contact_person'] as String? ?? '';
        _cityController.text = profile['city'] as String? ?? '';
        _selectedCategories = ((profile['categories'] as List?) ?? const [])
            .map((e) => e.toString())
            .where((e) => e.isNotEmpty)
            .toSet();
        final cashback =
            profile['cashback_rate'] ?? profile['cashback_percent'] ?? 0;
        _cashbackController.text = cashback.toString();
        _currentLogoUrl = profile['logo_url'] as String?;
        _currentBannerUrl = profile['banner_url'] as String?;
        _selectedCurrency = profile['base_currency'] as String? ?? 'USD';
        _selectedCountryCode = profile['country_code'] as String?;
        _selectedState = profile['province'] as String?;
      });

      final results = await Future.wait([
        _api.fetchSupportedCurrencies(),
        _api.fetchCategories(),
      ]);
      if (mounted) {
        setState(() {
          _currencies = results[0];
          _categories = results[1]
              .where(
                (category) =>
                    (category['name'] ?? '').toString().isNotEmpty &&
                    (category['name'] ?? '').toString() != 'All',
              )
              .toList();
        });
      }

      _isLoading = false;
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _saveProfile() async {
    if (!_validateStoreProfile()) return;

    setState(() => _isSaving = true);

    try {
      await _api.updateProfile({
        'name': _nameController.text,
        'description': _descriptionController.text,
        'phone': _phoneController.text,
        'contact_person': _contactPersonController.text,
        'city': _cityController.text,
        'categories': _selectedCategories.toList(),
        'cashback_rate': double.tryParse(_cashbackController.text) ?? 0,
        if (_selectedCurrency != null) 'base_currency': _selectedCurrency,
        'country_code': _selectedCountryCode,
        'province': _selectedState,
      });
      _profileName = _nameController.text.trim();
      await _authService.updateSession(name: _profileName);
      widget.onProfileSaved?.call();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.tr('settings_saved')),
            backgroundColor: MerchantColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: MerchantColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  bool _validateStoreProfile() {
    final invalid = <String>{};

    if (_nameController.text.trim().isEmpty) invalid.add('name');
    if (_descriptionController.text.trim().isEmpty) invalid.add('description');
    if (_phoneController.text.trim().isEmpty) invalid.add('phone');
    if (_contactPersonController.text.trim().isEmpty)
      invalid.add('contact_person');
    if (_cityController.text.trim().isEmpty) invalid.add('city');
    if (_selectedCategories.isEmpty) invalid.add('categories');

    final country = AddressData.getCountry(_selectedCountryCode ?? '');
    final hasStates = country != null && country.formConfig.showState && country.states.isNotEmpty;
    if (_selectedCountryCode == null || _selectedCountryCode!.isEmpty) {
      invalid.add('country_code');
    }
    if (hasStates && (_selectedState == null || _selectedState!.isEmpty)) {
      invalid.add('province');
    }

    if (invalid.isEmpty) {
      setState(() => _invalidFields.clear());
      return true;
    }

    setState(() {
      _invalidFields
        ..clear()
        ..addAll(invalid);
      _validationShakeTick++;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Please fill in all required store details.'),
        backgroundColor: MerchantColors.error,
      ),
    );

    return false;
  }

  void _showChangeCountryDialog(BuildContext context) {
    String? tempCountryCode = _selectedCountryCode;
    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final isDark = Theme.of(context).brightness == Brightness.dark;
            return AlertDialog(
              backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: Row(
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    color: isDark ? Colors.amber : MerchantColors.error,
                  ),
                  const SizedBox(width: 8),
                  const Text('Change Country'),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Changing your store country will reset the selected State/Province. Are you sure you want to proceed?',
                    style: TextStyle(
                      color: isDark ? Colors.white70 : Colors.black87,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 20),
                  DropdownButtonFormField<String>(
                    value: tempCountryCode,
                    dropdownColor: isDark ? const Color(0xFF1E293B) : Colors.white,
                    style: TextStyle(
                      color: isDark ? Colors.white : Colors.black87,
                      fontSize: 16,
                    ),
                    decoration: InputDecoration(
                      labelText: 'Select New Country',
                      prefixIcon: const Icon(Icons.flag),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    items: AddressData.countries.map((c) {
                      return DropdownMenuItem(
                        value: c.code,
                        child: Text('${c.flag}  ${c.name}'),
                      );
                    }).toList(),
                    onChanged: (val) {
                      setDialogState(() {
                        tempCountryCode = val;
                      });
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(
                    'Cancel',
                    style: TextStyle(
                      color: isDark ? Colors.white60 : Colors.grey,
                    ),
                  ),
                ),
                FilledButton(
                  onPressed: () {
                    if (tempCountryCode != null) {
                      setState(() {
                        _selectedCountryCode = tempCountryCode;
                        _invalidFields.remove('country_code');
                        final country = AddressData.getCountry(tempCountryCode!);
                        if (country != null && country.states.isNotEmpty) {
                          _selectedState = country.states.first;
                        } else {
                          _selectedState = null;
                        }
                        _invalidFields.remove('province');
                      });
                    }
                    Navigator.pop(context);
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: MerchantColors.primaryTeal,
                  ),
                  child: const Text('Confirm'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _pickAndUploadImage(bool isLogo) async {
    final input = html.FileUploadInputElement()..accept = 'image/*';
    input.click();

    await input.onChange.first;
    if (input.files?.isEmpty ?? true) return;

    final file = input.files!.first;
    final reader = html.FileReader();
    reader.readAsArrayBuffer(file);
    await reader.onLoadEnd.first;

    var bytes = reader.result as Uint8List?;
    if (bytes == null) return;

    if (isLogo && mounted) {
      final rescaled = await LogoRescaleDialog.show(context, imageBytes: bytes);
      if (rescaled == null) return;
      bytes = rescaled;
    }

    final maxSize = isLogo ? 10 * 1024 * 1024 : 25 * 1024 * 1024;
    if (bytes.length > maxSize) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Image must be smaller than ${isLogo ? "10MB" : "25MB"}',
            ),
            backgroundColor: MerchantColors.error,
          ),
        );
      }
      return;
    }

    setState(() {
      if (isLogo) {
        _isUploadingLogo = true;
      } else {
        _isUploadingBanner = true;
      }
    });

    try {
      final compressedBytes = await compressImageBytes(
        bytes,
        maxDimension: isLogo ? 800 : 1600,
        quality: 0.85,
      );

      if (isLogo) {
        final logoUrl = await _api.uploadLogo(compressedBytes.toList(), file.name);
        await _authService.updateSession(logoUrl: logoUrl);
        setState(() => _currentLogoUrl = logoUrl);
      } else {
        final bannerUrl = await _api.uploadBanner(compressedBytes.toList(), file.name);
        setState(() => _currentBannerUrl = bannerUrl);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${isLogo ? "Logo" : "Banner"} uploaded successfully',
            ),
            backgroundColor: MerchantColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Upload failed: $e'),
            backgroundColor: MerchantColors.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          if (isLogo) {
            _isUploadingLogo = false;
          } else {
            _isUploadingBanner = false;
          }
        });
      }
    }
  }

  Future<void> _rescaleExistingLogo() async {
    if (_currentLogoUrl == null) return;
    final rescaledBytes = await LogoRescaleDialog.show(
      context,
      imageUrl: _currentLogoUrl,
    );
    if (rescaledBytes == null) return;

    setState(() => _isUploadingLogo = true);
    try {
      final logoUrl = await _api.uploadLogo(rescaledBytes.toList(), 'store_logo.png');
      await _authService.updateSession(logoUrl: logoUrl);
      if (mounted) {
        setState(() => _currentLogoUrl = logoUrl);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Rescaled logo saved successfully'),
            backgroundColor: MerchantColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to save rescaled logo: $e'),
            backgroundColor: MerchantColors.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isUploadingLogo = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final session = _authService.currentSession;

    return Column(
      children: [
        // Header with profile summary
        _buildHeader(isDark, session),

        // Tab bar
        Container(
          decoration: BoxDecoration(
            color: isDark
                ? MerchantColors.primaryTeal.withOpacity(0.06)
                : MerchantColors.primaryTeal.withOpacity(0.04),
          ),
          child: TabBar(
            controller: _tabController,
            labelColor: MerchantColors.primaryTeal,
            unselectedLabelColor: isDark
                ? Colors.white54
                : MerchantColors.lightTextSecondary,
            indicatorColor: MerchantColors.primaryTeal,
            indicatorWeight: 3,
            tabs: [
              Tab(
                icon: const Icon(Icons.store_outlined),
                text: context.tr('store_profile'),
              ),
              Tab(
                icon: const Icon(Icons.security_outlined),
                text: context.tr('account'),
              ),
              Tab(
                icon: const Icon(Icons.integration_instructions_outlined),
                text: context.tr('integrations'),
              ),
            ],
          ),
        ),

        // Tab content
        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
              ? _buildErrorView()
              : TabBarView(
                  controller: _tabController,
                  children: [
                    _buildStoreProfileTab(isDark),
                    _buildAccountTab(isDark),
                    _buildIntegrationsTab(isDark),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _buildHeader(bool isDark, dynamic session) {
    final displayName = _profileName?.isNotEmpty == true
        ? _profileName!
        : (session?.name ?? 'Merchant Dashboard');
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            MerchantColors.primaryTeal,
            MerchantColors.primaryTeal.withValues(alpha: 0.8),
          ],
        ),
      ),
      child: Row(
        children: [
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 3),
            ),
            child: CircleAvatar(
              radius: 32,
              backgroundColor: Colors.white24,
              backgroundImage: _currentLogoUrl != null
                  ? NetworkImage(_currentLogoUrl!)
                  : null,
              child: _currentLogoUrl == null
                  ? Text(
                      displayName.substring(0, 1).toUpperCase(),
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    )
                  : null,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayName,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  session?.email ?? '',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.8),
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
          Text(
            context.tr('settings'),
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, size: 64, color: MerchantColors.error),
          const SizedBox(height: 16),
          Text(_error!, style: const TextStyle(color: MerchantColors.error)),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: _loadProfile,
            icon: const Icon(Icons.refresh),
            label: Text(context.tr('retry')),
          ),
        ],
      ),
    );
  }

  // ============== STORE PROFILE TAB ==============
  Widget _buildStoreProfileTab(bool isDark) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Store Information Card
          _buildCard(
            isDark: isDark,
            title: context.tr('store_information'),
            icon: Icons.business,
            child: Column(
              children: [
                _buildTextField(
                  controller: _nameController,
                  label: context.tr('store_name'),
                  icon: Icons.store,
                  fieldKey: 'name',
                ),
                const SizedBox(height: 16),
                _buildTextField(
                  controller: _descriptionController,
                  label: context.tr('store_description'),
                  icon: Icons.description,
                  maxLines: 3,
                  fieldKey: 'description',
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _buildTextField(
                        controller: _phoneController,
                        label: context.tr('contact_phone'),
                        icon: Icons.phone,
                        fieldKey: 'phone',
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _buildTextField(
                        controller: _contactPersonController,
                        label: 'Contact Person',
                        icon: Icons.person_outline,
                        fieldKey: 'contact_person',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _buildTextField(
                        controller: _cityController,
                        label: 'City',
                        icon: Icons.location_city,
                        fieldKey: 'city',
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _buildTextField(
                        controller: _cashbackController,
                        label: context.tr('cashback_rate'),
                        icon: Icons.percent,
                        keyboardType: TextInputType.number,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Builder(
                  builder: (context) {
                    final country = AddressData.getCountry(_selectedCountryCode ?? '');
                    final isCountryInvalid = _invalidFields.contains('country_code');
                    final countryText = country != null
                        ? '${country.flag}  ${country.name}'
                        : 'Select Country';
                    
                    return _ShakeOnTick(
                      tick: _validationShakeTick,
                      enabled: isCountryInvalid,
                      child: InkWell(
                        onTap: () => _showChangeCountryDialog(context),
                        borderRadius: BorderRadius.circular(12),
                        child: InputDecorator(
                          decoration: InputDecoration(
                            labelText: 'Country',
                            errorText: isCountryInvalid ? 'Country is required' : null,
                            prefixIcon: Icon(
                              Icons.flag,
                              color: isCountryInvalid ? MerchantColors.error : null,
                            ),
                            suffixIcon: const Icon(Icons.edit, size: 20),
                            border: OutlineInputBorder(
                              borderSide: BorderSide(
                                color: isCountryInvalid ? MerchantColors.error : Colors.grey.shade400,
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Text(
                            countryText,
                            style: const TextStyle(fontSize: 16),
                          ),
                        ),
                      ),
                    );
                  }
                ),
                Builder(
                  builder: (context) {
                    final country = AddressData.getCountry(_selectedCountryCode ?? '');
                    final hasStates = country != null && country.formConfig.showState && country.states.isNotEmpty;
                    if (!hasStates) return const SizedBox.shrink();
                    final isProvinceInvalid = _invalidFields.contains('province');
                    final stateLabel = country.formConfig.stateLabel;
                    return Column(
                      children: [
                        const SizedBox(height: 16),
                        _ShakeOnTick(
                          tick: _validationShakeTick,
                          enabled: isProvinceInvalid,
                          child: DropdownButtonFormField<String>(
                            value: _selectedState != null && country.states.contains(_selectedState)
                                ? _selectedState
                                : null,
                            decoration: InputDecoration(
                              labelText: stateLabel,
                              errorText: isProvinceInvalid ? '$stateLabel is required' : null,
                              prefixIcon: Icon(
                                Icons.map,
                                color: isProvinceInvalid ? MerchantColors.error : null,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            items: country.states.map((s) {
                              return DropdownMenuItem(
                                value: s,
                                child: Text(s),
                              );
                            }).toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setState(() {
                                  _selectedState = val;
                                  _invalidFields.remove('province');
                                });
                              }
                            },
                          ),
                        ),
                      ],
                    );
                  }
                ),
                const SizedBox(height: 16),
                _buildCategoryDropdown(isDark),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: _selectedCurrency,
                  decoration: InputDecoration(
                    labelText: context.tr('currency'),
                    prefixIcon: const Icon(Icons.currency_exchange),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  items: _currencies.map((c) {
                    final code = c['code'] as String;
                    final name = c['name'] as String;
                    final flag = c['flag_emoji'] as String? ?? '';
                    return DropdownMenuItem(
                      value: code,
                      child: Text('$flag $code - $name'),
                    );
                  }).toList(),
                  onChanged: (val) => setState(() => _selectedCurrency = val),
                ),
                const SizedBox(height: 24),
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton.icon(
                    onPressed: _isSaving ? null : _saveProfile,
                    icon: _isSaving
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.save),
                    label: Text(context.tr('save_changes')),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Branding Card
          _buildCard(
            isDark: isDark,
            title: context.tr('store_branding'),
            icon: Icons.brush,
            child: Column(
              children: [
                // Logo
                Row(
                  children: [
                    Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        color: isDark
                            ? MerchantColors.primaryTeal.withOpacity(0.08)
                            : MerchantColors.primaryTeal.withOpacity(0.06),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(11),
                        child: _currentLogoUrl != null
                            ? Image.network(_currentLogoUrl!, fit: BoxFit.cover)
                            : Icon(Icons.store, size: 32, color: Colors.grey),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.tr('store_logo'),
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: isDark
                                  ? Colors.white
                                  : MerchantColors.lightTextPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '200x200px recommended, max 2MB',
                            style: TextStyle(
                              fontSize: 12,
                              color: isDark ? Colors.white38 : Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (_currentLogoUrl != null)
                          OutlinedButton.icon(
                            onPressed: _isUploadingLogo ? null : _rescaleExistingLogo,
                            icon: const Icon(Icons.aspect_ratio, size: 18),
                            label: const Text('Rescale Logo'),
                            style: MerchantButtonStyle.secondary(
                              minimumSize: const Size(110, 40),
                              borderColor: MerchantColors.primaryTeal,
                            ),
                          ),
                        OutlinedButton.icon(
                          onPressed: _isUploadingLogo
                              ? null
                              : () => _pickAndUploadImage(true),
                          icon: _isUploadingLogo
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.upload, size: 18),
                          label: Text(
                            _isUploadingLogo
                                ? context.tr('uploading')
                                : context.tr('upload'),
                          ),
                          style: MerchantButtonStyle.primary(
                            minimumSize: const Size(100, 40),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const Divider(height: 32),
                // Banner
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          context.tr('store_banner'),
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: isDark
                                ? Colors.white
                                : MerchantColors.lightTextPrimary,
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed: _isUploadingBanner
                              ? null
                              : () => _pickAndUploadImage(false),
                          icon: _isUploadingBanner
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.upload, size: 18),
                          label: Text(
                            _isUploadingBanner
                                ? context.tr('uploading')
                                : context.tr('upload'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      height: 120,
                      decoration: BoxDecoration(
                        color: isDark
                            ? MerchantColors.primaryTeal.withOpacity(0.08)
                            : MerchantColors.primaryTeal.withOpacity(0.06),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(11),
                        child: _currentBannerUrl != null
                            ? Image.network(
                                _currentBannerUrl!,
                                fit: BoxFit.cover,
                                width: double.infinity,
                              )
                            : Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.panorama,
                                      size: 32,
                                      color: Colors.grey,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '1200x300px recommended',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============== ACCOUNT TAB ==============
  Widget _buildAccountTab(bool isDark) {
    final session = _authService.currentSession;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          _buildCard(
            isDark: isDark,
            title: 'Personal Account',
            icon: Icons.person_outline,
            child: Column(
              children: [
                _buildSettingsTile(
                  icon: Icons.badge_outlined,
                  iconColor: MerchantColors.primaryTeal,
                  title: session?.name ?? 'Account User',
                  subtitle: session?.email ?? '',
                  isDark: isDark,
                  trailing: const Icon(Icons.edit_outlined, size: 20),
                  onTap: _showEditPersonalProfileDialog,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          _buildCard(
            isDark: isDark,
            title: context.tr('security'),
            icon: Icons.lock_outline,
            child: Column(
              children: [
                _buildSettingsTile(
                  icon: Icons.password,
                  iconColor: MerchantColors.primaryTeal,
                  title: context.tr('change_password'),
                  subtitle: context.tr('update_password_desc'),
                  isDark: isDark,
                  onTap: _showChangePasswordDialog,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          _buildCard(
            isDark: isDark,
            title: context.tr('preferences'),
            icon: Icons.tune,
            child: Column(
              children: [
                _buildSettingsTile(
                  icon: Icons.language,
                  iconColor: Colors.blue,
                  title: context.tr('language'),
                  subtitle: _settings.locale.languageCode == 'en'
                      ? 'English'
                      : '中文',
                  isDark: isDark,
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _showLanguagePicker,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          _buildCard(
            isDark: isDark,
            title: context.tr('danger_zone'),
            icon: Icons.warning_amber,
            child: Column(
              children: [
                _buildSettingsTile(
                  icon: Icons.logout,
                  iconColor: MerchantColors.error,
                  title: context.tr('log_out'),
                  subtitle: context.tr('log_out_desc'),
                  isDark: isDark,
                  onTap: () {
                    showDialog(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: Text(context.tr('log_out')),
                        content: Text(context.tr('log_out_confirm')),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: Text(context.tr('cancel')),
                          ),
                          FilledButton(
                            onPressed: () {
                              Navigator.pop(ctx);
                              _authService.logout();
                            },
                            style: FilledButton.styleFrom(
                              backgroundColor: MerchantColors.error,
                            ),
                            child: Text(context.tr('log_out')),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                const Divider(),
                _buildSettingsTile(
                  icon: Icons.delete_forever,
                  iconColor: MerchantColors.error,
                  title: context.tr('delete_account'),
                  subtitle: 'Permanently remove your merchant account and data',
                  isDark: isDark,
                  onTap: _showDeleteAccountDialog,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============== INTEGRATIONS TAB ==============
  Widget _buildIntegrationsTab(bool isDark) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          // Platform Integrations
          _buildCard(
            isDark: isDark,
            title: context.tr('platform_integrations'),
            icon: Icons.cloud_sync,
            child: Column(
              children: [
                _buildShopifyTile(isDark),
                const Divider(height: 24),
                _buildWixTile(isDark),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Export Pricing & Rounding
          _buildExportPricingCard(isDark),
          const SizedBox(height: 24),

          // Shipping & Payouts
          _buildCard(
            isDark: isDark,
            title: context.tr('shipping_payments'),
            icon: Icons.local_shipping,
            child: Column(
              children: [
                _buildSettingsTile(
                  icon: Icons.hub,
                  iconColor: MerchantColors.primaryTeal,
                  title: 'Shipping Settings',
                  subtitle: 'Connect carriers, set shipping options & rates',
                  isDark: isDark,
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const ShippingSettingsScreen(),
                      ),
                    );
                  },
                ),
                const Divider(height: 16),
                _buildSettingsTile(
                  icon: Icons.location_on,
                  iconColor: Colors.orange,
                  title: context.tr('pickup_addresses'),
                  subtitle: context.tr('configure_pickup'),
                  isDark: isDark,
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const PickupAddressesScreen(),
                      ),
                    );
                  },
                ),
                const Divider(height: 16),
                _buildSettingsTile(
                  icon: Icons.account_balance_wallet,
                  iconColor: Colors.green,
                  title: context.tr('payment_details_payouts'),
                  subtitle: context.tr('configure_payment_method'),
                  isDark: isDark,
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const PayoutSettingsScreen(),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============== HELPER WIDGETS ==============

  Widget _buildCard({
    required bool isDark,
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark
            ? MerchantColors.primaryTeal.withOpacity(0.08)
            : MerchantColors.primaryTeal.withOpacity(0.06),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: MerchantColors.primaryTeal.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 20, color: MerchantColors.primaryTeal),
              ),
              const SizedBox(width: 12),
              Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: isDark
                      ? Colors.white
                      : MerchantColors.lightTextPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          child,
        ],
      ),
    );
  }

  Widget _buildCategoryDropdown(bool isDark) {
    final accent = Theme.of(context).colorScheme.primary;
    final isInvalid = _invalidFields.contains('categories');

    return _ShakeOnTick(
      tick: _validationShakeTick,
      enabled: isInvalid,
      child: AnimatedContainer(
        key: _categoryFieldKey,
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        decoration: BoxDecoration(
          color: isInvalid
              ? MerchantColors.error.withValues(alpha: 0.04)
              : (isDark
                    ? Colors.white.withValues(alpha: 0.04)
                    : Colors.grey.shade50),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isInvalid ? MerchantColors.error : Colors.transparent,
            width: isInvalid ? 1.4 : 0,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () =>
                  setState(() => _categoriesExpanded = !_categoriesExpanded),
              child: Row(
                children: [
                  Icon(
                    Icons.category_outlined,
                    size: 20,
                    color: isInvalid
                        ? MerchantColors.error
                        : (isDark ? Colors.white60 : Colors.grey.shade600),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Categories',
                          style: TextStyle(
                            fontSize: 12,
                            color: isInvalid
                                ? MerchantColors.error
                                : (isDark
                                      ? Colors.white54
                                      : Colors.grey.shade600),
                          ),
                        ),
                        const SizedBox(height: 4),
                        _selectedCategories.isEmpty
                            ? Text(
                                isInvalid
                                    ? 'Please select at least one category'
                                    : 'Select categories',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: isInvalid
                                      ? MerchantColors.error
                                      : (isDark
                                            ? Colors.white38
                                            : Colors.grey.shade500),
                                ),
                              )
                            : Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: _selectedCategories.map((cat) {
                                  return InputChip(
                                    label: Text(
                                      cat,
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: isDark
                                            ? Colors.white
                                            : Colors.black87,
                                      ),
                                    ),
                                    backgroundColor: isDark
                                        ? accent.withValues(alpha: 0.15)
                                        : accent.withValues(alpha: 0.08),
                                    side: BorderSide.none,
                                    padding: EdgeInsets.zero,
                                    materialTapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                    deleteIcon: Icon(
                                      Icons.close,
                                      size: 16,
                                      color: isDark
                                          ? Colors.white60
                                          : Colors.grey.shade600,
                                    ),
                                    onDeleted: () => setState(
                                      () => _selectedCategories.remove(cat),
                                    ),
                                  );
                                }).toList(),
                              ),
                      ],
                    ),
                  ),
                  Icon(
                    _categoriesExpanded
                        ? Icons.keyboard_arrow_up
                        : Icons.keyboard_arrow_down,
                    size: 20,
                    color: isInvalid
                        ? MerchantColors.error
                        : (isDark ? Colors.white38 : Colors.grey.shade500),
                  ),
                ],
              ),
            ),
            if (_categoriesExpanded) ...[
              const SizedBox(height: 14),
              Divider(
                height: 1,
                color: isDark
                    ? Colors.white.withValues(alpha: 0.08)
                    : Colors.black.withValues(alpha: 0.06),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: _categories.map((category) {
                  final name = (category['name'] ?? '').toString();
                  final isSelected = _selectedCategories.contains(name);
                  return ChoiceChip(
                    label: Text(name),
                    selected: isSelected,
                    onSelected: (value) {
                      setState(() {
                        if (value) {
                          _selectedCategories.add(name);
                        } else {
                          _selectedCategories.remove(name);
                        }
                        if (_selectedCategories.isNotEmpty) {
                          _invalidFields.remove('categories');
                        }
                      });
                    },
                    selectedColor: accent.withValues(alpha: 0.15),
                    backgroundColor: isDark
                        ? Colors.white.withValues(alpha: 0.06)
                        : Colors.grey.shade100,
                    side: BorderSide.none,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    labelStyle: TextStyle(
                      fontSize: 13,
                      fontWeight: isSelected
                          ? FontWeight.w600
                          : FontWeight.normal,
                      color: isSelected
                          ? accent
                          : (isDark ? Colors.white70 : Colors.black87),
                    ),
                    showCheckmark: false,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                  );
                }).toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
    String? fieldKey,
  }) {
    final isInvalid = fieldKey != null && _invalidFields.contains(fieldKey);
    return _ShakeOnTick(
      tick: _validationShakeTick,
      enabled: isInvalid,
      child: TextField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: keyboardType,
        onChanged: (_) {
          if (fieldKey != null &&
              _invalidFields.contains(fieldKey) &&
              controller.text.trim().isNotEmpty) {
            setState(() => _invalidFields.remove(fieldKey));
          }
        },
        decoration: InputDecoration(
          labelText: label,
          errorText: isInvalid ? '$label is required' : null,
          prefixIcon: Icon(
            icon,
            size: 20,
            color: isInvalid ? MerchantColors.error : null,
          ),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(
              color: isInvalid
                  ? MerchantColors.error
                  : Colors.grey.withValues(alpha: 0.35),
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(
              color: isInvalid
                  ? MerchantColors.error
                  : Theme.of(context).colorScheme.primary,
              width: 1.5,
            ),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
        ),
      ),
    );
  }

  Widget _buildSettingsTile({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required bool isDark,
    Widget? trailing,
    VoidCallback? onTap,
  }) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: iconColor.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: iconColor, size: 20),
      ),
      title: Text(title),
      subtitle: Text(
        subtitle,
        style: TextStyle(
          fontSize: 12,
          color: isDark ? Colors.white38 : MerchantColors.lightTextSecondary,
        ),
      ),
      trailing: trailing ?? const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }

  Widget _buildShopifyTile(bool isDark) {
    const color = Color(0xFF95BF47);

    if (_loadingShopifyStatus) {
      return Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.shopping_bag, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Shopify',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: isDark
                        ? Colors.white
                        : MerchantColors.lightTextPrimary,
                  ),
                ),
                Text(
                  'Checking status...',
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark
                        ? Colors.white38
                        : MerchantColors.lightTextSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ],
      );
    }

    if (_shopifyConnected) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.shopping_bag, color: color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'Shopify',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: isDark
                                ? Colors.white
                                : MerchantColors.lightTextPrimary,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: MerchantColors.success.withValues(
                              alpha: 0.15,
                            ),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            'Connected',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: MerchantColors.success,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Text(
                      _shopifyShopDomain ?? 'Connected to your store',
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark
                            ? Colors.white54
                            : MerchantColors.lightTextSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: _importingShopify
                    ? null
                    : () => _importFromShopify(),
                icon: _importingShopify
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.download, size: 18),
                label: Text(
                  _importingShopify ? 'Importing...' : 'Import Products',
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: color,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
              ),
              OutlinedButton.icon(
                onPressed: () => _showExportPricingSettingsDialog(isDark),
                icon: const Icon(Icons.tune, size: 18, color: MerchantColors.primaryTeal),
                label: const Text('Pricing & Rounding Rules'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  side: const BorderSide(color: MerchantColors.primaryTeal),
                  foregroundColor: MerchantColors.primaryTeal,
                ),
              ),
              OutlinedButton(
                onPressed: () => _disconnectShopify(),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  side: BorderSide(
                    color: MerchantColors.error.withValues(alpha: 0.5),
                  ),
                ),
                child: Text(
                  'Disconnect',
                  style: TextStyle(color: MerchantColors.error),
                ),
              ),
            ],
          ),
        ],
      );
    }

    return Column(
      children: [
        _buildIntegrationTile(
          name: 'Shopify',
          description: context.tr('import_from_shopify'),
          color: color,
          icon: Icons.shopping_bag,
          isDark: isDark,
          onConnect: () => _connectShopify(context),
        ),
        // Add manual refresh button in case auto-refresh didn't happen
        if (!_loadingShopifyStatus)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: _loadIntegrationStatus,
                icon: const Icon(Icons.refresh, size: 14),
                label: const Text(
                  'Check Connection Status',
                  style: TextStyle(fontSize: 12),
                ),
                style: TextButton.styleFrom(
                  foregroundColor: MerchantColors.primaryTeal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildWixTile(bool isDark) {
    const color = Color(0xFF0C6EFC);

    if (_loadingWixStatus) {
      return Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.web, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Wix',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: isDark
                        ? Colors.white
                        : MerchantColors.lightTextPrimary,
                  ),
                ),
                Text(
                  'Checking connection...',
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark
                        ? Colors.white38
                        : MerchantColors.lightTextSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ],
      );
    }

    if (_wixConnected) {
      final currency = _wixCurrencySettings?['target_currency']?.toString() ?? 'MYR';
      final rateMode = _wixCurrencySettings?['rate_mode']?.toString() ?? 'auto';
      final dynamic exRateVal = _wixCurrencySettings?['exchange_rate'] ?? _wixCurrencySettings?['fixed_rate'];
      final exchangeRate = exRateVal != null
          ? (exRateVal is num ? exRateVal.toDouble() : double.tryParse(exRateVal.toString()))
          : null;
      final rateDate = _wixCurrencySettings?['rate_timestamp']?.toString() ?? '';
      final sourceCurrency = _wixCurrencySettings?['source_currency']?.toString() ?? 'USD';
      final roundingMethod = _wixCurrencySettings?['rounding_method']?.toString() ?? 'round_up';
      final dynamic roundIncVal = _wixCurrencySettings?['rounding_increment'];
      final roundingIncrement = roundIncVal != null
          ? (roundIncVal is num ? roundIncVal.toDouble() : double.tryParse(roundIncVal.toString())) ?? 5.0
          : 5.0;

      String roundingLabel = 'Round up to multiples of $currency 5.00';
      if (roundingMethod == 'none') {
        roundingLabel = 'No additional rounding';
      } else {
        final methodName = roundingMethod == 'round_up'
            ? 'Round up'
            : (roundingMethod == 'round_down' ? 'Round down' : 'Nearest multiple');
        roundingLabel = '$methodName to multiples of $currency ${roundingIncrement.toStringAsFixed(roundingIncrement == roundingIncrement.roundToDouble() ? 0 : 2)}';
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.web, color: color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'Wix',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: isDark
                                ? Colors.white
                                : MerchantColors.lightTextPrimary,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: MerchantColors.success.withValues(
                              alpha: 0.15,
                            ),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            'Connected',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: MerchantColors.success,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Text(
                      'Connected to your Wix store',
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark
                            ? Colors.white54
                            : MerchantColors.lightTextSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Connection currency and rounding summary
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isDark
                  ? Colors.white.withOpacity(0.04)
                  : MerchantColors.primaryTeal.withOpacity(0.05),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: isDark
                    ? Colors.white.withOpacity(0.08)
                    : MerchantColors.primaryTeal.withOpacity(0.15),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.currency_exchange, size: 16, color: MerchantColors.primaryTeal),
                    const SizedBox(width: 8),
                    Text(
                      'Store Currency: $currency',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                        color: isDark ? Colors.white : MerchantColors.lightTextPrimary,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        'Destination Currency',
                        style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: color),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                if (exchangeRate != null)
                  Text(
                    'Exchange rate: 1 $sourceCurrency = ${exchangeRate.toStringAsFixed(4)} $currency (${rateMode == 'fixed' ? 'Fixed' : 'Auto'}${rateDate.isNotEmpty ? ', as of ${rateDate.length >= 10 ? rateDate.substring(0, 10) : rateDate}' : ''})',
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark ? Colors.white70 : MerchantColors.lightTextSecondary,
                    ),
                  ),
                const SizedBox(height: 4),
                Text(
                  'Rounding rule: $roundingLabel',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: isDark ? Colors.white : MerchantColors.lightTextPrimary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: () => _importFromWix(),
                icon: const Icon(Icons.download, size: 18),
                label: const Text('Import Products'),
                style: FilledButton.styleFrom(
                  backgroundColor: color,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
              ),
              OutlinedButton.icon(
                onPressed: () => _showWixPricingSettingsDialog(isDark),
                icon: const Icon(Icons.tune, size: 18, color: MerchantColors.primaryTeal),
                label: const Text('Pricing & Rounding Rules'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  side: const BorderSide(color: MerchantColors.primaryTeal),
                  foregroundColor: MerchantColors.primaryTeal,
                ),
              ),
              OutlinedButton(
                onPressed: () => _disconnectWix(),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  side: BorderSide(
                    color: MerchantColors.error.withValues(alpha: 0.5),
                  ),
                ),
                child: Text(
                  'Disconnect',
                  style: TextStyle(color: MerchantColors.error),
                ),
              ),
            ],
          ),
        ],
      );
    }

    // Not connected - show connect button
    return Column(
      children: [
        _buildIntegrationTile(
          name: 'Wix',
          description: context.tr('import_from_wix'),
          color: color,
          icon: Icons.web,
          isDark: isDark,
          onConnect: () => _connectWix(context),
        ),
        if (!_loadingWixStatus)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: _loadIntegrationStatus,
                icon: const Icon(Icons.refresh, size: 14),
                label: const Text(
                  'Check Connection Status',
                  style: TextStyle(fontSize: 12),
                ),
                style: TextButton.styleFrom(
                  foregroundColor: MerchantColors.primaryTeal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _importFromShopify() async {
    _showImportPreviewDialog('shopify');
  }

  Future<void> _disconnectShopify() async {
    try {
      await _api.disconnectShopify();
      setState(() {
        _shopifyConnected = false;
        _shopifyShopDomain = null;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Shopify disconnected'),
            backgroundColor: MerchantColors.warning,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Disconnect failed: $e'),
            backgroundColor: MerchantColors.error,
          ),
        );
      }
    }
  }

  Future<void> _importFromWix() async {
    _showImportPreviewDialog('wix');
  }

  Widget _buildExportPricingCard(bool isDark) {
    final settings = _exportPricingSettings ?? _wixCurrencySettings ?? {};
    final targetCurrency = settings['target_currency']?.toString() ?? 'MYR';
    final roundingMethod = settings['rounding_method']?.toString() ?? 'none';
    final roundingIncrement = settings['rounding_increment']?.toString() ?? '1.0';
    final rateMode = settings['rate_mode']?.toString() ?? 'auto';

    String roundingLabel = 'No additional rounding';
    if (roundingMethod == 'round_up') {
      roundingLabel = 'Round up to multiples of $targetCurrency $roundingIncrement';
    } else if (roundingMethod == 'round_down') {
      roundingLabel = 'Round down to multiples of $targetCurrency $roundingIncrement';
    } else if (roundingMethod == 'nearest') {
      roundingLabel = 'Nearest multiple of $targetCurrency $roundingIncrement';
    }

    String rateLabel = 'Automatic market rate';
    if (rateMode == 'fixed' && settings['fixed_rate'] != null) {
      rateLabel = 'Fixed rate (1 USD = ${settings['fixed_rate']} $targetCurrency)';
    }

    return _buildCard(
      isDark: isDark,
      title: 'Store Export Pricing & Rounding',
      icon: Icons.currency_exchange,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Currency conversion and rounding rules applied when exporting products to Wix and Shopify stores.',
            style: TextStyle(
              fontSize: 13,
              color: isDark ? Colors.white70 : MerchantColors.lightTextSecondary,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? Colors.white.withValues(alpha: 0.04) : Colors.grey.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isDark ? Colors.white.withValues(alpha: 0.08) : Colors.grey.withValues(alpha: 0.2),
              ),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.tune, size: 18, color: MerchantColors.primaryTeal),
                        const SizedBox(width: 8),
                        Text(
                          'Rounding Rule:',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: isDark ? Colors.white : MerchantColors.lightTextPrimary,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      roundingLabel,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: MerchantColors.primaryTeal,
                      ),
                    ),
                  ],
                ),
                const Divider(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.swap_horiz, size: 18, color: Colors.blue),
                        const SizedBox(width: 8),
                        Text(
                          'Exchange Rate:',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: isDark ? Colors.white : MerchantColors.lightTextPrimary,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      rateLabel,
                      style: TextStyle(
                        fontSize: 13,
                        color: isDark ? Colors.white70 : Colors.black87,
                      ),
                    ),
                  ],
                ),
                const Divider(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.storefront, size: 18, color: Colors.purple),
                        const SizedBox(width: 8),
                        Text(
                          'Connected Stores:',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: isDark ? Colors.white : MerchantColors.lightTextPrimary,
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        if (_wixConnected)
                          Container(
                            margin: const EdgeInsets.only(left: 6),
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: const Color(0xFF0C6EFC).withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'Wix (${_exportPricingStores?['wix']?['currency'] ?? targetCurrency})',
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF0C6EFC)),
                            ),
                          ),
                        if (_shopifyConnected)
                          Container(
                            margin: const EdgeInsets.only(left: 6),
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: const Color(0xFF96BF48).withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'Shopify (${_exportPricingStores?['shopify']?['currency'] ?? 'USD'})',
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF5E8E3E)),
                            ),
                          ),
                        if (!_wixConnected && !_shopifyConnected)
                          const Text(
                            'No stores connected',
                            style: TextStyle(fontSize: 12, color: Colors.grey),
                          ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerRight,
            child: OutlinedButton.icon(
              onPressed: () => _showExportPricingSettingsDialog(isDark),
              icon: const Icon(Icons.tune, size: 18, color: MerchantColors.primaryTeal),
              label: const Text('Configure Export Pricing & Rounding'),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: MerchantColors.primaryTeal),
                foregroundColor: MerchantColors.primaryTeal,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showWixPricingSettingsDialog(bool isDark) {
    _showExportPricingSettingsDialog(isDark);
  }

  void _showExportPricingSettingsDialog(bool isDark) {
    final current = _exportPricingSettings ?? _wixCurrencySettings ?? {};
    final String targetCurrency = current['target_currency']?.toString() ?? 'MYR';
    String rateMode = current['rate_mode']?.toString() ?? 'auto';
    final fixedRateController = TextEditingController(
      text: current['fixed_rate'] != null ? current['fixed_rate'].toString() : '',
    );
    String roundingMethod = current['rounding_method']?.toString() ?? 'round_up';
    double roundingIncrement = (current['rounding_increment'] is num)
        ? (current['rounding_increment'] as num).toDouble()
        : (double.tryParse(current['rounding_increment']?.toString() ?? '5.0') ?? 5.0);

    final dynamic exRateVal = current['active_rate'] ?? current['exchange_rate'] ?? current['fixed_rate'];
    final double displayRate = exRateVal != null
        ? (exRateVal is num ? exRateVal.toDouble() : (double.tryParse(exRateVal.toString()) ?? 4.327))
        : 4.327;
    final String sourceCurrency = current['source_currency']?.toString() ?? 'USD';
    final String rateDate = current['active_rate_date']?.toString() ?? current['rate_timestamp']?.toString() ?? '';

    bool isSaving = false;

    showDialog(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (context, setDialogState) {
          final double illustrativePrice = 43.27;
          double illustrativeResult = illustrativePrice;
          if (roundingMethod != 'none' && roundingIncrement > 0) {
            final double units = illustrativePrice / roundingIncrement;
            if (roundingMethod == 'round_up') {
              illustrativeResult = ((units - 0.00000001).ceil() * roundingIncrement);
            } else if (roundingMethod == 'round_down') {
              illustrativeResult = ((units + 0.00000001).floor() * roundingIncrement);
            } else if (roundingMethod == 'nearest') {
              illustrativeResult = (units.round() * roundingIncrement);
            }
          }

          return AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.currency_exchange, color: MerchantColors.primaryTeal),
                SizedBox(width: 10),
                Text('Export Pricing & Rounding'),
              ],
            ),
            content: SizedBox(
              width: 500,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: MerchantColors.primaryTeal.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: MerchantColors.primaryTeal.withValues(alpha: 0.2)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.store, color: MerchantColors.primaryTeal, size: 20),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Destination Store Currency',
                                  style: TextStyle(fontSize: 11, color: Colors.grey),
                                ),
                                Text(
                                  '$targetCurrency (Destination Currency)',
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Applied automatically when exporting products to Wix and Shopify stores.',
                                  style: TextStyle(fontSize: 11, color: isDark ? Colors.white70 : Colors.black54),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Exchange Rate Conversion',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                        color: isDark ? Colors.white : MerchantColors.lightTextPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: RadioListTile<String>(
                            title: const Text('Automatic Rate', style: TextStyle(fontSize: 13)),
                            subtitle: Text('1 $sourceCurrency = ${displayRate.toStringAsFixed(4)} $targetCurrency', style: const TextStyle(fontSize: 11)),
                            value: 'auto',
                            groupValue: rateMode,
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            onChanged: isSaving ? null : (v) => setDialogState(() => rateMode = v!),
                          ),
                        ),
                        Expanded(
                          child: RadioListTile<String>(
                            title: const Text('Fixed Rate', style: TextStyle(fontSize: 13)),
                            subtitle: const Text('Merchant custom', style: TextStyle(fontSize: 11)),
                            value: 'fixed',
                            groupValue: rateMode,
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            onChanged: isSaving ? null : (v) => setDialogState(() => rateMode = v!),
                          ),
                        ),
                      ],
                    ),
                    if (rateMode == 'fixed') ...[
                      const SizedBox(height: 8),
                      TextField(
                        controller: fixedRateController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: InputDecoration(
                          labelText: 'Fixed Rate (1 $sourceCurrency in $targetCurrency)',
                          hintText: 'e.g. 4.3270',
                          border: const OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ],
                    if (rateDate.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4, bottom: 8),
                        child: Text(
                          'Exchange rate date: $rateDate',
                          style: const TextStyle(fontSize: 11, color: Colors.grey),
                        ),
                      ),
                    const Divider(height: 24),
                    Text(
                      'Rounding Rules',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                        color: isDark ? Colors.white : MerchantColors.lightTextPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Applied after currency conversion to avoid irregular decimals on both stores.',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: roundingMethod,
                      decoration: const InputDecoration(
                        labelText: 'Rounding method',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      items: const [
                        DropdownMenuItem(value: 'none', child: Text('None (No additional rounding)')),
                        DropdownMenuItem(value: 'round_up', child: Text('Round up')),
                        DropdownMenuItem(value: 'round_down', child: Text('Round down')),
                        DropdownMenuItem(value: 'nearest', child: Text('Nearest multiple')),
                      ],
                      onChanged: isSaving ? null : (val) {
                        if (val != null) setDialogState(() => roundingMethod = val);
                      },
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<double>(
                      value: roundingIncrement,
                      decoration: const InputDecoration(
                        labelText: 'Rounding increment',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      items: [
                        DropdownMenuItem(value: 0.05, child: Text('Multiples of $targetCurrency 0.05 (5 sen / cents)')),
                        DropdownMenuItem(value: 0.10, child: Text('Multiples of $targetCurrency 0.10 (10 sen / cents)')),
                        DropdownMenuItem(value: 0.50, child: Text('Multiples of $targetCurrency 0.50 (50 sen / cents)')),
                        DropdownMenuItem(value: 1.0, child: Text('Multiples of $targetCurrency 1.00 (1 unit)')),
                        DropdownMenuItem(value: 5.0, child: Text('Multiples of $targetCurrency 5.00 (5 units)')),
                        DropdownMenuItem(value: 10.0, child: Text('Multiples of $targetCurrency 10.00 (10 units)')),
                      ],
                      onChanged: isSaving || roundingMethod == 'none' ? null : (val) {
                        if (val != null) setDialogState(() => roundingIncrement = val);
                      },
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: isDark ? Colors.white.withValues(alpha: 0.04) : Colors.amber.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: isDark ? Colors.white.withValues(alpha: 0.08) : Colors.amber.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.info_outline, size: 18, color: Colors.amber),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Live Rule Preview (Example price $targetCurrency 43.27):',
                                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  roundingMethod == 'none'
                                      ? 'No rounding applied → Exported price: $targetCurrency ${illustrativePrice.toStringAsFixed(2)}'
                                      : 'Exported price will be: $targetCurrency ${illustrativeResult.toStringAsFixed(2)}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: MerchantColors.primaryTeal,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: isSaving ? null : () => Navigator.pop(dialogCtx),
                child: const Text('Cancel'),
              ),
              FilledButton.icon(
                onPressed: isSaving
                    ? null
                    : () async {
                        setDialogState(() => isSaving = true);
                        try {
                          final double? fixedRate = rateMode == 'fixed' && fixedRateController.text.isNotEmpty
                              ? double.tryParse(fixedRateController.text.trim())
                              : null;

                          final payload = {
                            'target_currency': targetCurrency,
                            'rate_mode': rateMode,
                            'fixed_rate': fixedRate,
                            'rounding_method': roundingMethod,
                            'rounding_increment': roundingIncrement,
                          };

                          final res = await _api.updateExportSettings(payload);
                          if (res['settings'] is Map) {
                            setState(() {
                              _exportPricingSettings = Map<String, dynamic>.from(res['settings'] as Map);
                              _wixCurrencySettings = Map<String, dynamic>.from(res['settings'] as Map);
                            });
                          }
                          Navigator.pop(dialogCtx);
                          if (mounted) {
                            ScaffoldMessenger.of(this.context).showSnackBar(
                              const SnackBar(
                                content: Text('Export pricing & rounding settings saved successfully.'),
                                backgroundColor: MerchantColors.success,
                              ),
                            );
                            await _loadIntegrationStatus();
                          }
                        } catch (e) {
                          setDialogState(() => isSaving = false);
                          ScaffoldMessenger.of(dialogCtx).showSnackBar(
                            SnackBar(
                              content: Text('Failed to save settings: $e'),
                              backgroundColor: MerchantColors.error,
                            ),
                          );
                        }
                      },
                icon: isSaving
                    ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.check, size: 16),
                label: const Text('Save Settings'),
                style: FilledButton.styleFrom(
                  backgroundColor: MerchantColors.primaryTeal,
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  /// Show product preview dialog with selection checkboxes
  void _showImportPreviewDialog(String platform) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final platformColor = platform == 'shopify'
        ? const Color(0xFF95BF47)
        : const Color(0xFF0C6EFC);
    final platformName = platform == 'shopify' ? 'Shopify' : 'Wix';

    // State variables OUTSIDE the builder to persist across rebuilds
    List<Map<String, dynamic>> products = [];
    Set<String> selectedIds = {};
    bool isLoading = true;
    bool isImporting = false;
    String? error;
    bool loadStarted = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            // Load products only once
            Future<void> loadProducts() async {
              if (dialogContext.mounted) {
                setDialogState(() {
                  isLoading = true;
                  error = null;
                });
              }

              try {
                final result = platform == 'shopify'
                    ? await _api.importFromShopify(preview: true)
                    : await _api.importFromWix(preview: true);

                final productList =
                    (result['products'] as List<dynamic>?) ?? [];
                if (dialogContext.mounted) {
                  setDialogState(() {
                    products = productList.cast<Map<String, dynamic>>();
                    // Select all unimported products by default
                    selectedIds = products
                        .where((p) => p['already_imported'] != true)
                        .map(
                          (p) =>
                              (p['shopify_id'] ?? p['wix_id'] ?? p['id'] ?? '')
                                  .toString(),
                        )
                        .toSet();
                    isLoading = false;
                  });
                }
              } catch (e) {
                if (dialogContext.mounted) {
                  setDialogState(() {
                    error = e.toString();
                    isLoading = false;
                  });
                }
              }
            }

            // Start loading only once using a flag
            if (!loadStarted) {
              loadStarted = true;
              Future.microtask(() => loadProducts());
            }

            return AlertDialog(
              title: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: platformColor.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      platform == 'shopify' ? Icons.shopping_bag : Icons.web,
                      color: platformColor,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text('Import from $platformName'),
                ],
              ),
              content: SizedBox(
                width: 600,
                height: 500,
                child: isLoading
                    ? const Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CircularProgressIndicator(),
                            SizedBox(height: 16),
                            Text('Loading products...'),
                          ],
                        ),
                      )
                    : error != null
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.error_outline,
                              size: 48,
                              color: MerchantColors.error,
                            ),
                            const SizedBox(height: 16),
                            Text('Error: $error'),
                            const SizedBox(height: 16),
                            FilledButton(
                              onPressed: () => loadProducts(),
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      )
                    : products.isEmpty
                    ? const Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.inventory_2_outlined,
                              size: 48,
                              color: Colors.grey,
                            ),
                            SizedBox(height: 16),
                            Text('No products found in your store'),
                          ],
                        ),
                      )
                    : Column(
                        children: [
                          // Header with select all
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? Colors.white.withOpacity(0.05)
                                  : Colors.grey.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              children: [
                                Checkbox(
                                  value: selectedIds.length == products.length,
                                  tristate: true,
                                  onChanged: (val) {
                                    setDialogState(() {
                                      if (selectedIds.length ==
                                          products.length) {
                                        selectedIds.clear();
                                      } else {
                                        selectedIds = products
                                            .map(
                                              (p) =>
                                                  (p['shopify_id'] ??
                                                          p['wix_id'] ??
                                                          p['id'] ??
                                                          '')
                                                      .toString(),
                                            )
                                            .toSet();
                                      }
                                    });
                                  },
                                ),
                                Text(
                                  '${selectedIds.length} of ${products.length} selected',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const Spacer(),
                                TextButton(
                                  onPressed: () => setDialogState(() {
                                    selectedIds = products
                                        .map(
                                          (p) =>
                                              (p['shopify_id'] ??
                                                      p['wix_id'] ??
                                                      p['id'] ??
                                                      '')
                                                  .toString(),
                                        )
                                        .toSet();
                                  }),
                                  child: const Text('Select All'),
                                ),
                                TextButton(
                                  onPressed: () =>
                                      setDialogState(() => selectedIds.clear()),
                                  child: const Text('Deselect All'),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          // Product list
                          Expanded(
                            child: ListView.builder(
                              itemCount: products.length,
                              itemBuilder: (context, index) {
                                final product = products[index];
                                final id =
                                    (product['shopify_id'] ??
                                            product['wix_id'] ??
                                            product['id'] ??
                                            '')
                                        .toString();
                                final name =
                                    product['name'] ??
                                    product['title'] ??
                                    'Unnamed Product';
                                final price = product['price'] ?? 0;
                                final inventory =
                                    product['inventory'] ??
                                    product['stock'] ??
                                    0;
                                final imageUrl =
                                    product['primary_image'] ??
                                    product['image_url'] ??
                                    product['image'];
                                final isSelected = selectedIds.contains(id);

                                return Container(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? platformColor.withOpacity(0.08)
                                        : (isDark
                                              ? Colors.white.withOpacity(0.03)
                                              : Colors.grey.withOpacity(0.05)),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: isSelected
                                          ? platformColor.withOpacity(0.3)
                                          : Colors.transparent,
                                    ),
                                  ),
                                  child: ListTile(
                                    leading: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Checkbox(
                                          value: isSelected,
                                          activeColor: platformColor,
                                          onChanged: (val) {
                                            setDialogState(() {
                                              if (val == true) {
                                                selectedIds.add(id);
                                              } else {
                                                selectedIds.remove(id);
                                              }
                                            });
                                          },
                                        ),
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(
                                            6,
                                          ),
                                          child: imageUrl != null
                                              ? Image.network(
                                                  imageUrl,
                                                  width: 48,
                                                  height: 48,
                                                  fit: BoxFit.cover,
                                                  errorBuilder: (_, __, ___) =>
                                                      Container(
                                                        width: 48,
                                                        height: 48,
                                                        color: Colors.grey
                                                            .withOpacity(0.2),
                                                        child: const Icon(
                                                          Icons.image,
                                                          size: 24,
                                                        ),
                                                      ),
                                                )
                                              : Container(
                                                  width: 48,
                                                  height: 48,
                                                  color: Colors.grey
                                                      .withOpacity(0.2),
                                                  child: const Icon(
                                                    Icons.image,
                                                    size: 24,
                                                  ),
                                                ),
                                        ),
                                      ],
                                    ),
                                    title: Text(
                                      name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    subtitle: Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: MerchantColors.success
                                                .withOpacity(0.15),
                                            borderRadius: BorderRadius.circular(
                                              4,
                                            ),
                                          ),
                                          child: Text(
                                            '\$${(price is num ? price : double.tryParse(price.toString()) ?? 0).toStringAsFixed(2)}',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                              color: MerchantColors.success,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          'Stock: $inventory',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: inventory == 0
                                                ? MerchantColors.error
                                                : (isDark
                                                      ? Colors.white54
                                                      : Colors.grey),
                                          ),
                                        ),
                                        if (product['already_imported'] == true) ...[
                                          const SizedBox(width: 8),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.blue.withOpacity(0.15),
                                              borderRadius: BorderRadius.circular(4),
                                            ),
                                            child: const Text(
                                              'Already Imported',
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w600,
                                                color: Colors.blue,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                    onTap: () {
                                      setDialogState(() {
                                        if (isSelected) {
                                          selectedIds.remove(id);
                                        } else {
                                          selectedIds.add(id);
                                        }
                                      });
                                    },
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
              ),
              actions: [
                TextButton(
                  onPressed: isImporting
                      ? null
                      : () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                FilledButton.icon(
                  onPressed: isImporting || selectedIds.isEmpty
                      ? null
                      : () async {
                          setDialogState(() => isImporting = true);
                          try {
                            // Import selected products
                            final result = platform == 'shopify'
                                ? await _api.importSelectedProducts(
                                    platform: 'shopify',
                                    productIds: selectedIds.toList(),
                                  )
                                : await _api.importSelectedProducts(
                                    platform: 'wix',
                                    productIds: selectedIds.toList(),
                                  );

                            if (dialogContext.mounted) {
                              Navigator.pop(dialogContext);
                            }

                            if (mounted) {
                              final created =
                                  result['created'] as int? ??
                                  result['imported'] as int? ??
                                  0;
                              final updated = result['updated'] as int? ?? 0;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Imported $created new, updated $updated products!',
                                  ),
                                  backgroundColor: MerchantColors.success,
                                ),
                              );
                            }
                          } catch (e) {
                            setDialogState(() => isImporting = false);
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Import failed: $e'),
                                  backgroundColor: MerchantColors.error,
                                ),
                              );
                            }
                          }
                        },
                  style: FilledButton.styleFrom(backgroundColor: platformColor),
                  icon: isImporting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.download),
                  label: Text(
                    isImporting
                        ? 'Importing...'
                        : 'Import ${selectedIds.length} Products',
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _disconnectWix() async {
    try {
      await _api.disconnectWix();
      setState(() {
        _wixConnected = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Wix disconnected'),
            backgroundColor: MerchantColors.warning,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Disconnect failed: $e'),
            backgroundColor: MerchantColors.error,
          ),
        );
      }
    }
  }

  Widget _buildIntegrationTile({
    required String name,
    required String description,
    required Color color,
    required IconData icon,
    required bool isDark,
    required VoidCallback onConnect,
  }) {
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: isDark
                      ? Colors.white
                      : MerchantColors.lightTextPrimary,
                ),
              ),
              Text(
                description,
                style: TextStyle(
                  fontSize: 12,
                  color: isDark
                      ? Colors.white38
                      : MerchantColors.lightTextSecondary,
                ),
              ),
            ],
          ),
        ),
        FilledButton(
          onPressed: onConnect,
          style: FilledButton.styleFrom(
            backgroundColor: color,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          ),
          child: const Text('Connect'),
        ),
      ],
    );
  }

  // ============== DIALOGS ==============

  void _showEditPersonalProfileDialog() {
    final session = _authService.currentSession;
    final nameController = TextEditingController(text: session?.name ?? '');
    final emailController = TextEditingController(text: session?.email ?? '');
    final formKey = GlobalKey<FormState>();
    bool isSaving = false;
    String? errorMessage;

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Row(
            children: [
              Icon(Icons.edit_outlined),
              SizedBox(width: 8),
              Text('Edit Personal Profile'),
            ],
          ),
          content: SizedBox(
            width: 420,
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Update your account name and email address. This will update your login credentials.',
                    style: TextStyle(fontSize: 13, color: Colors.grey),
                  ),
                  const SizedBox(height: 16),
                  if (errorMessage != null) ...[
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.red.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        errorMessage!,
                        style: const TextStyle(color: Colors.red, fontSize: 13),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextFormField(
                    controller: nameController,
                    decoration: const InputDecoration(
                      labelText: 'Full Name',
                      prefixIcon: Icon(Icons.person_outline),
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Name is required' : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: emailController,
                    decoration: const InputDecoration(
                      labelText: 'Account Email',
                      prefixIcon: Icon(Icons.email_outlined),
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.emailAddress,
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return 'Email is required';
                      if (!RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(v.trim())) return 'Enter a valid email';
                      return null;
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: isSaving ? null : () => Navigator.pop(dialogContext),
              child: Text(context.tr('cancel')),
            ),
            FilledButton(
              onPressed: isSaving
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      setDialogState(() {
                        isSaving = true;
                        errorMessage = null;
                      });
                      try {
                        final newName = nameController.text.trim();
                        final newEmail = emailController.text.trim();
                        await _api.updateUserProfile(name: newName, email: newEmail);
                        await _authService.updateSession(name: newName, email: newEmail);
                        if (!dialogContext.mounted) return;
                        Navigator.pop(dialogContext);
                        if (mounted) {
                          setState(() {});
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Profile updated successfully'),
                              backgroundColor: Colors.green,
                            ),
                          );
                        }
                      } catch (e) {
                        setDialogState(() {
                          isSaving = false;
                          errorMessage = e.toString().replaceFirst('Exception: ', '');
                        });
                      }
                    },
              child: isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Text('Save Changes'),
            ),
          ],
        ),
      ),
    );
  }

  void _showChangePasswordDialog() {
    final currentController = TextEditingController();
    final newController = TextEditingController();
    final confirmController = TextEditingController();
    bool isLoading = false;
    final session = _authService.currentSession;
    final isShared = session?.isSharedIdentity ?? false;
    final warningMessage = session?.passwordWarningMessage;
    final connectedApps = session?.connectedAppNames ?? [];

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Change Password'),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // KCC ID shared identity warning
                if (isShared && connectedApps.isNotEmpty) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.amber.shade50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.amber.shade300),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.link,
                          size: 20,
                          color: Colors.amber.shade800,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Linked KCC ID Account',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                  color: Colors.amber.shade900,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                warningMessage ??
                                    'This account is managed by KCC ID. Changing your password will also apply to: ${connectedApps.join(', ')}.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.amber.shade800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                TextField(
                  controller: currentController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Current Password',
                    prefixIcon: Icon(Icons.lock_outline),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: newController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'New Password',
                    prefixIcon: Icon(Icons.lock),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: confirmController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Confirm New Password',
                    prefixIcon: Icon(Icons.lock_clock),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(context.tr('cancel')),
            ),
            FilledButton(
              onPressed: isLoading
                  ? null
                  : () async {
                      if (newController.text != confirmController.text) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Passwords do not match'),
                            backgroundColor: MerchantColors.error,
                          ),
                        );
                        return;
                      }

                      // Show confirmation dialog if shared identity
                      if (isShared && connectedApps.isNotEmpty) {
                        final confirmed = await showDialog<bool>(
                          context: dialogContext,
                          builder: (ctx) => AlertDialog(
                            title: Row(
                              children: [
                                Icon(
                                  Icons.warning_amber_rounded,
                                  color: Colors.amber.shade700,
                                ),
                                const SizedBox(width: 8),
                                const Text('Confirm Password Change'),
                              ],
                            ),
                            content: Text(
                              'This will change your password for all connected apps:\n\n'
                              '${connectedApps.map((n) => '  \u2022 $n').join('\n')}\n\n'
                              'Are you sure you want to continue?',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(ctx, false),
                                child: const Text('Cancel'),
                              ),
                              FilledButton(
                                onPressed: () => Navigator.pop(ctx, true),
                                style: FilledButton.styleFrom(
                                  backgroundColor: Colors.amber.shade700,
                                ),
                                child: const Text('Change Password'),
                              ),
                            ],
                          ),
                        );
                        if (confirmed != true) return;
                      }

                      setDialogState(() => isLoading = true);
                      try {
                        await _api.changePassword(
                          currentPassword: currentController.text,
                          newPassword: newController.text,
                        );
                        if (dialogContext.mounted) {
                          Navigator.pop(dialogContext);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Password changed successfully'),
                              backgroundColor: MerchantColors.success,
                            ),
                          );
                        }
                      } catch (e) {
                        setDialogState(() => isLoading = false);
                        if (dialogContext.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Error: $e'),
                              backgroundColor: MerchantColors.error,
                            ),
                          );
                        }
                      }
                    },
              child: isLoading
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Update Password'),
            ),
          ],
        ),
      ),
    );
  }

  void _showLanguagePicker() {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showModalBottomSheet(
      context: context,
      backgroundColor: isDark ? MerchantColors.darkCard : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                context.tr('language'),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            ListTile(
              leading: const Text('🇺🇸', style: TextStyle(fontSize: 24)),
              title: const Text('English'),
              trailing: _settings.locale.languageCode == 'en'
                  ? const Icon(Icons.check, color: MerchantColors.primaryTeal)
                  : null,
              onTap: () {
                _settings.setLanguage('en');
                Navigator.pop(sheetContext);
              },
            ),
            ListTile(
              leading: const Text('🇨🇳', style: TextStyle(fontSize: 24)),
              title: const Text('中文'),
              trailing: _settings.locale.languageCode == 'zh'
                  ? const Icon(Icons.check, color: MerchantColors.primaryTeal)
                  : null,
              onTap: () {
                _settings.setLanguage('zh');
                Navigator.pop(sheetContext);
              },
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  void _connectShopify(BuildContext context) {
    final storeController = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Connect Shopify Store'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Enter your Shopify store domain to connect and import products.',
            ),
            const SizedBox(height: 16),
            TextField(
              controller: storeController,
              decoration: const InputDecoration(
                labelText: 'Store Domain',
                hintText: 'yourstore.myshopify.com',
                prefixIcon: Icon(Icons.store),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final domain = storeController.text.trim();
              if (domain.isEmpty) return;

              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Initiating Shopify connection...'),
                  backgroundColor: MerchantColors.primaryTeal,
                ),
              );

              try {
                final authUrl = await _api.initiateShopifyAuth(domain);
                if (authUrl != null) {
                  // Open popup and track it for auto-refresh
                  final popup = _openOAuthPopup(authUrl, 'shopify_oauth');
                  _pollForPopupClose(popup, 'Shopify');
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Error: $e'),
                      backgroundColor: MerchantColors.error,
                    ),
                  );
                }
              }
            },
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF95BF47),
            ),
            child: const Text('Connect'),
          ),
        ],
      ),
    );
  }

  /// Open OAuth URL in a centered popup window
  html.WindowBase? _openOAuthPopup(String url, String name) {
    const width = 700;
    const height = 800;
    final screenW = html.window.screen?.width ?? 1280;
    final screenH = html.window.screen?.height ?? 800;
    final left = (screenW - width) ~/ 2;
    final top = (screenH - height) ~/ 2;
    final features = 'width=$width,height=$height,top=$top,left=$left,scrollbars=yes,status=yes,resizable=yes';
    return html.window.open(url, name, features);
  }

  /// Poll for OAuth completion by actively checking status and monitoring popup window
  void _pollForPopupClose(html.WindowBase? popup, String platform) {
    if (popup == null) {
      debugPrint('[$platform] Popup was null, cannot poll');
      return;
    }

    if (mounted) {
      setState(() {
        if (platform == 'Shopify') {
          _loadingShopifyStatus = true;
        } else {
          _loadingWixStatus = true;
        }
      });
    }

    int attempts = 0;
    const maxAttempts = 60; // 60 seconds (every 1s)

    Future.doWhile(() async {
      await Future.delayed(const Duration(seconds: 1));
      attempts++;

      // 1. Actively poll backend status
      try {
        if (platform == 'Wix') {
          final status = await _api.getWixStatus();
          if (status['connected'] == true) {
            if (mounted) {
              setState(() {
                _wixConnected = true;
                _loadingWixStatus = false;
              });
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Wix connected successfully!'),
                  backgroundColor: MerchantColors.primaryTeal,
                ),
              );
            }
            try {
              popup.close();
            } catch (_) {}
            return false;
          }
        } else if (platform == 'Shopify') {
          final status = await _api.getShopifyStatus();
          if (status['connected'] == true) {
            if (mounted) {
              setState(() {
                _shopifyConnected = true;
                _shopifyShopDomain = status['shop_domain'] as String?;
                _loadingShopifyStatus = false;
              });
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Shopify connected successfully!'),
                  backgroundColor: MerchantColors.primaryTeal,
                ),
              );
            }
            try {
              popup.close();
            } catch (_) {}
            return false;
          }
        }
      } catch (e) {
        debugPrint('[$platform] Status check during poll: $e');
      }

      // 2. Check if popup was closed manually
      try {
        final isClosed = popup.closed ?? false;
        if (isClosed) {
          if (mounted) {
            await _loadIntegrationStatus();
          }
          return false;
        }
      } catch (e) {
        debugPrint('[$platform] Error checking popup status: $e');
      }

      final shouldContinue = attempts < maxAttempts;
      if (!shouldContinue && mounted) {
        setState(() {
          _loadingShopifyStatus = false;
          _loadingWixStatus = false;
        });
      }
      return shouldContinue;
    });
  }

  void _connectWix(BuildContext context) async {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Opening Wix connection...'),
        backgroundColor: MerchantColors.primaryTeal,
      ),
    );

    try {
      final authUrl = await _api.initiateWixAuth();
      if (authUrl != null) {
        final popup = _openOAuthPopup(authUrl, 'wix_oauth');
        _pollForPopupClose(popup, 'Wix');
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Failed to initiate Wix authorization'),
              backgroundColor: MerchantColors.error,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: MerchantColors.error,
          ),
        );
      }
    }
  }

  void _showDeleteAccountDialog() {
    final confirmationController = TextEditingController();
    final passwordController = TextEditingController();
    bool isLoading = false;
    bool isConfirmed = false;
    String? error;

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(context.tr('delete_account')),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'This action is permanent and cannot be undone. All your data, products, and records will be deleted.',
                  style: TextStyle(
                    color: MerchantColors.error,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                CheckboxListTile(
                  value: isConfirmed,
                  onChanged: (val) =>
                      setDialogState(() => isConfirmed = val ?? false),
                  title: const Text('I understand the consequences'),
                  contentPadding: EdgeInsets.zero,
                  activeColor: MerchantColors.error,
                  controlAffinity: ListTileControlAffinity.leading,
                ),
                if (isConfirmed) ...[
                  const SizedBox(height: 16),
                  const Text('Please type "DELETE" to confirm:'),
                  const SizedBox(height: 8),
                  TextField(
                    controller: confirmationController,
                    decoration: const InputDecoration(
                      hintText: 'DELETE',
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (val) => setDialogState(() {}),
                  ),
                  const SizedBox(height: 16),
                  const Text('Enter your password:'),
                  const SizedBox(height: 8),
                  TextField(
                    controller: passwordController,
                    obscureText: true,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.lock_outline),
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (val) => setDialogState(() {}),
                  ),
                ],
                if (error != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    error!,
                    style: const TextStyle(
                      color: MerchantColors.error,
                      fontSize: 13,
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(context.tr('cancel')),
            ),
            FilledButton(
              onPressed:
                  !isConfirmed ||
                      confirmationController.text != 'DELETE' ||
                      passwordController.text.isEmpty ||
                      isLoading
                  ? null
                  : () async {
                      setDialogState(() {
                        isLoading = true;
                        error = null;
                      });
                      try {
                        await _api.deleteAccount(passwordController.text);
                        if (dialogContext.mounted) {
                          Navigator.pop(dialogContext);
                          _authService.logout();
                        }
                      } catch (e) {
                        setDialogState(() {
                          isLoading = false;
                          error = e.toString().replaceFirst('Exception: ', '');
                        });
                      }
                    },
              style: FilledButton.styleFrom(
                backgroundColor: MerchantColors.error,
              ),
              child: isLoading
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Delete Permanently'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ShakeOnTick extends StatefulWidget {
  const _ShakeOnTick({
    required this.tick,
    required this.enabled,
    required this.child,
  });

  final int tick;
  final bool enabled;
  final Widget child;

  @override
  State<_ShakeOnTick> createState() => _ShakeOnTickState();
}

class _ShakeOnTickState extends State<_ShakeOnTick>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _offset;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
    );
    _offset = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0, end: -8), weight: 1),
      TweenSequenceItem(tween: Tween(begin: -8, end: 8), weight: 2),
      TweenSequenceItem(tween: Tween(begin: 8, end: -6), weight: 2),
      TweenSequenceItem(tween: Tween(begin: -6, end: 6), weight: 2),
      TweenSequenceItem(tween: Tween(begin: 6, end: 0), weight: 1),
    ]).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
  }

  @override
  void didUpdateWidget(covariant _ShakeOnTick oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.enabled && widget.tick != oldWidget.tick) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _offset,
      child: widget.child,
      builder: (context, child) =>
          Transform.translate(offset: Offset(_offset.value, 0), child: child),
    );
  }
}
