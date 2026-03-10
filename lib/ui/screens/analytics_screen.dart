import 'package:flutter/material.dart';

import '../../services/localization_service.dart';
import '../../services/merchant_api.dart';
import '../../theme/merchant_theme.dart';

class MerchantAnalyticsScreen extends StatefulWidget {
  const MerchantAnalyticsScreen({super.key});

  @override
  State<MerchantAnalyticsScreen> createState() => _MerchantAnalyticsScreenState();
}

class _MerchantAnalyticsScreenState extends State<MerchantAnalyticsScreen> {
  final _api = MerchantApi.instance;
  
  bool _isLoading = true;
  String? _error;
  Map<String, dynamic> _analytics = {};
  String _period = '30d';

  @override
  void initState() {
    super.initState();
    _loadAnalytics();
  }

  Future<void> _loadAnalytics() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final data = await _api.fetchAnalytics(period: _period);
      debugPrint('[Analytics] Received data keys: ${data.keys.toList()}');
      debugPrint('[Analytics] Stats: ${data['stats']}');
      debugPrint('[Analytics] Orders by status: ${data['orders_by_status']}');
      setState(() {
        _analytics = data;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('[Analytics] Error: $e');
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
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
                  context.tr('analytics'),
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : MerchantColors.lightTextPrimary,
                  ),
                ),
              ),
              SegmentedButton<String>(
                selected: {_period},
                onSelectionChanged: (selection) {
                  setState(() => _period = selection.first);
                  _loadAnalytics();
                },
                segments: [
                  ButtonSegment(value: '7d', label: Text('7 ${context.tr('daily')}')),
                  ButtonSegment(value: '30d', label: Text('30 ${context.tr('daily')}')),
                  ButtonSegment(value: '90d', label: Text('90 ${context.tr('daily')}')),
                ],
              ),
            ],
          ),
          const SizedBox(height: 24),

          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(_error!, style: const TextStyle(color: MerchantColors.error)),
                            const SizedBox(height: 16),
                            ElevatedButton(onPressed: _loadAnalytics, child: Text(context.tr('retry'))),
                          ],
                        ),
                      )
                    : SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Summary cards
                            _buildSummaryCards(isDark),
                            const SizedBox(height: 24),

                            // Order status breakdown
                            _buildOrderStatusCards(isDark),
                            const SizedBox(height: 24),

                            // Top products
                            _buildTopProducts(isDark),
                          ],
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCards(bool isDark) {
    // Analytics endpoint returns: { revenue: { total, average_order }, orders: { total, ... }, products: { total, ... } }
    // Dashboard fallback returns: { stats: { total_revenue, total_orders, ... } }
    
    double totalRevenue = 0;
    int totalOrders = 0;
    double avgOrderValue = 0;
    int productCount = 0;
    
    // Try analytics format first
    final revenueData = _analytics['revenue'] as Map<String, dynamic>?;
    final ordersData = _analytics['orders'] as Map<String, dynamic>?;
    final productsData = _analytics['products'] as Map<String, dynamic>?;
    
    if (revenueData != null) {
      // Analytics endpoint format
      totalRevenue = (revenueData['total'] as num?)?.toDouble() ?? 0;
      avgOrderValue = (revenueData['average_order'] as num?)?.toDouble() ?? 0;
      totalOrders = ordersData?['total'] as int? ?? 0;
      productCount = productsData?['total'] as int? ?? productsData?['active'] as int? ?? 0;
    } else {
      // Dashboard fallback format
      final stats = _analytics['stats'] as Map<String, dynamic>? ?? _analytics;
      totalRevenue = (stats['total_revenue'] as num?)?.toDouble() ?? 0;
      totalOrders = stats['total_orders'] as int? ?? 0;
      avgOrderValue = totalOrders > 0 ? totalRevenue / totalOrders : 0.0;
      productCount = stats['total_products'] as int? ?? stats['active_products'] as int? ?? 0;
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final cardWidth = constraints.maxWidth > 800 
            ? (constraints.maxWidth - 48) / 4 
            : (constraints.maxWidth - 16) / 2;
        return Wrap(
          spacing: 16,
          runSpacing: 16,
          children: [
            _StatCard(
              icon: Icons.attach_money,
              labelKey: 'revenue',
              value: '\$${totalRevenue.toStringAsFixed(2)}',
              color: MerchantColors.success,
              isDark: isDark,
              width: cardWidth,
            ),
            _StatCard(
              icon: Icons.shopping_cart,
              labelKey: 'total_orders',
              value: totalOrders.toString(),
              color: MerchantColors.primaryTeal,
              isDark: isDark,
              width: cardWidth,
            ),
            _StatCard(
              icon: Icons.trending_up,
              labelKey: 'average_order',
              value: '\$${avgOrderValue.toStringAsFixed(2)}',
              color: MerchantColors.info,
              isDark: isDark,
              width: cardWidth,
            ),
            _StatCard(
              icon: Icons.inventory_2,
              labelKey: 'products',
              value: productCount.toString(),
              color: MerchantColors.accentPurple,
              isDark: isDark,
              width: cardWidth,
            ),
          ],
        );
      },
    );
  }

  Widget _buildOrderStatusCards(bool isDark) {
    // Analytics endpoint: { orders: { pending, delivered, cancelled, ... } }
    // Dashboard fallback: { orders_by_status: { pending, ... } }
    
    Map<String, dynamic> ordersByStatus = {};
    
    final ordersData = _analytics['orders'] as Map<String, dynamic>?;
    if (ordersData != null && ordersData.containsKey('pending')) {
      // Analytics endpoint format
      ordersByStatus = ordersData;
    } else {
      // Dashboard fallback
      ordersByStatus = _analytics['orders_by_status'] as Map<String, dynamic>? ?? {};
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.tr('order_management'),
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: isDark ? Colors.white : MerchantColors.lightTextPrimary,
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _MiniStatCard(labelKey: 'pending_status', value: ordersByStatus['pending']?.toString() ?? '0', color: Colors.grey, isDark: isDark),
            _MiniStatCard(labelKey: 'confirmed', value: ordersByStatus['confirmed']?.toString() ?? '0', color: MerchantColors.primaryTeal, isDark: isDark),
            _MiniStatCard(labelKey: 'processing', value: ordersByStatus['processing']?.toString() ?? '0', color: MerchantColors.warning, isDark: isDark),
            _MiniStatCard(labelKey: 'dispatched', value: ordersByStatus['dispatched']?.toString() ?? '0', color: MerchantColors.info, isDark: isDark),
            _MiniStatCard(labelKey: 'delivered', value: ordersByStatus['delivered']?.toString() ?? '0', color: MerchantColors.success, isDark: isDark),
            _MiniStatCard(labelKey: 'cancelled', value: ordersByStatus['cancelled']?.toString() ?? '0', color: MerchantColors.error, isDark: isDark),
          ],
        ),
      ],
    );
  }

  Widget _buildTopProducts(bool isDark) {
    final topProducts = (_analytics['top_products'] as List<dynamic>?)
        ?.map((e) => e as Map<String, dynamic>)
        .toList() ?? [];

    if (topProducts.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.tr('top_products'),
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: isDark ? Colors.white : MerchantColors.lightTextPrimary,
          ),
        ),
        const SizedBox(height: 16),
        ...topProducts.asMap().entries.map((entry) {
          final index = entry.key;
          final product = entry.value;
          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? MerchantColors.darkCard : Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: isDark ? Colors.white10 : MerchantColors.lightBorder),
            ),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: MerchantColors.primaryTeal.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '#${index + 1}',
                    style: const TextStyle(fontWeight: FontWeight.bold, color: MerchantColors.primaryTeal),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    product['name'] as String? ?? context.tr('products'),
                    style: const TextStyle(fontWeight: FontWeight.w500),
                  ),
                ),
                Text(
                  '${product['sold'] ?? 0} ${context.tr('total_sales')}',
                  style: TextStyle(color: isDark ? Colors.white54 : MerchantColors.lightTextSecondary),
                ),
                const SizedBox(width: 16),
                Text(
                  '\$${(product['revenue'] as num?)?.toStringAsFixed(2) ?? '0.00'}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
          );
        }),
      ],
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
    return Container(
      width: width,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? MerchantColors.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDark ? Colors.white10 : MerchantColors.lightBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(height: 16),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : MerchantColors.lightTextPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            context.tr(labelKey),
            style: TextStyle(color: isDark ? Colors.white54 : MerchantColors.lightTextSecondary),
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
  });

  final String labelKey;
  final String value;
  final Color color;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color)),
          const SizedBox(width: 8),
          Text(context.tr(labelKey), style: TextStyle(color: color)),
        ],
      ),
    );
  }
}
