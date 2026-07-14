import 'package:flutter/material.dart';
import 'package:universal_html/html.dart' as html;

import '../../services/localization_service.dart';
import '../../services/merchant_api.dart';
import '../../theme/merchant_theme.dart';

class MerchantOrdersScreen extends StatefulWidget {
  const MerchantOrdersScreen({
    super.key,
    this.initialStatusFilter,
    this.onFilterCleared,
  });

  final String? initialStatusFilter;
  final VoidCallback? onFilterCleared;

  @override
  State<MerchantOrdersScreen> createState() => _MerchantOrdersScreenState();
}

class _MerchantOrdersScreenState extends State<MerchantOrdersScreen> {
  final _api = MerchantApi.instance;
  
  bool _isLoading = true;
  String? _error;
  List<Map<String, dynamic>> _orders = [];
  late String _statusFilter;
  int? _expandedOrderId;
  Map<String, int> _orderCounts = {};

  @override
  void initState() {
    super.initState();
    _statusFilter = widget.initialStatusFilter ?? 'all';
    _loadOrderCounts();
    _loadOrders();
  }

  Future<void> _loadOrderCounts() async {
    try {
      final data = await _api.fetchDashboardOverview();
      final rawCounts = data['orders_by_status'];
      if (rawCounts is Map) {
        setState(() {
          _orderCounts = Map<String, dynamic>.from(rawCounts)
              .map((k, v) => MapEntry(k, _safeInt(v) ?? 0));
        });
      }
    } catch (e) {
      debugPrint('[Orders] Error loading counts: $e');
    }
  }

