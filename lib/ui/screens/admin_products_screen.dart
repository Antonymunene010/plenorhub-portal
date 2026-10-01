import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../config/api_config.dart';
import '../../services/localization_service.dart';
import '../../services/merchant_auth_service.dart';
import '../../theme/admin_colors.dart';
import '../../theme/merchant_theme.dart';

class AdminProductsScreen extends StatefulWidget {
  const AdminProductsScreen({super.key});

  @override
  State<AdminProductsScreen> createState() => _AdminProductsScreenState();
}

class _AdminProductsScreenState extends State<AdminProductsScreen> {
  final _authService = MerchantAuthService();
  final _searchController = TextEditingController();
  
  bool _isLoading = true;
  String? _error;
  List<dynamic> _products = [];
  int _currentPage = 1;
  int _totalPages = 1;

  @override
  void initState() {
    super.initState();
    _loadProducts();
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
      final session = _authService.currentSession;
      if (session == null) throw Exception('Not authenticated');

      final queryParams = <String, String>{
        'page': '$_currentPage',
        if (_searchController.text.isNotEmpty) 'search': _searchController.text,
      };

      // Correct endpoint: /v1/admin/products
      final uri = Uri.parse('${ApiConfig.baseUrl}/admin/products')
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
          _products = data['data'] ?? [];
          _currentPage = data['meta']?['current_page'] ?? 1;
          _totalPages = data['meta']?['last_page'] ?? 1;
          _isLoading = false;
        });
      } else {
        if (response.statusCode == 401) {
          await _authService.handleAuthFailure();
        }
        throw Exception('Failed to load products: ${response.statusCode}');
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
            // Header row
            Row(
              children: [
                Text(
                  context.tr('all_platform_products'),
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : AdminColors.lightTextPrimary,
                  ),
                ),
              const Spacer(),
              // Search field
              SizedBox(
                width: 250,
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: '${context.tr('search')}...',
                    prefixIcon: const Icon(Icons.search, size: 20),
                    contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: isDark ? Colors.white24 : Colors.grey.shade300),
                    ),
                    filled: true,
                    fillColor: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.grey.shade50,
                  ),
                  onSubmitted: (_) => _loadProducts(),
                ),
              ),
              const SizedBox(width: 12),
              IconButton(
                onPressed: _loadProducts,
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
                            Icon(Icons.error_outline, size: 48, color: MerchantColors.error),
                            const SizedBox(height: 16),
                            Text(_error!, style: TextStyle(color: MerchantColors.error)),
                            const SizedBox(height: 16),
                            ElevatedButton.icon(
                              onPressed: _loadProducts,
                              icon: const Icon(Icons.refresh),
                              label: Text(context.tr('retry')),
                            ),
                          ],
                        ),
                      )
                    : _products.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.inventory_2_outlined, size: 64, color: Colors.grey),
                                const SizedBox(height: 16),
                                Text(
                                  context.tr('no_products'),
                                  style: TextStyle(color: isDark ? Colors.white54 : Colors.grey),
                                ),
                              ],
                            ),
                          )
                        : _buildProductList(isDark),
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
                            _loadProducts();
                          }
                        : null,
                    icon: const Icon(Icons.chevron_left),
                  ),
                  Text('${context.tr('page')} $_currentPage / $_totalPages'),
                  IconButton(
                    onPressed: _currentPage < _totalPages
                        ? () {
                            setState(() => _currentPage++);
                            _loadProducts();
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

  Widget _buildProductList(bool isDark) {
    return ListView.builder(
      itemCount: _products.length,
      itemBuilder: (context, index) {
        final product = _products[index];
        // usd_price is the backend-converted USD value; fall back to fiat_price/price if not present
        final usdPrice = double.tryParse(product['usd_price']?.toString() ?? '0') ?? 0;
        final merchantCurrency = product['price_currency']?.toString() ?? 'USD';
        final rawPrice = double.tryParse(product['fiat_price']?.toString() ?? product['price']?.toString() ?? '0') ?? 0;
        final stock = int.tryParse(product['inventory']?.toString() ?? product['stock']?.toString() ?? '0') ?? 0;
        final rawStatus = (product['status']?.toString() ?? 'active').toLowerCase();
        final isOutOfStock = stock <= 0 || rawStatus == 'out_of_stock';
        final statusColor = !isOutOfStock && rawStatus == 'active' ? Colors.green : Colors.grey;
        final displayStatus = isOutOfStock ? 'OUT OF STOCK' : rawStatus.toUpperCase();

        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          decoration: BoxDecoration(
            color: isDark ? MerchantColors.darkSurface : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isDark ? Colors.white.withValues(alpha: 0.1) : Colors.grey.withValues(alpha: 0.2),
            ),
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            leading: Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: product['image_url'] != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(
                        product['image_url'],
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const Icon(Icons.inventory_2, color: Colors.grey),
                      ),
                    )
                  : const Icon(Icons.inventory_2, color: Colors.grey),
            ),
            title: Row(
              children: [
                Expanded(
                  child: Text(
                    product['name'] ?? 'Unknown',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.white : MerchantColors.lightTextPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    displayStatus,
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: statusColor),
                  ),
                ),
              ],
            ),
            subtitle: Row(
              children: [
                Text(
                  product['merchant']?['name'] ?? context.tr('unknown_merchant'),
                  style: TextStyle(fontSize: 12, color: MerchantColors.primaryTeal),
                ),
                const SizedBox(width: 12),
                Text(
                  () {
                    const symbols = {
                      'CNY': '¥', 'JPY': '¥', 'GBP': '£', 'AUD': 'A\$', 'EUR': '€',
                      'HKD': 'HK\$', 'TWD': 'NT\$', 'SGD': 'S\$', 'MYR': 'RM ',
                    };
                    final sym = symbols[merchantCurrency] ?? '$merchantCurrency ';
                    final original = merchantCurrency != 'USD'
                        ? ' ($sym${rawPrice.toStringAsFixed(2)})'
                        : '';
                    return '\$${usdPrice.toStringAsFixed(2)}$original • Stock: $stock';
                  }(),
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
}
