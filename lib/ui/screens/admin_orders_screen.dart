import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../config/api_config.dart';
import '../../services/localization_service.dart';
import '../../services/merchant_auth_service.dart';
import '../../theme/admin_colors.dart';

class AdminOrdersScreen extends StatefulWidget {
  const AdminOrdersScreen({super.key});

  @override
  State<AdminOrdersScreen> createState() => _AdminOrdersScreenState();
}

class _AdminOrdersScreenState extends State<AdminOrdersScreen> {
  final _authService = MerchantAuthService();
  
  bool _isLoading = true;
  String? _error;
  List<dynamic> _orders = [];
  String _statusFilter = 'all';
  int _currentPage = 1;
  int _totalPages = 1;

  @override
  void initState() {
    super.initState();
    _loadOrders();
  }

  Future<void> _loadOrders() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final session = _authService.currentSession;
      if (session == null) throw Exception('Not authenticated');

      final queryParams = <String, String>{
        'page': '$_currentPage',
        if (_statusFilter != 'all') 'status': _statusFilter,
      };

      // Correct endpoint: /v1/admin/orders
      final uri = Uri.parse('${ApiConfig.baseUrl}/admin/orders')
          .replace(queryParameters: queryParams);

      final response = await http.get(
        uri,
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer ${session.token}',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          _orders = data['data'] ?? [];
          _currentPage = data['meta']?['current_page'] ?? 1;
          _totalPages = data['meta']?['last_page'] ?? 1;
          _isLoading = false;
        });
      } else {
        if (response.statusCode == 401) {
          await _authService.handleAuthFailure();
        }
        throw Exception('Failed to load orders: ${response.statusCode}');
      }
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AdminColors.darkBackground : AdminColors.lightBackground,
      body: Padding(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
            children: [
              Text(
                context.tr('all_platform_orders'),
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : AdminColors.lightTextPrimary,
                ),
              ),
              const Spacer(),
              IconButton(
                onPressed: _loadOrders,
                icon: const Icon(Icons.refresh),
                tooltip: context.tr('refresh'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          
          // Status filter tabs
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildFilterChip('all', context.tr('all'), isDark),
                const SizedBox(width: 8),
                _buildFilterChip('pending', context.tr('pending'), isDark),
                const SizedBox(width: 8),
                _buildFilterChip('confirmed', context.tr('confirmed'), isDark),
                const SizedBox(width: 8),
                _buildFilterChip('processing', context.tr('processing'), isDark),
                const SizedBox(width: 8),
                _buildFilterChip('dispatched', context.tr('dispatched'), isDark),
                const SizedBox(width: 8),
                _buildFilterChip('delivered', context.tr('delivered'), isDark),
                const SizedBox(width: 8),
                _buildFilterChip('cancelled', context.tr('cancelled'), isDark),
              ],
            ),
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
                            Icon(Icons.error_outline, size: 48, color: AdminColors.danger),
                            const SizedBox(height: 16),
                            Text(_error!, style: TextStyle(color: AdminColors.danger)),
                            const SizedBox(height: 16),
                            ElevatedButton.icon(
                              onPressed: _loadOrders,
                              icon: const Icon(Icons.refresh),
                              label: Text(context.tr('retry')),
                            ),
                          ],
                        ),
                      )
                    : _orders.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.shopping_bag_outlined, size: 64, color: Colors.grey),
                                const SizedBox(height: 16),
                                Text(
                                  context.tr('no_orders_yet'),
                                  style: TextStyle(color: isDark ? Colors.white54 : Colors.grey),
                                ),
                              ],
                            ),
                          )
                        : _buildOrderList(isDark),
          ),
          
          // Pagination
          if (_totalPages > 1)
            Container(
              padding: const EdgeInsets.only(top: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    onPressed: _currentPage > 1
                        ? () {
                            setState(() => _currentPage--);
                            _loadOrders();
                          }
                        : null,
                    icon: const Icon(Icons.chevron_left),
                  ),
                  Text('${context.tr('page')} $_currentPage / $_totalPages'),
                  IconButton(
                    onPressed: _currentPage < _totalPages
                        ? () {
                            setState(() => _currentPage++);
                            _loadOrders();
                          }
                        : null,
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String value, String label, bool isDark) {
    final isSelected = _statusFilter == value;
    return GestureDetector(
      onTap: () {
        setState(() => _statusFilter = value);
        _loadOrders();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected 
              ? AdminColors.accentTeal 
              : (isDark ? Colors.transparent : Colors.white),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected 
                ? AdminColors.accentTeal 
                : (isDark ? Colors.white.withValues(alpha: 0.1) : Colors.grey.withValues(alpha: 0.2)),
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isSelected) ...[
              Icon(Icons.check, size: 16, color: Colors.white),
              const SizedBox(width: 4),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                color: isSelected 
                    ? Colors.white 
                    : (isDark ? Colors.white70 : Colors.grey[700]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOrderList(bool isDark) {
    return ListView.builder(
      itemCount: _orders.length,
      itemBuilder: (context, index) {
        final order = _orders[index];
        final status = order['state'] ?? 'pending';
        final statusColor = _getStatusColor(status);
        final total = double.tryParse(order['total']?.toString() ?? '0') ?? 0;
        final itemCount = (order['items'] as List?)?.length ?? order['item_count'] ?? 0;

        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          decoration: BoxDecoration(
            color: isDark ? AdminColors.cardSurface : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isDark ? Colors.white.withValues(alpha: 0.1) : Colors.grey.withValues(alpha: 0.2),
            ),
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            leading: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(Icons.shopping_bag, color: statusColor, size: 24),
            ),
            title: Row(
              children: [
                Expanded(
                  child: Text(
                    '#${order['order_number'] ?? order['id']}',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : AdminColors.lightTextPrimary,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    status.toUpperCase(),
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: statusColor),
                  ),
                ),
              ],
            ),
            subtitle: Row(
              children: [
                Text(
                  order['merchant']?['name'] ?? context.tr('unknown_merchant'),
                  style: TextStyle(fontSize: 12, color: AdminColors.accentTeal),
                ),
                const SizedBox(width: 8),
                Text(
                  '$itemCount items • \$${total.toStringAsFixed(2)}',
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? Colors.white54 : Colors.grey,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return Colors.orange;
      case 'confirmed':
        return Colors.blue;
      case 'processing':
        return Colors.purple;
      case 'dispatched':
        return Colors.indigo;
      case 'delivered':
        return Colors.green;
      case 'cancelled':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }
}
