import 'package:flutter/material.dart';

import '../../services/merchant_api.dart';
import '../../theme/merchant_theme.dart';
import 'pickup_addresses_screen.dart';

class ShippingSettingsScreen extends StatefulWidget {
  const ShippingSettingsScreen({super.key});

  @override
  State<ShippingSettingsScreen> createState() => _ShippingSettingsScreenState();
}

class _ShippingSettingsScreenState extends State<ShippingSettingsScreen> with SingleTickerProviderStateMixin {
  final MerchantApi _api = MerchantApi.instance;
  late TabController _tabController;

  bool _isLoading = true;
  Map<String, dynamic> _setupStatus = {};
  List<Map<String, dynamic>> _carrierConfigs = [];
  List<Map<String, dynamic>> _shippingOptions = [];
  List<Map<String, dynamic>> _allPlatforms = [];
  String _baseCurrency = 'USD';

  String get _currencySymbol {
    switch (_baseCurrency.toUpperCase()) {
      case 'CNY': case 'JPY': return '¥';
      case 'EUR': return '€';
      case 'GBP': return '£';
      case 'AUD': return 'A\$';
      case 'KRW': return '₩';
      case 'INR': return '₹';
      case 'MYR': return 'RM';
      case 'KES': return 'KSh';
      case 'NGN': return '₦';
      case 'THB': return '฿';
      default: return '\$';
    }
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadAll();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        _api.fetchShippingSetupStatus(),
        _api.fetchCarrierConfigs(),
        _api.fetchShippingOptions(),
        _api.fetchCarrierOptions(),
        _api.fetchProfile(),
      ]);
      if (!mounted) return;
      setState(() {
        _setupStatus = results[0] as Map<String, dynamic>;
        _carrierConfigs = results[1] as List<Map<String, dynamic>>;
        _shippingOptions = results[2] as List<Map<String, dynamic>>;
        final carrierData = results[3] as Map<String, dynamic>;
        final platformsRaw = carrierData['data']?['all_platforms'] as List<dynamic>? ?? [];
        _allPlatforms = platformsRaw.map((e) => e as Map<String, dynamic>).toList();
        final profile = results[4] as Map<String, dynamic>;
        _baseCurrency = profile['base_currency'] as String? ?? 'USD';
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load shipping settings: $e'), backgroundColor: MerchantColors.error),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Shipping Settings'),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: MerchantColors.primaryTeal,
          labelColor: MerchantColors.primaryTeal,
          unselectedLabelColor: isDark ? Colors.white54 : MerchantColors.lightTextSecondary,
          tabs: const [
            Tab(icon: Icon(Icons.hub, size: 20), text: 'Platforms'),
            Tab(icon: Icon(Icons.local_shipping, size: 20), text: 'Options'),
            Tab(icon: Icon(Icons.checklist, size: 20), text: 'Status'),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _buildPlatformsTab(isDark),
                _buildOptionsTab(isDark),
                _buildStatusTab(isDark),
              ],
            ),
    );
  }

  // ============ PLATFORMS TAB ============

  Widget _buildPlatformsTab(bool isDark) {
    return RefreshIndicator(
      onRefresh: _loadAll,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Connected platforms
          if (_carrierConfigs.isNotEmpty) ...[
            Text('Connected Platforms', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: isDark ? Colors.white : MerchantColors.lightTextPrimary)),
            const SizedBox(height: 12),
            ..._carrierConfigs.where((config) => (config['carrier_code'] as String? ?? '') != 'manual').map((config) => _buildConnectedPlatformCard(config, isDark)),
            const SizedBox(height: 24),
          ],
          // Available platforms
          Text('Available Platforms', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: isDark ? Colors.white : MerchantColors.lightTextPrimary)),
          const SizedBox(height: 12),
          ..._allPlatforms.where((p) {
            final code = p['code'] as String? ?? '';
            if (code == 'manual') {
              return false;
            }
            return !_carrierConfigs.any((c) => c['carrier_code'] == code);
          }).map((platform) => _buildAvailablePlatformCard(platform, isDark)),
        ],
      ),
    );
  }

  Widget _buildConnectedPlatformCard(Map<String, dynamic> config, bool isDark) {
    final isActive = config['is_active'] == true;
    final code = config['carrier_code'] as String? ?? '';
    final name = config['carrier_name'] as String? ?? code;
    final hasCredentials = config['has_credentials'] == true;
    final platform = _allPlatforms.firstWhere((p) => p['code'] == code, orElse: () => <String, dynamic>{});
    final description = platform['description'] as String? ?? '';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isDark ? MerchantColors.primaryTeal.withAlpha(20) : MerchantColors.primaryTeal.withAlpha(10),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isActive ? MerchantColors.primaryTeal.withAlpha(76) : Colors.transparent,
          width: 1.5,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _platformIcon(code, 36),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      if (description.isNotEmpty)
                        Text(description, style: TextStyle(fontSize: 12, color: isDark ? Colors.white54 : MerchantColors.lightTextSecondary), maxLines: 2, overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: isActive ? MerchantColors.success.withAlpha(38) : MerchantColors.warning.withAlpha(38),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    isActive ? 'Connected' : 'Inactive',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: isActive ? MerchantColors.success : MerchantColors.warning),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(hasCredentials ? Icons.vpn_key : Icons.vpn_key_off, size: 14, color: hasCredentials ? MerchantColors.success : MerchantColors.error),
                const SizedBox(width: 6),
                Text(hasCredentials ? 'API key configured' : 'No API key', style: TextStyle(fontSize: 12, color: isDark ? Colors.white54 : MerchantColors.lightTextSecondary)),
                const Spacer(),
                TextButton.icon(
                  onPressed: () => _showEditCarrierDialog(config),
                  icon: const Icon(Icons.edit, size: 16),
                  label: const Text('Edit'),
                  style: TextButton.styleFrom(foregroundColor: MerchantColors.primaryTeal),
                ),
                const SizedBox(width: 4),
                TextButton.icon(
                  onPressed: () => _confirmDeleteCarrier(config),
                  icon: Icon(Icons.delete_outline, size: 16, color: MerchantColors.error),
                  label: Text('Remove', style: TextStyle(color: MerchantColors.error)),
                  style: TextButton.styleFrom(foregroundColor: MerchantColors.error),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAvailablePlatformCard(Map<String, dynamic> platform, bool isDark) {
    final code = platform['code'] as String? ?? '';
    final name = platform['name'] as String? ?? code;
    final description = platform['description'] as String? ?? '';
    final requiresKey = platform['requires_api_key'] == true;
    final rateCapable = platform['rate_capable'] == true;
    final labelCapable = platform['label_capable'] == true;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withAlpha(10) : Colors.grey.withAlpha(15),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _platformIcon(code, 36),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      if (description.isNotEmpty)
                        Text(description, style: TextStyle(fontSize: 12, color: isDark ? Colors.white54 : MerchantColors.lightTextSecondary), maxLines: 2, overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                if (rateCapable) _capabilityChip('Live Rates', Icons.speed, MerchantColors.primaryTeal),
                if (labelCapable) _capabilityChip('Labels', Icons.print, MerchantColors.info),
                if (!requiresKey) _capabilityChip('No API Key', Icons.lock_open, MerchantColors.success),
              ],
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.icon(
                onPressed: () => _showConnectPlatformDialog(platform),
                icon: const Icon(Icons.add_link, size: 18),
                label: const Text('Connect'),
                style: FilledButton.styleFrom(backgroundColor: MerchantColors.primaryTeal),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _capabilityChip(String label, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withAlpha(25),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(label, style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  Widget _platformIcon(String code, double size) {
    final iconMap = {
      'shippo': Icons.rocket_launch,
      'easypost': Icons.mail,
      'kuaidi100': Icons.inventory_2,
      'pos_malaysia': Icons.local_post_office,
      'jt_express_api': Icons.delivery_dining,
      'manual': Icons.edit_note,
    };
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: MerchantColors.primaryTeal.withAlpha(38),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(iconMap[code] ?? Icons.local_shipping, color: MerchantColors.primaryTeal, size: size * 0.55),
    );
  }

  // ============ OPTIONS TAB ============

  Widget _buildOptionsTab(bool isDark) {
    final connectedRateConfigs = _carrierConfigs.where((config) {
      if (config['is_active'] != true) {
        return false;
      }
      final code = config['carrier_code'] as String? ?? '';
      final platform = _allPlatforms.firstWhere((p) => p['code'] == code, orElse: () => <String, dynamic>{});
      return platform['rate_capable'] == true;
    }).toList();
    final carrierLinkedOptionIds = _shippingOptions
        .where((option) => option['type'] == 'carrier')
        .map((option) => (option['carrier_config_id'] as num?)?.toInt())
        .whereType<int>()
        .toSet();

    return RefreshIndicator(
      onRefresh: _loadAll,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Shipping Options', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: isDark ? Colors.white : MerchantColors.lightTextPrimary)),
              FilledButton.icon(
                onPressed: _showAddOptionDialog,
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Add'),
                style: FilledButton.styleFrom(backgroundColor: MerchantColors.primaryTeal),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (connectedRateConfigs.isNotEmpty) ...[
            Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isDark ? MerchantColors.primaryTeal.withAlpha(15) : MerchantColors.primaryTeal.withAlpha(10),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: isDark ? Colors.white10 : MerchantColors.lightBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Connected rate platforms', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: isDark ? Colors.white : MerchantColors.lightTextPrimary)),
                  const SizedBox(height: 4),
                  Text(
                    'Connected platforms do not appear as checkout methods until you create a carrier-linked shipping option for them.',
                    style: TextStyle(fontSize: 12, color: isDark ? Colors.white70 : MerchantColors.lightTextSecondary),
                  ),
                  const SizedBox(height: 12),
                  ...connectedRateConfigs.map((config) {
                    final configId = (config['id'] as num?)?.toInt();
                    final carrierName = config['carrier_name'] as String? ?? config['carrier_code'] as String? ?? 'Carrier';
                    final hasLinkedOption = configId != null && carrierLinkedOptionIds.contains(configId);

                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: isDark ? Colors.white10 : Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: isDark ? Colors.white10 : MerchantColors.lightBorder),
                      ),
                      child: Row(
                        children: [
                          _platformIcon(config['carrier_code'] as String? ?? '', 32),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(carrierName, style: const TextStyle(fontWeight: FontWeight.w600)),
                                const SizedBox(height: 2),
                                Text(
                                  hasLinkedOption ? 'Already linked to a checkout shipping option' : 'Not yet visible at checkout',
                                  style: TextStyle(fontSize: 12, color: hasLinkedOption ? MerchantColors.success : (isDark ? Colors.white60 : MerchantColors.lightTextSecondary)),
                                ),
                              ],
                            ),
                          ),
                          if (hasLinkedOption)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: MerchantColors.success.withAlpha(35),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text('Linked', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: MerchantColors.success)),
                            )
                          else
                            FilledButton(
                              onPressed: configId == null
                                  ? null
                                  : () => _showAddOptionDialog(initialType: 'carrier', initialCarrierConfigId: configId, initialName: '$carrierName Shipping'),
                              style: FilledButton.styleFrom(backgroundColor: MerchantColors.primaryTeal),
                              child: const Text('Add live-rate option'),
                            ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          ],
          if (_shippingOptions.isEmpty)
            _emptyState(
              isDark,
              icon: Icons.local_shipping_outlined,
              title: 'No shipping options yet',
              subtitle: 'Add flat rate, pickup, carrier-linked, or custom shipping options for your customers.',
            )
          else
            ..._shippingOptions.map((option) => _buildOptionCard(option, isDark)),
        ],
      ),
    );
  }

  Widget _buildOptionCard(Map<String, dynamic> option, bool isDark) {
    final type = option['type'] as String? ?? 'flat_rate';
    final name = option['name'] as String? ?? 'Shipping';
    final priceRaw = option['price'];
    final price = priceRaw is num ? priceRaw.toDouble() : (priceRaw is String ? (double.tryParse(priceRaw) ?? 0.0) : null);
    final isActive = option['is_active'] == true;
    final minDays = option['estimated_days_min'];
    final maxDays = option['estimated_days_max'];
    final threshold = option['free_shipping_threshold'];
    final id = option['id'];
    final carrierConfig = option['carrier_config'] as Map<String, dynamic>?;

    final typeIcons = {
      'flat_rate': Icons.attach_money,
      'pickup': Icons.store,
      'own_shipping': Icons.local_shipping,
      'carrier': Icons.hub,
    };

    final typeLabels = {
      'flat_rate': 'Flat Rate',
      'pickup': 'Pickup',
      'own_shipping': 'Own Shipping',
      'carrier': 'Carrier-linked',
    };

    final thresholdValue = threshold is num
        ? threshold.toDouble()
        : double.tryParse(threshold?.toString() ?? '');

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isDark ? MerchantColors.primaryTeal.withAlpha(15) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: isDark ? Colors.white10 : MerchantColors.lightBorder),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: MerchantColors.primaryTeal.withAlpha(30),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(typeIcons[type] ?? Icons.local_shipping, color: MerchantColors.primaryTeal, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: isDark ? Colors.white10 : Colors.grey.shade200,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(typeLabels[type] ?? type, style: TextStyle(fontSize: 10, color: isDark ? Colors.white54 : MerchantColors.lightTextSecondary)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      if (type == 'carrier')
                        Text('Live rates', style: TextStyle(fontSize: 13, color: MerchantColors.primaryTeal, fontWeight: FontWeight.w600)),
                      if (type != 'carrier' && price != null && price > 0)
                        Text('$_currencySymbol${price.toStringAsFixed(2)}', style: TextStyle(fontSize: 13, color: MerchantColors.primaryTeal, fontWeight: FontWeight.w600)),
                      if (type != 'carrier' && (price == null || price == 0))
                        Text('Free', style: TextStyle(fontSize: 13, color: MerchantColors.success, fontWeight: FontWeight.w600)),
                      if (minDays != null || maxDays != null) ...[
                        const SizedBox(width: 12),
                        Icon(Icons.schedule, size: 12, color: isDark ? Colors.white38 : MerchantColors.lightTextSecondary),
                        const SizedBox(width: 4),
                        Text(
                          maxDays != null ? '$minDays-$maxDays days' : '$minDays days',
                          style: TextStyle(fontSize: 12, color: isDark ? Colors.white38 : MerchantColors.lightTextSecondary),
                        ),
                      ],
                      if (thresholdValue != null && thresholdValue > 0) ...[
                        const SizedBox(width: 12),
                        Text('Free over $_currencySymbol${thresholdValue.toStringAsFixed(0)}', style: TextStyle(fontSize: 11, color: MerchantColors.success)),
                      ],
                    ],
                  ),
                  if (carrierConfig != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Carrier: ${carrierConfig['carrier_name'] ?? carrierConfig['carrier_code'] ?? 'Linked carrier'}',
                      style: TextStyle(fontSize: 12, color: isDark ? Colors.white54 : MerchantColors.lightTextSecondary),
                    ),
                  ],
                ],
              ),
            ),
            Switch(
              value: isActive,
              onChanged: (v) => _toggleOption(id, v),
              activeThumbColor: MerchantColors.primaryTeal,
            ),
            PopupMenuButton<String>(
              onSelected: (action) {
                if (action == 'edit') _showEditOptionDialog(option);
                if (action == 'delete') _confirmDeleteOption(option);
              },
              itemBuilder: (context) => [
                const PopupMenuItem(value: 'edit', child: Text('Edit')),
                const PopupMenuItem(value: 'delete', child: Text('Delete')),
              ],
              icon: Icon(Icons.more_vert, color: isDark ? Colors.white38 : MerchantColors.lightTextSecondary),
            ),
          ],
        ),
      ),
    );
  }

  // ============ STATUS TAB ============

  Widget _buildStatusTab(bool isDark) {
    final isComplete = _setupStatus['complete'] == true;
    final hasCarrier = _setupStatus['has_carrier'] == true;
    final hasOptions = _setupStatus['has_shipping_options'] == true;
    final hasPickup = _setupStatus['has_pickup_address'] == true;
    final hasParcel = _setupStatus['has_default_parcel'] == true;
    final manualReady = _setupStatus['manual_shipping_ready'] == true;
    final liveReady = _setupStatus['live_rates_ready'] == true;
    final statusMessage = _setupStatus['message'] as String?;

    return RefreshIndicator(
      onRefresh: _loadAll,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isComplete
                    ? [MerchantColors.success.withAlpha(38), MerchantColors.success.withAlpha(13)]
                    : [MerchantColors.warning.withAlpha(38), MerchantColors.warning.withAlpha(13)],
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Icon(
                  isComplete ? Icons.check_circle : Icons.warning_amber_rounded,
                  color: isComplete ? MerchantColors.success : MerchantColors.warning,
                  size: 40,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isComplete ? 'Shipping Ready' : 'Setup Incomplete',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: isDark ? Colors.white : MerchantColors.lightTextPrimary),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        statusMessage?.isNotEmpty == true
                            ? statusMessage!
                            : (isComplete
                                ? 'Your shipping is configured. Customers can see your shipping options at checkout.'
                                : 'Complete the steps below to enable shipping for your products.'),
                        style: TextStyle(fontSize: 13, color: isDark ? Colors.white70 : MerchantColors.lightTextSecondary),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _readinessChip('Manual', manualReady, isDark),
                          _readinessChip('Live Rates', liveReady, isDark),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          _statusItem(isDark, 'Connect a shipping platform', 'Connect Shippo, EasyPost, or another carrier to get live rates.', hasCarrier, () {
            _tabController.animateTo(0);
          }),
          _statusItem(isDark, 'Add shipping options', 'Set up flat rate, pickup, carrier-linked, or custom shipping methods.', hasOptions, () {
            _tabController.animateTo(1);
          }),
          _statusItem(isDark, 'Set pickup address', 'Add your warehouse or store address for shipping origin.', hasPickup, _openPickupAddresses),
          _statusItem(isDark, 'Set default parcel', 'Configure default package dimensions for rate calculations.', hasParcel, _showDefaultParcelDialog),
        ],
      ),
    );
  }

  Widget _readinessChip(String label, bool ready, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: ready ? MerchantColors.success.withAlpha(35) : (isDark ? Colors.white10 : Colors.grey.shade200),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        '$label ${ready ? 'ready' : 'pending'}',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: ready ? MerchantColors.success : (isDark ? Colors.white70 : MerchantColors.lightTextSecondary),
        ),
      ),
    );
  }

  Widget _statusItem(bool isDark, String title, String subtitle, bool done, VoidCallback? onTap) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withAlpha(10) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: done ? MerchantColors.success.withAlpha(76) : (isDark ? Colors.white10 : MerchantColors.lightBorder)),
      ),
      child: ListTile(
        leading: Icon(
          done ? Icons.check_circle : Icons.radio_button_unchecked,
          color: done ? MerchantColors.success : (isDark ? Colors.white24 : Colors.grey.shade400),
          size: 28,
        ),
        title: Text(title, style: TextStyle(fontWeight: FontWeight.w600, decoration: done ? TextDecoration.lineThrough : null)),
        subtitle: Text(subtitle, style: TextStyle(fontSize: 12, color: isDark ? Colors.white38 : MerchantColors.lightTextSecondary)),
        trailing: onTap != null ? Icon(Icons.arrow_forward_ios, size: 16, color: MerchantColors.primaryTeal) : null,
        onTap: onTap,
      ),
    );
  }

  Widget _emptyState(bool isDark, {required IconData icon, required String title, required String subtitle}) {
    return Container(
      padding: const EdgeInsets.all(32),
      child: Column(
        children: [
          Icon(icon, size: 48, color: isDark ? Colors.white24 : Colors.grey.shade300),
          const SizedBox(height: 16),
          Text(title, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16, color: isDark ? Colors.white54 : MerchantColors.lightTextSecondary)),
          const SizedBox(height: 8),
          Text(subtitle, textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: isDark ? Colors.white38 : MerchantColors.lightTextSecondary)),
        ],
      ),
    );
  }

  // ============ DIALOGS ============

  void _showConnectPlatformDialog(Map<String, dynamic> platform) {
    final code = platform['code'] as String? ?? '';
    final name = platform['name'] as String? ?? code;
    final requiresKey = platform['requires_api_key'] == true;
    final requiresSecret = platform['requires_api_secret'] == true;
    final apiKeyController = TextEditingController();
    final apiSecretController = TextEditingController();
    bool isLoading = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text('Connect $name'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(platform['description'] as String? ?? '', style: TextStyle(fontSize: 13, color: Colors.grey.shade600)),
                if (requiresKey) ...[
                  const SizedBox(height: 16),
                  TextField(
                    controller: apiKeyController,
                    decoration: const InputDecoration(labelText: 'API Key', prefixIcon: Icon(Icons.vpn_key, size: 20)),
                    obscureText: true,
                  ),
                ],
                if (requiresSecret) ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: apiSecretController,
                    decoration: const InputDecoration(labelText: 'API Secret', prefixIcon: Icon(Icons.lock, size: 20)),
                    obscureText: true,
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            FilledButton(
              onPressed: isLoading
                  ? null
                  : () async {
                      setDialogState(() => isLoading = true);
                      try {
                        await _api.createCarrierConfig({
                          'carrier_code': code,
                          'carrier_name': name,
                          if (requiresKey) 'api_key': apiKeyController.text,
                          if (requiresSecret) 'api_secret': apiSecretController.text,
                          'is_default': _carrierConfigs.isEmpty,
                        });
                        if (mounted) Navigator.pop(ctx);
                        _loadAll();
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('$name connected successfully'), backgroundColor: MerchantColors.success),
                          );
                        }
                      } catch (e) {
                        setDialogState(() => isLoading = false);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Failed: $e'), backgroundColor: MerchantColors.error),
                          );
                        }
                      }
                    },
              style: FilledButton.styleFrom(backgroundColor: MerchantColors.primaryTeal),
              child: isLoading ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Connect'),
            ),
          ],
        ),
      ),
    );
  }

  void _showEditCarrierDialog(Map<String, dynamic> config) {
    final id = config['id'] as int;
    final code = config['carrier_code'] as String? ?? '';
    final name = config['carrier_name'] as String? ?? code;
    final apiKeyController = TextEditingController();
    final apiSecretController = TextEditingController();
    bool isActive = config['is_active'] == true;
    bool isLoading = false;

    final platform = _allPlatforms.firstWhere((p) => p['code'] == code, orElse: () => <String, dynamic>{});
    final requiresKey = platform['requires_api_key'] == true;
    final requiresSecret = platform['requires_api_secret'] == true;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text('Edit $name'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SwitchListTile(
                  title: const Text('Active'),
                  value: isActive,
                  onChanged: (v) => setDialogState(() => isActive = v),
                  activeThumbColor: MerchantColors.primaryTeal,
                ),
                if (requiresKey) ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: apiKeyController,
                    decoration: const InputDecoration(labelText: 'New API Key (leave empty to keep current)', prefixIcon: Icon(Icons.vpn_key, size: 20)),
                    obscureText: true,
                  ),
                ],
                if (requiresSecret) ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: apiSecretController,
                    decoration: const InputDecoration(labelText: 'New API Secret (leave empty to keep current)', prefixIcon: Icon(Icons.lock, size: 20)),
                    obscureText: true,
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            FilledButton(
              onPressed: isLoading
                  ? null
                  : () async {
                      setDialogState(() => isLoading = true);
                      try {
                        final body = <String, dynamic>{'is_active': isActive};
                        if (apiKeyController.text.isNotEmpty) body['api_key'] = apiKeyController.text;
                        if (apiSecretController.text.isNotEmpty) body['api_secret'] = apiSecretController.text;
                        await _api.updateCarrierConfig(id, body);
                        if (mounted) Navigator.pop(ctx);
                        _loadAll();
                      } catch (e) {
                        setDialogState(() => isLoading = false);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed: $e'), backgroundColor: MerchantColors.error));
                        }
                      }
                    },
              style: FilledButton.styleFrom(backgroundColor: MerchantColors.primaryTeal),
              child: isLoading ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDeleteCarrier(Map<String, dynamic> config) {
    final id = config['id'] as int;
    final name = config['carrier_name'] as String? ?? 'this carrier';
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove Carrier'),
        content: Text('Are you sure you want to remove $name? Remove or update linked shipping options first if this carrier is still in use.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await _api.deleteCarrierConfig(id);
                _loadAll();
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed: $e'), backgroundColor: MerchantColors.error));
                }
              }
            },
            style: FilledButton.styleFrom(backgroundColor: MerchantColors.error),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
  }

  void _showAddOptionDialog({String? initialType, int? initialCarrierConfigId, String? initialName}) =>
      _showOptionDialog(null, initialType: initialType, initialCarrierConfigId: initialCarrierConfigId, initialName: initialName);
  void _showEditOptionDialog(Map<String, dynamic> option) => _showOptionDialog(option);

  void _showOptionDialog(Map<String, dynamic>? existing, {String? initialType, int? initialCarrierConfigId, String? initialName}) {
    final isEdit = existing != null;
    final nameController = TextEditingController(text: existing?['name'] as String? ?? initialName ?? '');
    final priceController = TextEditingController(text: existing?['price']?.toString() ?? '');
    final minDaysController = TextEditingController(text: existing?['estimated_days_min']?.toString() ?? '');
    final maxDaysController = TextEditingController(text: existing?['estimated_days_max']?.toString() ?? '');
    final thresholdController = TextEditingController(text: existing?['free_shipping_threshold']?.toString() ?? '');
    String type = existing?['type'] as String? ?? initialType ?? 'flat_rate';
    int? selectedCarrierConfigId = (existing?['carrier_config_id'] as num?)?.toInt() ?? initialCarrierConfigId;
    bool isLoading = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(isEdit ? 'Edit Shipping Option' : 'Add Shipping Option'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: type,
                  decoration: const InputDecoration(labelText: 'Type'),
                  items: const [
                    DropdownMenuItem(value: 'flat_rate', child: Text('Flat Rate')),
                    DropdownMenuItem(value: 'pickup', child: Text('Pickup')),
                    DropdownMenuItem(value: 'carrier', child: Text('Carrier-linked')),
                    DropdownMenuItem(value: 'own_shipping', child: Text('Own Shipping')),
                  ],
                  onChanged: (v) => setDialogState(() {
                    type = v!;
                    if (type != 'carrier') {
                      selectedCarrierConfigId = null;
                    }
                  }),
                ),
                const SizedBox(height: 12),
                TextField(controller: nameController, decoration: const InputDecoration(labelText: 'Name', hintText: 'e.g. Standard Shipping')),
                if (type == 'carrier') ...[
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    initialValue: selectedCarrierConfigId,
                    decoration: const InputDecoration(labelText: 'Carrier Configuration'),
                    items: _carrierConfigs
                        .map(
                          (config) => DropdownMenuItem<int>(
                            value: config['id'] as int,
                            child: Text(config['carrier_name'] as String? ?? config['carrier_code'] as String? ?? 'Carrier'),
                          ),
                        )
                        .toList(),
                    onChanged: (value) => setDialogState(() => selectedCarrierConfigId = value),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'This creates the checkout method customers will select. Connecting a platform alone is not enough.',
                    style: TextStyle(fontSize: 12, color: Theme.of(context).brightness == Brightness.dark ? Colors.white60 : MerchantColors.lightTextSecondary),
                  ),
                ],
                if (type != 'pickup' && type != 'carrier') ...[
                  const SizedBox(height: 12),
                  TextField(controller: priceController, decoration: InputDecoration(labelText: 'Price', prefixText: '$_currencySymbol '), keyboardType: TextInputType.number),
                  const SizedBox(height: 12),
                  TextField(controller: thresholdController, decoration: InputDecoration(labelText: 'Free shipping threshold (optional)', prefixText: '$_currencySymbol '), keyboardType: TextInputType.number),
                ],
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: TextField(controller: minDaysController, decoration: const InputDecoration(labelText: 'Min days'), keyboardType: TextInputType.number)),
                    const SizedBox(width: 12),
                    Expanded(child: TextField(controller: maxDaysController, decoration: const InputDecoration(labelText: 'Max days'), keyboardType: TextInputType.number)),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            FilledButton(
              onPressed: isLoading
                  ? null
                  : () async {
                      if (nameController.text.isEmpty) return;
                      if (type == 'carrier' && selectedCarrierConfigId == null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: const Text('Select a connected carrier platform first'), backgroundColor: MerchantColors.error),
                        );
                        return;
                      }
                      setDialogState(() => isLoading = true);
                      try {
                        final body = <String, dynamic>{
                          'name': nameController.text,
                          'type': type,
                          if (type == 'carrier' && selectedCarrierConfigId != null) 'carrier_config_id': selectedCarrierConfigId,
                          if (priceController.text.isNotEmpty) 'price': double.tryParse(priceController.text) ?? 0,
                          if (minDaysController.text.isNotEmpty) 'estimated_days_min': int.tryParse(minDaysController.text),
                          if (maxDaysController.text.isNotEmpty) 'estimated_days_max': int.tryParse(maxDaysController.text),
                          if (thresholdController.text.isNotEmpty) 'free_shipping_threshold': double.tryParse(thresholdController.text),
                        };
                        if (isEdit) {
                          await _api.updateShippingOption(existing['id'] as int, body);
                        } else {
                          await _api.createShippingOption(body);
                        }
                        if (mounted) Navigator.pop(ctx);
                        _loadAll();
                      } catch (e) {
                        setDialogState(() => isLoading = false);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed: $e'), backgroundColor: MerchantColors.error));
                        }
                      }
                    },
              style: FilledButton.styleFrom(backgroundColor: MerchantColors.primaryTeal),
              child: isLoading ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : Text(isEdit ? 'Save' : 'Add'),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDeleteOption(Map<String, dynamic> option) {
    final id = option['id'] as int;
    final name = option['name'] as String? ?? 'this option';
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Shipping Option'),
        content: Text('Are you sure you want to delete "$name"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await _api.deleteShippingOption(id);
                _loadAll();
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed: $e'), backgroundColor: MerchantColors.error));
                }
              }
            },
            style: FilledButton.styleFrom(backgroundColor: MerchantColors.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  Future<void> _toggleOption(dynamic id, bool active) async {
    try {
      await _api.updateShippingOption(id as int, {'is_active': active});
      _loadAll();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed: $e'), backgroundColor: MerchantColors.error));
      }
    }
  }

  Future<void> _openPickupAddresses() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const PickupAddressesScreen()),
    );
    if (mounted) {
      _loadAll();
    }
  }

  Future<void> _showDefaultParcelDialog() async {
    Map<String, dynamic> existing = {};
    try {
      existing = await _api.fetchDefaultParcel();
    } catch (_) {}

    final lengthController = TextEditingController(text: existing['length']?.toString() ?? '');
    final widthController = TextEditingController(text: existing['width']?.toString() ?? '');
    final heightController = TextEditingController(text: existing['height']?.toString() ?? '');
    final weightController = TextEditingController(text: existing['weight']?.toString() ?? '');
    String dimensionUnit = existing['dimension_unit'] as String? ?? 'cm';
    String weightUnit = existing['weight_unit'] as String? ?? 'kg';
    bool isLoading = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Default Parcel'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(child: TextField(controller: lengthController, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Length'))),
                    const SizedBox(width: 12),
                    Expanded(child: TextField(controller: widthController, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Width'))),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: TextField(controller: heightController, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Height'))),
                    const SizedBox(width: 12),
                    Expanded(child: TextField(controller: weightController, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Weight'))),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: dimensionUnit,
                        decoration: const InputDecoration(labelText: 'Dimension Unit'),
                        items: const [
                          DropdownMenuItem(value: 'cm', child: Text('cm')),
                          DropdownMenuItem(value: 'in', child: Text('in')),
                        ],
                        onChanged: (value) => setDialogState(() => dimensionUnit = value ?? 'cm'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: weightUnit,
                        decoration: const InputDecoration(labelText: 'Weight Unit'),
                        items: const [
                          DropdownMenuItem(value: 'kg', child: Text('kg')),
                          DropdownMenuItem(value: 'lb', child: Text('lb')),
                        ],
                        onChanged: (value) => setDialogState(() => weightUnit = value ?? 'kg'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            FilledButton(
              onPressed: isLoading
                  ? null
                  : () async {
                      setDialogState(() => isLoading = true);
                      try {
                        await _api.saveDefaultParcel({
                          'length': double.tryParse(lengthController.text) ?? 0,
                          'width': double.tryParse(widthController.text) ?? 0,
                          'height': double.tryParse(heightController.text) ?? 0,
                          'weight': double.tryParse(weightController.text) ?? 0,
                          'dimension_unit': dimensionUnit,
                          'weight_unit': weightUnit,
                        });
                        if (mounted) Navigator.pop(ctx);
                        _loadAll();
                      } catch (e) {
                        setDialogState(() => isLoading = false);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed: $e'), backgroundColor: MerchantColors.error));
                        }
                      }
                    },
              style: FilledButton.styleFrom(backgroundColor: MerchantColors.primaryTeal),
              child: isLoading ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }
}
