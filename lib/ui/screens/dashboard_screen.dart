import 'package:flutter/material.dart';

import '../../services/currency_formatter.dart';
import '../../services/localization_service.dart';
import '../../services/merchant_api.dart';
import '../../services/merchant_auth_service.dart';
import '../../theme/merchant_theme.dart';

class MerchantDashboardScreen extends StatefulWidget {
  const MerchantDashboardScreen({
    super.key,
    this.onViewAllOrders,
    this.onViewOrdersByStatus,
  });

  final VoidCallback? onViewAllOrders;
  final void Function(String status)? onViewOrdersByStatus;

  @override
  State<MerchantDashboardScreen> createState() =>
      _MerchantDashboardScreenState();
}

class _MerchantDashboardScreenState extends State<MerchantDashboardScreen> {
  final _api = MerchantApi.instance;
  final _authService = MerchantAuthService();

  bool _isLoading = true;
  String? _error;

  int _productCount = 0;
  int _orderCount = 0;
  int _pendingOrders = 0;
  double _revenue = 0;
  double _balance = 0;
  String _merchantCurrency = 'USD';
  List<Map<String, dynamic>> _recentOrders = [];
  Map<String, dynamic> _ordersByStatus = {};
  int? _expandedOrderId;

  @override
  void initState() {
    super.initState();
    _loadDashboard();
  }

  Future<void> _loadDashboard() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    // Check session is available before API calls
    // This handles timing issues after password change where the widget mounts
    // before the session is fully synchronized
    if (!_authService.isAuthenticated || _authService.merchantId == null) {
      // Wait briefly for session to be ready
      await Future.delayed(const Duration(milliseconds: 100));

      // Recheck after delay - if still not ready, show error
      if (!_authService.isAuthenticated || _authService.merchantId == null) {
        if (mounted) {
          setState(() {
            _error = 'Session not ready. Please refresh or sign in again.';
            _isLoading = false;
          });
        }
        return;
      }
    }

