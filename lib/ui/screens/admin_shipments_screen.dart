import 'package:flutter/material.dart';
import '../../services/admin_api.dart';
import '../../services/localization_service.dart';
import '../../theme/admin_colors.dart';

class AdminShipmentsScreen extends StatefulWidget {
  const AdminShipmentsScreen({super.key});

  @override
  State<AdminShipmentsScreen> createState() => _AdminShipmentsScreenState();
}

class _AdminShipmentsScreenState extends State<AdminShipmentsScreen> {
  List<Map<String, dynamic>> _shipments = [];
  bool _isLoading = true;
  String? _error;
  String _statusFilter = 'all';

  @override
  void initState() {
    super.initState();
    _loadShipments();
  }

  Future<void> _loadShipments() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final response = await AdminApi.instance.fetchShipments(status: _statusFilter);
      if (!mounted) return;
      setState(() {
        _shipments = response;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  List<Map<String, dynamic>> get _filteredShipments {
    if (_statusFilter == 'all') return _shipments;
    return _shipments.where((s) => s['state'] == _statusFilter).toList();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bool isMobile = MediaQuery.of(context).size.width < 600;

    return Scaffold(
      backgroundColor: isDark ? AdminColors.darkBackground : AdminColors.lightBackground,
      body: Padding(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            isMobile
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.local_shipping, size: 28, color: AdminColors.primaryBlue),
                          const SizedBox(width: 12),
                          Text(
                            context.tr('shipments'),
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: isDark ? Colors.white : AdminColors.lightTextPrimary,
                            ),
                          ),
                          const Spacer(),
                          IconButton(
                            onPressed: _loadShipments,
                            icon: const Icon(Icons.refresh),
                            tooltip: context.tr('refresh'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: isDark ? AdminColors.cardSurface : Colors.white,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _statusFilter,
                            isExpanded: true,
                            items: [
                              DropdownMenuItem(value: 'all', child: Text(context.tr('all'))),
                              DropdownMenuItem(value: 'dispatched', child: Text(context.tr('dispatched'))),
                              DropdownMenuItem(value: 'delivered', child: Text(context.tr('delivered'))),
                            ],
                            onChanged: (value) {
                              if (value == null) return;
                              setState(() => _statusFilter = value);
                              _loadShipments();
                            },
                          ),
                        ),
                      ),
                    ],
                  )
                : Row(
                    children: [
                      Icon(Icons.local_shipping, size: 28, color: AdminColors.primaryBlue),
                      const SizedBox(width: 12),
                      Text(
                        context.tr('shipments'),
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white : AdminColors.lightTextPrimary,
                        ),
                      ),
                      const Spacer(),
                      // Status filter
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: isDark ? AdminColors.cardSurface : Colors.white,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _statusFilter,
                            items: [
                              DropdownMenuItem(value: 'all', child: Text(context.tr('all'))),
                              DropdownMenuItem(value: 'dispatched', child: Text(context.tr('dispatched'))),
                              DropdownMenuItem(value: 'delivered', child: Text(context.tr('delivered'))),
                            ],
                            onChanged: (value) {
                              if (value == null) return;
                              setState(() => _statusFilter = value);
                              _loadShipments();
                            },
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      IconButton(
                        onPressed: _loadShipments,
                        icon: const Icon(Icons.refresh),
                        tooltip: context.tr('refresh'),
                      ),
                    ],
                  ),
            const SizedBox(height: 24),

            // Content
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.error, size: 48, color: Colors.red[300]),
                              const SizedBox(height: 16),
                              Text(_error!, style: TextStyle(color: Colors.red[300])),
                              const SizedBox(height: 16),
                              ElevatedButton(onPressed: _loadShipments, child: Text(context.tr('retry'))),
                            ],
                          ),
                        )
                      : _filteredShipments.isEmpty
                          ? Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.local_shipping, size: 64, color: isDark ? Colors.white24 : Colors.black12),
                                  const SizedBox(height: 16),
                                  Text(
                                    context.tr('no_data'),
                                    style: TextStyle(color: isDark ? Colors.white54 : AdminColors.lightTextSecondary),
                                  ),
                                ],
                              ),
                            )
                          : _buildShipmentsTable(isDark),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShipmentsTable(bool isDark) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: isDark ? AdminColors.cardSurface : Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: ConstrainedBox(
          constraints: BoxConstraints(minWidth: MediaQuery.of(context).size.width - 200),
          child: DataTable(
            columnSpacing: 24,
            headingRowColor: WidgetStateProperty.all(
              isDark ? Colors.white.withOpacity(0.05) : AdminColors.lightBorder.withOpacity(0.3),
            ),
            columns: [
              DataColumn(label: Text(context.tr('order_number'))),
              DataColumn(label: Text(context.tr('customer'))),
              DataColumn(label: Text(context.tr('merchant'))),
              DataColumn(label: Text(context.tr('product'))),
              DataColumn(label: Text(context.tr('destination'))),
              DataColumn(label: Text(context.tr('tracking_number'))),
              DataColumn(label: Text(context.tr('status'))),
              DataColumn(label: Text(context.tr('actions'))),
            ],
            rows: _filteredShipments.map((shipment) => _buildShipmentRow(shipment, isDark)).toList(),
          ),
        ),
      ),
    );
  }

  DataRow _buildShipmentRow(Map<String, dynamic> shipment, bool isDark) {
    final status = shipment['state'] as String? ?? 'dispatched';
    final customer = shipment['customer'] as Map<String, dynamic>?;
    final merchant = shipment['merchant'] as Map<String, dynamic>?;
    final items = shipment['items'] as List<dynamic>? ?? [];
    final shipping = shipment['shipping'] as Map<String, dynamic>?;
    
    String productName = shipment['item_name'] as String? ?? '';
    if (productName.isEmpty && items.isNotEmpty) {
      productName = items.first['product_name'] as String? ?? 'Unknown';
      if (items.length > 1) productName += ' +${items.length - 1}';
    }
    if (productName.isEmpty) productName = '-';
    
    final city = shipping?['city'] as String? ?? '';
    final province = shipping?['state'] as String? ?? shipping?['province'] as String? ?? '';
    final destination = [city, province].where((s) => s.isNotEmpty).join(', ');

    return DataRow(
      cells: [
        DataCell(Text(shipment['order_number'] as String? ?? '#${shipment['order_id'] ?? '-'}')),
        DataCell(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(customer?['name'] ?? shipping?['name'] ?? '-', style: const TextStyle(fontWeight: FontWeight.w500)),
              if (customer?['handle'] != null)
                Text('@${customer!['handle']}', style: TextStyle(fontSize: 11, color: isDark ? Colors.white54 : Colors.black45)),
            ],
          ),
        ),
        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 14,
                backgroundColor: AdminColors.accentEnd.withOpacity(0.15),
                child: Text(
                  (merchant?['name'] as String?)?.isNotEmpty == true ? merchant!['name'][0].toUpperCase() : 'M',
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AdminColors.accentEnd),
                ),
              ),
              const SizedBox(width: 8),
              Text(merchant?['name'] ?? '-'),
            ],
          ),
        ),
        DataCell(
          Tooltip(
            message: items.map((i) => '${i['product_name']} x${i['quantity']}').join('\n'),
            child: Text(productName, overflow: TextOverflow.ellipsis),
          ),
        ),
        DataCell(Text(destination.isNotEmpty ? destination : shipping?['address'] as String? ?? '-')),
        DataCell(
          shipment['tracking_number'] != null && shipment['tracking_number'].toString().isNotEmpty
              ? InkWell(
                  onTap: () => _openTrackingUrl(shipment),
                  child: Text(
                    shipment['tracking_number'].toString(),
                    style: TextStyle(color: AdminColors.primaryBlue, decoration: TextDecoration.underline),
                  ),
                )
              : const Text('-'),
        ),
        DataCell(_buildStatusChip(status, isDark)),
        DataCell(
          PopupMenuButton<String>(
            onSelected: (action) => _handleShipmentAction(shipment, action),
            itemBuilder: (context) => [
              if (status == 'dispatched')
                PopupMenuItem(value: 'delivered', child: Text(context.tr('mark_delivered'))),
              PopupMenuItem(value: 'edit', child: Text(context.tr('edit_tracking'))),
            ],
            child: const Icon(Icons.more_vert),
          ),
        ),
      ],
    );
  }

  Widget _buildStatusChip(String status, bool isDark) {
    Color color;
    String label;
    switch (status) {
      case 'dispatched':
        color = Colors.orange;
        label = context.tr('dispatched');
        break;
      case 'delivered':
        color = Colors.green;
        label = context.tr('delivered');
        break;
      default:
        color = Colors.grey;
        label = status;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600),
      ),
    );
  }

  void _openTrackingUrl(Map<String, dynamic> shipment) {
    final trackingUrl = shipment['tracking_url'] as String?;
    if (trackingUrl != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Opening: $trackingUrl')),
      );
    }
  }

  Future<void> _handleShipmentAction(Map<String, dynamic> shipment, String action) async {
    if (action == 'edit') {
      _showEditTrackingDialog(shipment);
      return;
    }

    try {
      await AdminApi.instance.updateShipmentStatus(shipment['id'] as int, action);
      _loadShipments();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.tr('updated_successfully'))),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _showEditTrackingDialog(Map<String, dynamic> shipment) async {
    final trackingController = TextEditingController(text: shipment['tracking_number']?.toString());
    final carrierController = TextEditingController(text: shipment['carrier']?.toString());

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.tr('edit_tracking')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: carrierController,
              decoration: InputDecoration(labelText: context.tr('carrier')),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: trackingController,
              decoration: InputDecoration(labelText: context.tr('tracking_number')),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.tr('cancel')),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.tr('save')),
          ),
        ],
      ),
    );

    if (result == true) {
      try {
        await AdminApi.instance.updateShipment(
          shipment['id'] as int,
          carrier: carrierController.text,
          trackingNumber: trackingController.text,
        );
        _loadShipments();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(context.tr('updated_successfully'))),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
          );
        }
      }
    }
  }
}