  Future<void> _loadOrders() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final orders = await _api.fetchOrders(
        status: _statusFilter != 'all' ? _statusFilter : null,
      );
      setState(() {
        _orders = orders;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  String _getLocalizedStatus(BuildContext context, String status) {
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

  Future<void> _updateOrderStatus(Map<String, dynamic> order, String newStatus) async {
    try {
      await _api.updateOrderStatus(order['id'].toString(), newStatus);
      _loadOrders();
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
          SnackBar(content: Text('${context.tr('error')}: $e'), backgroundColor: MerchantColors.error),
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

    // Fetch merchant's actual carrier configs
    _api.fetchDispatchCarriers().then((carriers) {
      carrierNames = carriers
          .map((c) => c['name']?.toString() ?? c['code']?.toString() ?? '')
          .where((n) => n.isNotEmpty)
          .toList();
      isLoadingCarriers = false;
    }).catchError((_) {
      isLoadingCarriers = false;
    });

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          // Trigger rebuild once carriers are loaded
          if (isLoadingCarriers) {
            Future.delayed(const Duration(milliseconds: 300), () {
              if (ctx.mounted) setDialogState(() {});
            });
          }

          return AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.local_shipping, color: MerchantColors.info),
              SizedBox(width: 8),
              Text('Dispatch Order'),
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
                        SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                        SizedBox(width: 12),
                        Text('Loading carriers...', style: TextStyle(fontSize: 13)),
                      ],
                    ),
                  )
                else
                  Autocomplete<String>(
                    optionsBuilder: (textEditingValue) {
                      if (carrierNames.isEmpty) return const Iterable<String>.empty();
                      if (textEditingValue.text.isEmpty) return carrierNames;
                      return carrierNames.where((c) => c.toLowerCase().contains(textEditingValue.text.toLowerCase()));
                    },
                    onSelected: (selection) => carrierController.text = selection,
                    fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) {
                      carrierController.text = controller.text;
                      return TextField(
                        controller: controller,
                        focusNode: focusNode,
                        decoration: InputDecoration(
                          labelText: 'Carrier *',
                          hintText: carrierNames.isEmpty
                              ? 'Enter carrier name'
                              : 'Select from your carriers',
                          prefixIcon: const Icon(Icons.business, size: 20),
                          helperText: carrierNames.isEmpty
                              ? 'No carriers configured. Go to Settings > Shipping.'
                              : null,
                          helperStyle: TextStyle(color: MerchantColors.warning, fontSize: 11),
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
                    hintText: 'Enter tracking number',
                    prefixIcon: Icon(Icons.qr_code, size: 20),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: trackingUrlController,
                  decoration: const InputDecoration(
                    labelText: 'Tracking URL (optional)',
                    hintText: 'Auto-generated if left empty',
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
                          const SnackBar(content: Text('Carrier and tracking number are required'), backgroundColor: MerchantColors.error),
                        );
                        return;
                      }
                      setDialogState(() => isLoading = true);
                      try {
                        await _api.dispatchOrder(
                          _safeInt(order['id']) ?? 0,
                          carrier: carrier,
                          trackingNumber: tracking,
                          trackingUrl: trackingUrlController.text.trim().isNotEmpty ? trackingUrlController.text.trim() : null,
                          notes: notesController.text.trim().isNotEmpty ? notesController.text.trim() : null,
                        );
                        if (mounted) Navigator.pop(ctx);
                        _loadOrders();
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Order dispatched with tracking info'), backgroundColor: MerchantColors.success),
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
              icon: isLoading
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.local_shipping, size: 18),
              label: const Text('Dispatch'),
              style: FilledButton.styleFrom(backgroundColor: MerchantColors.info),
            ),
          ],
        );
        },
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

  int? _safeInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }

  /// Extract customer name from order data
  String _extractCustomerName(Map<String, dynamic> order) {
    final shipping = order['shipping'] as Map<String, dynamic>?;
    if (shipping != null && shipping['name'] != null) return shipping['name'].toString();
    final customer = order['customer'];
    if (customer is Map) return customer['name']?.toString() ?? 'N/A';
    return 'N/A';
  }

  /// Extract customer phone from order data
  String _extractCustomerPhone(Map<String, dynamic> order) {
    final shipping = order['shipping'] as Map<String, dynamic>?;
    if (shipping != null && shipping['phone'] != null) return shipping['phone'].toString();
    final customer = order['customer'];
    if (customer is Map && customer['phone'] != null) return customer['phone'].toString();
    return 'N/A';
  }

  /// Extract address from order data
  String _extractAddress(Map<String, dynamic> order) {
    final shipping = order['shipping'] as Map<String, dynamic>?;
    if (shipping != null && shipping['address'] != null) return shipping['address'].toString();
    return 'N/A';
  }

  double? _safeDouble(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }

  String _getProductSummary(Map<String, dynamic> order) {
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
    final product = order['product']?.toString() ?? order['product_name']?.toString();
    final quantity = _safeInt(order['quantity']) ?? 1;
    if (product != null) {
      return '$product x$quantity';
    }
    return '${context.tr('products')} x$quantity';
  }

  String _getCurrencySymbol(Map<String, dynamic> order) {
    final currency = (order['merchant_currency']?.toString() ?? order['currency']?.toString() ?? 'USD').toUpperCase();
    return switch (currency) {
      'USD' => '\$',
      'CNY' || 'RMB' => '¥',
      'EUR' => '€',
      'GBP' => '£',
      'AUD' => 'A\$',
      'MYR' => 'RM',
      'JPY' => '¥',
      'KRW' => '₩',
      'SGD' => 'S\$',
      'INR' => '₹',
      _ => '$currency ',
    };
  }

  String _getFormattedTotal(Map<String, dynamic> order) {
    final currency = order['merchant_currency']?.toString() ?? order['currency']?.toString() ?? 'USD';
    final val = _safeDouble(order['merchant_payout_amount'])
        ?? _safeDouble(order['merchant_amount'])
        ?? _safeDouble(order['subtotal_fiat'])
        ?? _safeDouble(order['total']);
    return '$currency ${(val ?? 0).toStringAsFixed(2)}';
  }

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
        boxShadow: isExpanded ? [
          BoxShadow(
            color: MerchantColors.primaryTeal.withOpacity(0.15),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ] : null,
      ),
      child: Column(
        children: [
          // Main row - clickable to expand
          InkWell(
            onTap: () => setState(() => _expandedOrderId = isExpanded ? null : orderId),
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(
                    isExpanded ? Icons.expand_less : Icons.expand_more,
                    color: isDark ? Colors.white54 : MerchantColors.lightTextSecondary,
                  ),
                  const SizedBox(width: 12),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(Icons.shopping_bag, color: statusColor, size: 24),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          order['order_number']?.toString() ?? context.tr('orders'),
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _getProductSummary(order),
                          style: TextStyle(color: isDark ? Colors.white54 : MerchantColors.lightTextSecondary, fontSize: 13),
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
                        _getFormattedTotal(order),
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          _getLocalizedStatus(context, status).toUpperCase(),
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: statusColor),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          // Expanded details
          if (isExpanded) _buildExpandedDetails(order, isDark, status),
        ],
      ),
    );
  }

  Widget _buildExpandedDetails(Map<String, dynamic> order, bool isDark, String status) {
    final items = order['items'] as List<dynamic>? ?? [];
    final trackingNumber = order['tracking_number']?.toString();
    final carrier = order['carrier']?.toString();
    final labelUrl = order['label_url']?.toString();
    final bool isMobile = MediaQuery.of(context).size.width < 600;
    
    return Container(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 0).copyWith(bottom: 16),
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
                            color: isDark ? Colors.white : MerchantColors.lightTextPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        _infoRow(Icons.person, context.tr('name'), _extractCustomerName(order), isDark),
                        _infoRow(Icons.phone, context.tr('phone'), _extractCustomerPhone(order), isDark),
                        _infoRow(Icons.location_on, context.tr('address'), _extractAddress(order), isDark),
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
                            color: isDark ? Colors.white : MerchantColors.lightTextPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        if (items.isNotEmpty)
                          ...items.map((item) {
                            final unitPrice = (item['unit_price'] is num) ? (item['unit_price'] as num).toDouble() : double.tryParse(item['unit_price']?.toString() ?? '0') ?? 0;
                            final qty = _safeInt(item['quantity']) ?? 1;
                            return _infoRow(
                              Icons.shopping_cart,
                              '${item['name']?.toString() ?? 'Item'} x$qty',
                              '${_getCurrencySymbol(order)}${(unitPrice * qty).toStringAsFixed(2)}',
                              isDark,
                            );
                          })
                        else
                          _infoRow(Icons.shopping_cart, order['product']?.toString() ?? 'Product', _getFormattedTotal(order), isDark),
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
                              color: isDark ? Colors.white : MerchantColors.lightTextPrimary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          _infoRow(Icons.person, context.tr('name'), _extractCustomerName(order), isDark),
                          _infoRow(Icons.phone, context.tr('phone'), _extractCustomerPhone(order), isDark),
                          _infoRow(Icons.location_on, context.tr('address'), _extractAddress(order), isDark),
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
                              color: isDark ? Colors.white : MerchantColors.lightTextPrimary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          if (items.isNotEmpty)
                            ...items.map((item) {
                              final unitPrice = (item['unit_price'] is num) ? (item['unit_price'] as num).toDouble() : double.tryParse(item['unit_price']?.toString() ?? '0') ?? 0;
                              final qty = _safeInt(item['quantity']) ?? 1;
                              return _infoRow(
                                Icons.shopping_cart,
                                '${item['name']?.toString() ?? 'Item'} x$qty',
                                '${_getCurrencySymbol(order)}${(unitPrice * qty).toStringAsFixed(2)}',
                                isDark,
                              );
                            })
                          else
                            _infoRow(Icons.shopping_cart, order['product']?.toString() ?? 'Product', _getFormattedTotal(order), isDark),
                        ],
                      ),
                    ),
                  ],
                ),
          
          // Shipping/Tracking Info Section
          if (trackingNumber != null || carrier != null || labelUrl != null) ...[
            const SizedBox(height: 16),
            Divider(color: isDark ? Colors.white10 : Colors.grey.shade300),
            const SizedBox(height: 12),
            Text('Shipping Info', 
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: isDark ? Colors.white : MerchantColors.lightTextPrimary)),
            const SizedBox(height: 8),
            if (carrier != null)
              _infoRow(Icons.local_shipping, 'Carrier', carrier, isDark),
            if (trackingNumber != null)
              _infoRow(Icons.track_changes, 'Tracking #', trackingNumber, isDark),
          ],
          
          // Payout Breakdown
          if (_safeDouble(order['subtotal_fiat']) != null || _safeDouble(order['merchant_payout_amount']) != null) ...[
            const SizedBox(height: 16),
            Divider(color: isDark ? Colors.white10 : Colors.grey.shade300),
            const SizedBox(height: 12),
            Text('Payment Summary', 
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: isDark ? Colors.white : MerchantColors.lightTextPrimary)),
            const SizedBox(height: 8),
            if (_safeDouble(order['subtotal_fiat']) != null)
              _infoRow(Icons.receipt, 'Subtotal', '${_getCurrencySymbol(order)}${_safeDouble(order['subtotal_fiat'])!.toStringAsFixed(2)}', isDark),
            if ((_safeDouble(order['shipping_fee']) ?? 0) > 0)
              _infoRow(Icons.local_shipping, 'Shipping', '${_getCurrencySymbol(order)}${_safeDouble(order['shipping_fee'])!.toStringAsFixed(2)}', isDark),
            if ((_safeDouble(order['kcc_discount_applied']) ?? 0) > 0)
              _infoRow(Icons.discount, 'KCC Discount (platform absorbs)', '-${_getCurrencySymbol(order)}${_safeDouble(order['kcc_discount_applied'])!.toStringAsFixed(2)}', isDark),
            if (_safeDouble(order['merchant_payout_amount']) != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Row(
                  children: [
                    Icon(Icons.account_balance_wallet, size: 16, color: MerchantColors.success),
                    const SizedBox(width: 8),
                    Text('Your Payout', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: isDark ? Colors.white : MerchantColors.lightTextPrimary)),
                    const Spacer(),
                    Text(
                      '${_getCurrencySymbol(order)}${_safeDouble(order['merchant_payout_amount'])!.toStringAsFixed(2)}',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: MerchantColors.success),
                    ),
                  ],
                ),
              ),
          ],
          
          const SizedBox(height: 20),
          // Action Buttons - Admin Dashboard Style
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              // View Shipping Label Button
              if (labelUrl != null && labelUrl.isNotEmpty)
                FilledButton.icon(
                  onPressed: () => _openLabelUrl(labelUrl),
                  icon: const Icon(Icons.print, size: 18),
                  label: const Text('View Shipping Label'),
                  style: FilledButton.styleFrom(backgroundColor: MerchantColors.info),
                ),
              if (status == 'pending')
                FilledButton.icon(
                  onPressed: () => _updateOrderStatus(order, 'confirmed'),
                  icon: const Icon(Icons.check, size: 18),
                  label: Text(context.tr('confirm_order')),
                  style: FilledButton.styleFrom(backgroundColor: MerchantColors.primaryTeal),
                ),
              if (status == 'confirmed')
                FilledButton.icon(
                  onPressed: () => _updateOrderStatus(order, 'processing'),
                  icon: const Icon(Icons.settings, size: 18),
                  label: Text(context.tr('start_processing')),
                  style: FilledButton.styleFrom(backgroundColor: MerchantColors.warning),
                ),
              if (status == 'processing')
                FilledButton.icon(
                  onPressed: () => _showDispatchDialog(order),
                  icon: const Icon(Icons.local_shipping, size: 18),
                  label: Text(context.tr('dispatch')),
                  style: FilledButton.styleFrom(backgroundColor: MerchantColors.info),
                ),
              if (status == 'dispatched')
                FilledButton.icon(
                  onPressed: () => _updateOrderStatus(order, 'delivered'),
                  icon: const Icon(Icons.done_all, size: 18),
                  label: Text(context.tr('mark_delivered')),
                  style: FilledButton.styleFrom(backgroundColor: MerchantColors.success),
                ),
              if (status != 'delivered' && status != 'cancelled')
                OutlinedButton.icon(
                  onPressed: () => _updateOrderStatus(order, 'cancelled'),
                  icon: Icon(Icons.cancel, size: 18, color: MerchantColors.error),
                  label: Text(context.tr('cancel'), style: TextStyle(color: MerchantColors.error)),
                  style: OutlinedButton.styleFrom(side: BorderSide(color: MerchantColors.error)),
                ),
            ],
          ),
        ],
      ),
    );
  }

  void _openLabelUrl(String url) {
    // Open label URL in new tab/window using html.window.open for web
    html.window.open(url, '_blank');
  }

  Widget _infoRow(IconData icon, String label, String value, bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Icon(icon, size: 14, color: isDark ? Colors.white54 : MerchantColors.lightTextSecondary),
          const SizedBox(width: 8),
          SizedBox(
            width: 80,
            child: Text(label, style: TextStyle(color: isDark ? Colors.white54 : MerchantColors.lightTextSecondary, fontSize: 12)),
          ),
          Expanded(
            child: Text(value, style: TextStyle(color: isDark ? Colors.white : MerchantColors.lightTextPrimary, fontSize: 12)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Expanded(
                child: Text(
                  context.tr('orders'),
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : MerchantColors.lightTextPrimary,
                  ),
                ),
              ),
              IconButton(
                onPressed: _loadOrders,
                icon: const Icon(Icons.refresh),
                tooltip: context.tr('refresh'),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Status filter tabs
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _FilterChip(
                  label: context.tr('all_orders'),
                  isSelected: _statusFilter == 'all',
                  onTap: () {
                    setState(() => _statusFilter = 'all');
                    _loadOrders();
                  },
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  label: context.tr('pending_status'),
                  count: _orderCounts['pending'] ?? 0,
                  isSelected: _statusFilter == 'pending',
                  onTap: () {
                    setState(() => _statusFilter = 'pending');
                    _loadOrders();
                  },
                  color: Colors.grey,
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  label: context.tr('confirmed'),
                  count: _orderCounts['confirmed'] ?? 0,
                  isSelected: _statusFilter == 'confirmed',
                  onTap: () {
                    setState(() => _statusFilter = 'confirmed');
                    _loadOrders();
                  },
                  color: MerchantColors.primaryTeal,
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  label: context.tr('processing'),
                  count: _orderCounts['processing'] ?? 0,
                  isSelected: _statusFilter == 'processing',
                  onTap: () {
                    setState(() => _statusFilter = 'processing');
                    _loadOrders();
                  },
                  color: MerchantColors.warning,
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  label: context.tr('dispatched'),
                  count: _orderCounts['dispatched'] ?? 0,
                  isSelected: _statusFilter == 'dispatched',
                  onTap: () {
                    setState(() => _statusFilter = 'dispatched');
                    _loadOrders();
                  },
                  color: MerchantColors.info,
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  label: context.tr('delivered'),
                  count: _orderCounts['delivered'] ?? 0,
                  isSelected: _statusFilter == 'delivered',
                  onTap: () {
                    setState(() => _statusFilter = 'delivered');
                    _loadOrders();
                  },
                  color: MerchantColors.success,
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  label: context.tr('cancelled'),
                  count: _orderCounts['cancelled'] ?? 0,
                  isSelected: _statusFilter == 'cancelled',
                  onTap: () {
                    setState(() => _statusFilter = 'cancelled');
                    _loadOrders();
                  },
                  color: MerchantColors.error,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Orders list
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.error_outline, size: 48, color: MerchantColors.error),
                            const SizedBox(height: 16),
                            Text(_error!, style: TextStyle(color: MerchantColors.error)),
                            const SizedBox(height: 16),
                            ElevatedButton(onPressed: _loadOrders, child: Text(context.tr('retry'))),
                          ],
                        ),
                      )
                    : _orders.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.inbox_outlined, size: 64, color: isDark ? Colors.white24 : Colors.black12),
                                const SizedBox(height: 16),
                                Text(
                                  context.tr('no_orders_yet'),
                                  style: TextStyle(color: isDark ? Colors.white54 : MerchantColors.lightTextSecondary),
                                ),
                              ],
                            ),
                          )
                        : ListView.builder(
                            itemCount: _orders.length,
                            itemBuilder: (context, index) => _buildOrderCard(_orders[index], isDark),
                          ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.color,
    this.count,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final Color? color;
  final int? count;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final chipColor = color ?? MerchantColors.primaryTeal;

    return Material(
      color: isSelected ? chipColor.withValues(alpha: 0.15) : (isDark ? MerchantColors.darkCard : Colors.white),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            gradient: isSelected ? LinearGradient(
              colors: [
                chipColor.withOpacity(isDark ? 0.25 : 0.18),
                chipColor.withOpacity(isDark ? 0.12 : 0.08),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ) : null,
            color: isSelected ? null : (isDark 
                ? chipColor.withOpacity(0.08)
                : chipColor.withOpacity(0.06)),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (count != null) ...[
                Text(
                  count.toString(),
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: chipColor,
                  ),
                ),
                const SizedBox(width: 8),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  color: isDark ? Colors.white70 : MerchantColors.lightTextSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: TextStyle(
                color: isDark ? Colors.white54 : MerchantColors.lightTextSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(child: Text(value, style: const TextStyle(fontWeight: FontWeight.w500))),
        ],
      ),
    );
  }
}