    try {
      final data = await _api.fetchDashboardOverview();

      // Check if widget is still mounted before updating state
      if (!mounted) return;

      // API returns stats nested under 'stats' key
      final stats = data['stats'] as Map<String, dynamic>? ?? {};

      setState(() {
        _productCount =
            _toInt(stats['total_products']) ??
            _toInt(stats['active_products']) ??
            0;
        _orderCount = _toInt(stats['total_orders']) ?? 0;
        _pendingOrders = _toInt(stats['pending_orders']) ?? 0;
        _revenue = _toDouble(stats['total_revenue']) ?? 0;
        _balance =
            _toDouble(stats['balance']) ??
            _toDouble(stats['total_revenue']) ??
            0;
        _merchantCurrency = data['merchant_currency']?.toString() ?? 'USD';
        _recentOrders =
            (data['recent_orders'] as List<dynamic>?)
                ?.whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList() ??
            [];
        _ordersByStatus = data['orders_by_status'] is Map
            ? Map<String, dynamic>.from(data['orders_by_status'] as Map)
            : {};
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('[Dashboard] Error: $e');
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      children: [
        // Full-width welcome header (like Settings)
        ValueListenableBuilder<MerchantSession?>(
          valueListenable: _authService.sessionNotifier,
          builder: (context, session, _) {
            final currentSession = session ?? _authService.currentSession;

            final bool isMobile = MediaQuery.of(context).size.width < 600;

            return Container(
              padding: EdgeInsets.all(isMobile ? 16 : 24),
              decoration: BoxDecoration(
                gradient: MerchantTheme.primaryGradient,
              ),
              child: isMobile
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white, width: 3),
                              ),
                              child: CircleAvatar(
                                radius: 24,
                                backgroundColor: Colors.white24,
                                backgroundImage: currentSession?.logoUrl != null
                                    ? NetworkImage(currentSession!.logoUrl!)
                                    : null,
                                child: currentSession?.logoUrl == null
                                    ? Text(
                                        (currentSession?.name ?? 'M')
                                            .substring(0, 1)
                                            .toUpperCase(),
                                        style: const TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white,
                                        ),
                                      )
                                    : null,
                              ),
                            ),
                            const Spacer(),
                            if (_isLoading)
                              const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          '${context.tr('welcome_back')}, ${currentSession?.name ?? 'Merchant'}!',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          context.tr('manage_products_sales'),
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.8),
                            fontSize: 13,
                          ),
                        ),
                      ],
                    )
                  : Row(
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 3),
                          ),
                          child: CircleAvatar(
                            radius: 32,
                            backgroundColor: Colors.white24,
                            backgroundImage: currentSession?.logoUrl != null
                                ? NetworkImage(currentSession!.logoUrl!)
                                : null,
                            child: currentSession?.logoUrl == null
                                ? Text(
                                    (currentSession?.name ?? 'M')
                                        .substring(0, 1)
                                        .toUpperCase(),
                                    style: const TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  )
                                : null,
                          ),
                        ),
                        const SizedBox(width: 20),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${context.tr('welcome_back')}, ${currentSession?.name ?? 'Merchant'}!',
                                style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                context.tr('manage_products_sales'),
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.8),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (_isLoading)
                          const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          ),
                      ],
                    ),
            );
          },
        ),

        // Scrollable content below
        Expanded(
          child: RefreshIndicator(
            onRefresh: _loadDashboard,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Error message
                  if (_error != null)
                    Container(
                      padding: const EdgeInsets.all(16),
                      margin: const EdgeInsets.only(bottom: 24),
                      decoration: BoxDecoration(
                        color: MerchantColors.error.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: MerchantColors.error.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.error_outline,
                            color: MerchantColors.error,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              _error!,
                              style: const TextStyle(
                                color: MerchantColors.error,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: _loadDashboard,
                            child: Text(context.tr('retry')),
                          ),
                        ],
                      ),
                    ),

                  // Stats cards
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final cardWidth = constraints.maxWidth > 900
                          ? (constraints.maxWidth - 64) / 5
                          : constraints.maxWidth > 600
                          ? (constraints.maxWidth - 32) / 3
                          : constraints.maxWidth > 280
                          ? (constraints.maxWidth - 16) / 2
                          : constraints.maxWidth;
                      return Wrap(
                        spacing: 16,
                        runSpacing: 16,
                        children: [
                          _StatCard(
                            icon: Icons.inventory_2,
                            labelKey: 'products',
                            value: _productCount.toString(),
                            color: MerchantColors.primaryTeal,
                            isDark: isDark,
                            width: cardWidth,
                          ),
                          _StatCard(
                            icon: Icons.shopping_cart,
                            labelKey: 'total_orders',
                            value: _orderCount.toString(),
                            color: MerchantColors.info,
                            isDark: isDark,
                            width: cardWidth,
                          ),
                          _StatCard(
                            icon: Icons.attach_money,
                            labelKey: 'revenue',
                            value:
                                '${_currencySymbol()}${_revenue.toStringAsFixed(2)}',
                            color: MerchantColors.accentOrange,
                            isDark: isDark,
                            width: cardWidth,
                          ),
                          _StatCard(
                            icon: Icons.pending_actions,
                            labelKey: 'pending',
                            value: _pendingOrders.toString(),
                            color: MerchantColors.warning,
                            isDark: isDark,
                            width: cardWidth,
                          ),
                          _StatCard(
                            icon: Icons.account_balance_wallet,
                            labelKey: 'balance',
                            value:
                                '${_currencySymbol()}${_balance.toStringAsFixed(2)}',
                            color: MerchantColors.success,
                            isDark: isDark,
                            width: cardWidth,
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 32),

                  // Order Management Section
                  Text(
                    context.tr('order_management'),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: isDark
                          ? Colors.white
                          : MerchantColors.lightTextPrimary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      _MiniStatCard(
                        labelKey: 'pending_status',
                        value: (_ordersByStatus['pending']?.toString() ?? '0'),
                        color: Colors.grey,
                        isDark: isDark,
                        onTap: () =>
                            widget.onViewOrdersByStatus?.call('pending'),
                      ),
                      _MiniStatCard(
                        labelKey: 'confirmed',
                        value:
                            (_ordersByStatus['confirmed']?.toString() ?? '0'),
                        color: MerchantColors.primaryTeal,
                        isDark: isDark,
                        onTap: () =>
                            widget.onViewOrdersByStatus?.call('confirmed'),
                      ),
                      _MiniStatCard(
                        labelKey: 'processing',
                        value:
                            (_ordersByStatus['processing']?.toString() ?? '0'),
                        color: MerchantColors.warning,
                        isDark: isDark,
                        onTap: () =>
                            widget.onViewOrdersByStatus?.call('processing'),
                      ),
                      _MiniStatCard(
                        labelKey: 'dispatched',
                        value:
                            (_ordersByStatus['dispatched']?.toString() ?? '0'),
                        color: MerchantColors.info,
                        isDark: isDark,
                        onTap: () =>
                            widget.onViewOrdersByStatus?.call('dispatched'),
                      ),
                      _MiniStatCard(
                        labelKey: 'delivered',
                        value:
                            (_ordersByStatus['delivered']?.toString() ?? '0'),
                        color: MerchantColors.success,
                        isDark: isDark,
                        onTap: () =>
                            widget.onViewOrdersByStatus?.call('delivered'),
                      ),
                      _MiniStatCard(
                        labelKey: 'cancelled',
                        value:
                            (_ordersByStatus['cancelled']?.toString() ?? '0'),
                        color: MerchantColors.error,
                        isDark: isDark,
                        onTap: () =>
                            widget.onViewOrdersByStatus?.call('cancelled'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),

                  // Recent orders section
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        context.tr('recent_orders'),
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: isDark
                              ? Colors.white
                              : MerchantColors.lightTextPrimary,
                        ),
                      ),
                      TextButton.icon(
                        onPressed: widget.onViewAllOrders,
                        icon: const Icon(Icons.arrow_forward, size: 18),
                        label: Text(context.tr('view_all')),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  if (_recentOrders.isEmpty && !_isLoading)
                    Container(
                      padding: const EdgeInsets.all(48),
                      alignment: Alignment.center,
                      child: Column(
                        children: [
                          Icon(
                            Icons.inbox_outlined,
                            size: 64,
                            color: isDark ? Colors.white24 : Colors.black12,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            context.tr('no_orders_yet'),
                            style: TextStyle(
                              color: isDark
                                  ? Colors.white54
                                  : MerchantColors.lightTextSecondary,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    ...List.generate(
                      _recentOrders.length,
                      (index) => _buildOrderCard(_recentOrders[index], isDark),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  static int? _toInt(dynamic v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v);
    return null;
  }

  static double? _toDouble(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.toDouble();
    if (v is String) return double.tryParse(v);
    return null;
  }

  int? _safeInt(dynamic value) => _toInt(value);

  Widget _buildOrderCard(Map<String, dynamic> order, bool isDark) {
    final orderId = _safeInt(order['id']);
    final isExpanded = _expandedOrderId == orderId;
    final status = order['state']?.toString() ?? 'pending';
    final statusColor = _getStatusColor(status);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isDark
            ? MerchantColors.primaryTeal.withOpacity(0.08)
            : MerchantColors.primaryTeal.withOpacity(0.06),
        borderRadius: BorderRadius.circular(16),
        boxShadow: isExpanded
            ? [
                BoxShadow(
                  color: MerchantColors.primaryTeal.withOpacity(0.15),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: Column(
        children: [
          // Main row - clickable to expand
          InkWell(
            onTap: () =>
                setState(() => _expandedOrderId = isExpanded ? null : orderId),
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(
                    isExpanded ? Icons.expand_less : Icons.expand_more,
                    color: isDark
                        ? Colors.white54
                        : MerchantColors.lightTextSecondary,
                  ),
                  const SizedBox(width: 12),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.shopping_bag,
                      color: statusColor,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          order['order_number']?.toString() ??
                              context.tr('orders'),
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _getProductSummary(order),
                          style: TextStyle(
                            fontSize: 13,
                            color: isDark
                                ? Colors.white54
                                : MerchantColors.lightTextSecondary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${_currencySymbol()}${(_toDouble(order['merchant_amount']) ?? _toDouble(order['total']) ?? 0).toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          _getLocalizedStatus(status).toUpperCase(),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: statusColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    Icons.chevron_right,
                    color: isDark ? Colors.white38 : Colors.black38,
                  ),
                ],
              ),
            ),
          ),
          // Expanded details with action buttons
          if (isExpanded) _buildExpandedOrderDetails(order, isDark, status),
        ],
      ),
    );
  }

  Color _getStatusColor(String status) {
    return switch (status) {
      'delivered' => MerchantColors.success,
      'dispatched' => MerchantColors.info,
      'processing' => MerchantColors.warning,
      'confirmed' => MerchantColors.primaryTeal,
      'cancelled' => MerchantColors.error,
      _ => Colors.grey,
    };
  }

  String _getLocalizedStatus(String status) {
    return switch (status) {
      'pending' => context.tr('pending_status'),
      'confirmed' => context.tr('confirmed'),
      'processing' => context.tr('processing'),
      'dispatched' => context.tr('dispatched'),
      'delivered' => context.tr('delivered'),
      'cancelled' => context.tr('cancelled'),
      _ => status,
    };
  }

  String _currencySymbol() => CurrencyFormatter.symbol(_merchantCurrency);

  String _getProductSummary(Map<String, dynamic> order) {
    // Try to get from items array first
    final items = order['items'] as List<dynamic>?;
    if (items != null && items.isNotEmpty) {
      final firstItem = items[0] as Map<String, dynamic>;
      final name = firstItem['name']?.toString() ?? 'Product';
      final qty = _safeInt(firstItem['quantity']) ?? 1;
      if (items.length > 1) {
        return '$name x$qty (+${items.length - 1} more)';
      }
      return '$name x$qty';
    }
    // Fallback to product field
    final product =
        order['product']?.toString() ?? order['product_name']?.toString();
    final quantity = _safeInt(order['quantity']) ?? 1;
    if (product != null) {
      return '$product x$quantity';
    }
    return '${context.tr('products')} x$quantity';
  }

  /// Extract customer name from order data
  String _extractCustomerName(Map<String, dynamic> order) {
    final shipping = order['shipping'] as Map<String, dynamic>?;
    if (shipping != null && shipping['name'] != null)
      return shipping['name'].toString();
    final customer = order['customer'];
    if (customer is Map) return customer['name']?.toString() ?? 'N/A';
    return 'N/A';
  }

  /// Extract customer phone from order data
  String _extractCustomerPhone(Map<String, dynamic> order) {
    final shipping = order['shipping'] as Map<String, dynamic>?;
    if (shipping != null && shipping['phone'] != null)
      return shipping['phone'].toString();
    final customer = order['customer'];
    if (customer is Map && customer['phone'] != null)
      return customer['phone'].toString();
    return 'N/A';
  }

  /// Extract address from order data
  String _extractAddress(Map<String, dynamic> order) {
    final shipping = order['shipping'] as Map<String, dynamic>?;
    if (shipping != null && shipping['address'] != null)
      return shipping['address'].toString();
    return 'N/A';
  }

  Future<void> _updateOrderStatus(
    Map<String, dynamic> order,
    String newStatus,
  ) async {
    try {
      await _api.updateOrderStatus(order['id'].toString(), newStatus);
      _loadDashboard();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.tr('order_updated')),
            backgroundColor: MerchantColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${context.tr('error')}: $e'),
            backgroundColor: MerchantColors.error,
          ),
        );
      }
    }
  }

  void _showDispatchDialog(Map<String, dynamic> order) {
    final carrierController = TextEditingController();
    final trackingController = TextEditingController();
    final trackingUrlController = TextEditingController();
    final notesController = TextEditingController();
    bool isLoading = false;
    bool isLoadingCarriers = true;
    List<String> carrierNames = [];

    _api
        .fetchDispatchCarriers()
        .then((carriers) {
          carrierNames = carriers
              .map((c) => c['name']?.toString() ?? c['code']?.toString() ?? '')
              .where((n) => n.isNotEmpty)
              .toList();
          isLoadingCarriers = false;
        })
        .catchError((_) {
          isLoadingCarriers = false;
        });

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          if (isLoadingCarriers) {
            Future.delayed(const Duration(milliseconds: 300), () {
              if (ctx.mounted) setDialogState(() {});
            });
          }
          return AlertDialog(
            title: Row(
              children: [
                const Icon(Icons.local_shipping, color: MerchantColors.info),
                const SizedBox(width: 8),
                Text(context.tr('dispatch')),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Order #${order['order_number'] ?? order['id']}',
                    style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                  ),
                  const SizedBox(height: 16),
                  if (isLoadingCarriers)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                          SizedBox(width: 12),
                          Text(
                            'Loading carriers...',
                            style: TextStyle(fontSize: 13),
                          ),
                        ],
                      ),
                    )
                  else
                    Autocomplete<String>(
                      optionsBuilder: (v) {
                        if (carrierNames.isEmpty)
                          return const Iterable<String>.empty();
                        if (v.text.isEmpty) return carrierNames;
                        return carrierNames.where(
                          (c) => c.toLowerCase().contains(v.text.toLowerCase()),
                        );
                      },
                      onSelected: (s) => carrierController.text = s,
                      fieldViewBuilder:
                          (context, controller, focusNode, onSubmitted) {
                            carrierController.text = controller.text;
                            return TextField(
                              controller: controller,
                              focusNode: focusNode,
                              decoration: InputDecoration(
                                labelText: 'Carrier *',
                                hintText: carrierNames.isEmpty
                                    ? 'Enter carrier name'
                                    : 'Select from your carriers',
                                prefixIcon: const Icon(
                                  Icons.business,
                                  size: 20,
                                ),
                                helperText: carrierNames.isEmpty
                                    ? 'No carriers configured. Go to Settings > Shipping.'
                                    : null,
                                helperStyle: TextStyle(
                                  color: MerchantColors.warning,
                                  fontSize: 11,
                                ),
                              ),
                              onChanged: (v) => carrierController.text = v,
                            );
                          },
                    ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: trackingController,
                    decoration: const InputDecoration(
                      labelText: 'Tracking Number *',
                      prefixIcon: Icon(Icons.qr_code, size: 20),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: trackingUrlController,
                    decoration: const InputDecoration(
                      labelText: 'Tracking URL (optional)',
                      prefixIcon: Icon(Icons.link, size: 20),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: notesController,
                    decoration: const InputDecoration(
                      labelText: 'Notes (optional)',
                      prefixIcon: Icon(Icons.notes, size: 20),
                    ),
                    maxLines: 2,
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              FilledButton.icon(
                onPressed: isLoading
                    ? null
                    : () async {
                        final carrier = carrierController.text.trim();
                        final tracking = trackingController.text.trim();
                        if (carrier.isEmpty || tracking.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Carrier and tracking number are required',
                              ),
                              backgroundColor: MerchantColors.error,
                            ),
                          );
                          return;
                        }
                        setDialogState(() => isLoading = true);
                        try {
                          await _api.dispatchOrder(
                            _safeInt(order['id']) ?? 0,
                            carrier: carrier,
                            trackingNumber: tracking,
                            trackingUrl:
                                trackingUrlController.text.trim().isNotEmpty
                                ? trackingUrlController.text.trim()
                                : null,
                            notes: notesController.text.trim().isNotEmpty
                                ? notesController.text.trim()
                                : null,
                          );
                          if (mounted) Navigator.pop(ctx);
                          _loadDashboard();
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Order dispatched with tracking info',
                                ),
                                backgroundColor: MerchantColors.success,
                              ),
                            );
                          }
                        } catch (e) {
                          setDialogState(() => isLoading = false);
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Failed: $e'),
                                backgroundColor: MerchantColors.error,
                              ),
                            );
                          }
                        }
                      },
                icon: isLoading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.local_shipping, size: 18),
                label: Text(context.tr('dispatch')),
                style: FilledButton.styleFrom(
                  backgroundColor: MerchantColors.info,
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildExpandedOrderDetails(
    Map<String, dynamic> order,
    bool isDark,
    String status,
  ) {
    final items = order['items'] as List<dynamic>? ?? [];
    final bool isMobile = MediaQuery.of(context).size.width < 600;

    return Container(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 0,
      ).copyWith(bottom: 16),
      decoration: BoxDecoration(
        color: isDark
            ? MerchantColors.primaryTeal.withOpacity(0.06)
            : MerchantColors.primaryTeal.withOpacity(0.04),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Customer & Shipping Info
          isMobile
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.tr('customer_info'),
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: isDark
                                ? Colors.white
                                : MerchantColors.lightTextPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        _infoRow(
                          Icons.person,
                          context.tr('name'),
                          _extractCustomerName(order),
                          isDark,
                        ),
                        _infoRow(
                          Icons.phone,
                          context.tr('phone'),
                          _extractCustomerPhone(order),
                          isDark,
                        ),
                        _infoRow(
                          Icons.location_on,
                          context.tr('address'),
                          _extractAddress(order),
                          isDark,
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.tr('order_items'),
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: isDark
                                ? Colors.white
                                : MerchantColors.lightTextPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        if (items.isNotEmpty)
                          ...items.map((item) {
                            final unitPrice = (item['unit_price'] is num)
                                ? (item['unit_price'] as num).toDouble()
                                : double.tryParse(
                                        item['unit_price']?.toString() ?? '0',
                                      ) ??
                                      0;
                            final qty = _safeInt(item['quantity']) ?? 1;
                            return _infoRow(
                              Icons.shopping_cart,
                              '${item['name']?.toString() ?? 'Item'} x$qty',
                              '${_currencySymbol()}${(unitPrice * qty).toStringAsFixed(2)}',
                              isDark,
                            );
                          })
                        else
                          _infoRow(
                            Icons.shopping_cart,
                            order['product']?.toString() ?? 'Product',
                            '${_currencySymbol()}${order['total']}',
                            isDark,
                          ),
                      ],
                    ),
                  ],
                )
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.tr('customer_info'),
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: isDark
                                  ? Colors.white
                                  : MerchantColors.lightTextPrimary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          _infoRow(
                            Icons.person,
                            context.tr('name'),
                            _extractCustomerName(order),
                            isDark,
                          ),
                          _infoRow(
                            Icons.phone,
                            context.tr('phone'),
                            _extractCustomerPhone(order),
                            isDark,
                          ),
                          _infoRow(
                            Icons.location_on,
                            context.tr('address'),
                            _extractAddress(order),
                            isDark,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 24),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.tr('order_items'),
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: isDark
                                  ? Colors.white
                                  : MerchantColors.lightTextPrimary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          if (items.isNotEmpty)
                            ...items.map((item) {
                              final unitPrice = (item['unit_price'] is num)
                                  ? (item['unit_price'] as num).toDouble()
                                  : double.tryParse(
                                          item['unit_price']?.toString() ?? '0',
                                        ) ??
                                        0;
                              final qty = _safeInt(item['quantity']) ?? 1;
                              return _infoRow(
                                Icons.shopping_cart,
                                '${item['name']?.toString() ?? 'Item'} x$qty',
                                '${_currencySymbol()}${(unitPrice * qty).toStringAsFixed(2)}',
                                isDark,
                              );
                            })
                          else
                            _infoRow(
                              Icons.shopping_cart,
                              order['product']?.toString() ?? 'Product',
                              '${_currencySymbol()}${order['total']}',
                              isDark,
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
          const SizedBox(height: 20),
          // Action Buttons - Admin Dashboard Style
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              if (status == 'pending')
                FilledButton.icon(
                  onPressed: () => _updateOrderStatus(order, 'confirmed'),
                  icon: const Icon(Icons.check, size: 18),
                  label: Text(context.tr('confirm_order')),
                  style: FilledButton.styleFrom(
                    backgroundColor: MerchantColors.primaryTeal,
                  ),
                ),
              if (status == 'confirmed')
                FilledButton.icon(
                  onPressed: () => _updateOrderStatus(order, 'processing'),
                  icon: const Icon(Icons.settings, size: 18),
                  label: Text(context.tr('start_processing')),
                  style: FilledButton.styleFrom(
                    backgroundColor: MerchantColors.warning,
                  ),
                ),
              if (status == 'processing')
                FilledButton.icon(
                  onPressed: () => _showDispatchDialog(order),
                  icon: const Icon(Icons.local_shipping, size: 18),
                  label: Text(context.tr('dispatch')),
                  style: FilledButton.styleFrom(
                    backgroundColor: MerchantColors.info,
                  ),
                ),
              if (status == 'dispatched')
                FilledButton.icon(
                  onPressed: () => _updateOrderStatus(order, 'delivered'),
                  icon: const Icon(Icons.done_all, size: 18),
                  label: Text(context.tr('mark_delivered')),
                  style: FilledButton.styleFrom(
                    backgroundColor: MerchantColors.success,
                  ),
                ),
              if (status != 'delivered' && status != 'cancelled')
                OutlinedButton.icon(
                  onPressed: () => _updateOrderStatus(order, 'cancelled'),
                  icon: Icon(
                    Icons.cancel,
                    size: 18,
                    color: MerchantColors.error,
                  ),
                  label: Text(
                    context.tr('cancel'),
                    style: TextStyle(color: MerchantColors.error),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: MerchantColors.error),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value, bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Icon(
            icon,
            size: 14,
            color: isDark ? Colors.white54 : MerchantColors.lightTextSecondary,
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 80,
            child: Text(
              label,
              style: TextStyle(
                color: isDark
                    ? Colors.white54
                    : MerchantColors.lightTextSecondary,
                fontSize: 12,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                color: isDark ? Colors.white : MerchantColors.lightTextPrimary,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.labelKey,
    required this.value,
    required this.color,
    required this.isDark,
    required this.width,
  });

  final IconData icon;
  final String labelKey;
  final String value;
  final Color color;
  final bool isDark;
  final double width;

  @override
  Widget build(BuildContext context) {
    final bool isMobile = MediaQuery.of(context).size.width < 600;
    return Container(
      width: width,
      padding: EdgeInsets.all(isMobile ? 12 : 20),
      decoration: BoxDecoration(
        color: isDark
            ? MerchantColors.primaryTeal.withOpacity(0.08)
            : MerchantColors.primaryTeal.withOpacity(0.06),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: EdgeInsets.all(isMobile ? 8 : 10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: isMobile ? 18 : 24),
          ),
          const SizedBox(height: 16),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(
                fontSize: isMobile ? 20 : 24,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : MerchantColors.lightTextPrimary,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            context.tr(labelKey),
            style: TextStyle(
              fontSize: isMobile ? 12 : 14,
              color: isDark
                  ? Colors.white54
                  : MerchantColors.lightTextSecondary,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order, required this.isDark});

  final Map<String, dynamic> order;
  final bool isDark;

  static int? _ti(dynamic v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v);
    return null;
  }

  static double? _td(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.toDouble();
    if (v is String) return double.tryParse(v);
    return null;
  }

  static String _extractCustomerNameStatic(Map<String, dynamic> order) {
    final shipping = order['shipping'];
    if (shipping is Map && shipping['name'] != null)
      return shipping['name'].toString();
    final customer = order['customer'];
    if (customer is Map) return customer['name']?.toString() ?? '';
    return '';
  }

  String _currencySymbol([Map<String, dynamic>? item]) {
    final code = (item?['currency'] ??
            order['currency'] ??
            order['price_currency'] ??
            order['merchant_currency'])
        ?.toString();
    return CurrencyFormatter.symbol(code);
  }

  void _showOrderDetails(BuildContext context) {
    final shippingRaw = order['shipping'];
    final shipping = shippingRaw is Map
        ? Map<String, dynamic>.from(shippingRaw)
        : <String, dynamic>{};
    final items = (order['items'] as List<dynamic>?) ?? [];
    final placedAt = order['placed_at']?.toString();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.receipt_long, color: MerchantColors.primaryTeal),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                order['order_number']?.toString() ?? 'Order Details',
                style: const TextStyle(fontSize: 18),
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: 450,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Customer Info
                _SectionTitle(context.tr('customer_info')),
                _DetailRow(
                  context.tr('name'),
                  shipping['name']?.toString() ?? '-',
                ),
                _DetailRow(
                  context.tr('phone'),
                  shipping['phone']?.toString() ?? '-',
                ),
                const Divider(height: 24),

                // Shipping Address
                _SectionTitle(context.tr('shipping_address')),
                Text(
                  '${shipping['address'] ?? '-'}\n${shipping['city'] ?? ''}, ${shipping['state'] ?? shipping['province'] ?? ''}',
                  style: TextStyle(
                    color: isDark
                        ? Colors.white70
                        : MerchantColors.lightTextSecondary,
                  ),
                ),
                const Divider(height: 24),

                // Order Items
                _SectionTitle('${context.tr('items')} (${items.length})'),
                ...items.map((item) {
                  final itemMap = item is Map
                      ? Map<String, dynamic>.from(item)
                      : <String, dynamic>{};
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            '${_ti(itemMap['quantity']) ?? 1}x ${itemMap['name']?.toString() ?? 'Product'}',
                            style: TextStyle(
                              color: isDark
                                  ? Colors.white70
                                  : MerchantColors.lightTextSecondary,
                            ),
                          ),
                        ),
                        Text(
                          '${_currencySymbol(itemMap)}${(_td(itemMap['unit_price']) ?? 0).toStringAsFixed(2)}',
                          style: const TextStyle(fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  );
                }),
                const Divider(height: 24),

                // Total & Date
                _DetailRow(
                  context.tr('total_amount'),
                  '${_currencySymbol()}${(_td(order['total']) ?? 0).toStringAsFixed(2)}',
                  bold: true,
                ),
                if (placedAt != null)
                  _DetailRow(context.tr('placed_at'), _formatDate(placedAt)),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(context.tr('close')),
          ),
        ],
      ),
    );
  }

  String _formatDate(String isoDate) {
    try {
      final dt = DateTime.parse(isoDate);
      return '${dt.day}/${dt.month}/${dt.year} ${dt.hour}:${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return isoDate;
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = order['state']?.toString() ?? 'pending';
    final statusColor = switch (status) {
      'delivered' => MerchantColors.success,
      'dispatched' => MerchantColors.info,
      'processing' => MerchantColors.warning,
      'confirmed' => MerchantColors.primaryTeal,
      _ => Colors.grey,
    };

    // Get localized status
    final statusKey = switch (status) {
      'delivered' => 'delivered',
      'dispatched' => 'dispatched',
      'processing' => 'processing',
      'confirmed' => 'confirmed',
      'cancelled' => 'cancelled',
      _ => 'pending_status',
    };

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _showOrderDetails(context),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDark ? MerchantColors.darkCard : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isDark ? Colors.white10 : MerchantColors.lightBorder,
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.shopping_bag, color: statusColor, size: 20),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      order['order_number']?.toString() ?? context.tr('orders'),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _extractCustomerNameStatic(order),
                      style: TextStyle(
                        fontSize: 13,
                        color: isDark
                            ? Colors.white54
                            : MerchantColors.lightTextSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${_currencySymbol()}${(_td(order['total']) ?? _td(order['total_amount']) ?? 0).toStringAsFixed(2)}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      context.tr(statusKey).toUpperCase(),
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: statusColor,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.chevron_right,
                color: isDark ? Colors.white38 : Colors.black26,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);
  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow(this.label, this.value, {this.bold = false});
  final String label;
  final String value;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: isDark
                  ? Colors.white54
                  : MerchantColors.lightTextSecondary,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontWeight: bold ? FontWeight.w600 : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniStatCard extends StatelessWidget {
  const _MiniStatCard({
    required this.labelKey,
    required this.value,
    required this.color,
    required this.isDark,
    this.onTap,
  });

  final String labelKey;
  final String value;
  final Color color;
  final bool isDark;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                color.withOpacity(isDark ? 0.15 : 0.12),
                color.withOpacity(isDark ? 0.08 : 0.06),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                value,
                style: TextStyle(fontWeight: FontWeight.bold, color: color),
              ),
              const SizedBox(width: 8),
              Text(
                context.tr(labelKey),
                style: TextStyle(
                  fontSize: 13,
                  color: isDark
                      ? Colors.white70
                      : MerchantColors.lightTextSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
