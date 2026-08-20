import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../services/admin_api.dart';
import '../../services/localization_service.dart';
import '../../theme/admin_colors.dart';
import '../../theme/merchant_theme.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  bool _isLoading = true;
  String? _error;
  Map<String, dynamic>? _stats;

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

    try {
      final data = await AdminApi.instance.fetchDashboard();
      if (!mounted) return;
      setState(() {
        _stats = data;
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

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isWide = MediaQuery.of(context).size.width > 900;
    final bool isMobile = MediaQuery.of(context).size.width < 600;

    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 48, color: MerchantColors.error),
            const SizedBox(height: 16),
            Text(_error!, style: TextStyle(color: MerchantColors.error)),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _loadDashboard,
              icon: const Icon(Icons.refresh),
              label: Text(context.tr('retry')),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: isDark ? AdminColors.darkBackground : AdminColors.lightBackground,
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr('platform_overview'),
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : AdminColors.lightTextPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      context.tr('realtime_stats'),
                      style: TextStyle(
                        color: isDark ? Colors.white54 : MerchantColors.lightTextSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                IconButton(
                  onPressed: _loadDashboard,
                  icon: const Icon(Icons.refresh),
                  tooltip: context.tr('refresh'),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Stat Cards Row
            isMobile
                ? Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _StatCard(
                              icon: Icons.storefront_rounded,
                              label: 'This Week\'s Revenue',
                              value: '\$${_formatNumber(_stats?['revenue']?['monthly'] ?? 0)}',
                              subValue: '${_stats?['orders']?['monthly'] ?? 0} orders this week',
                              color: const Color(0xFF10B981),
                              isDark: isDark,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _StatCard(
                              icon: Icons.store,
                              label: context.tr('total_merchants'),
                              value: '${_stats?['merchants']?['total'] ?? 0}',
                              subValue: '${_stats?['merchants']?['active'] ?? 0} ${context.tr('active').toLowerCase()}',
                              color: const Color(0xFF3B82F6),
                              isDark: isDark,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _StatCard(
                              icon: Icons.shopping_bag_rounded,
                              label: context.tr('total_orders'),
                              value: '${_stats?['orders']?['total'] ?? 0}',
                              subValue: '${_stats?['orders']?['pending'] ?? 0} ${context.tr('pending').toLowerCase()}',
                              color: const Color(0xFFF59E0B),
                              isDark: isDark,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _StatCard(
                              icon: Icons.pending_actions_rounded,
                              label: context.tr('pending_applications'),
                              value: '${_stats?['applications']?['pending'] ?? 0}',
                              subValue: context.tr('awaiting_review'),
                              color: const Color(0xFFEF4444),
                              isDark: isDark,
                            ),
                          ),
                        ],
                      ),
                    ],
                  )
                : Row(
                    children: [
                      Expanded(
                        child: _StatCard(
                          icon: Icons.storefront_rounded,
                          label: 'This Week\'s Revenue',
                          value: '\$${_formatNumber(_stats?['revenue']?['monthly'] ?? 0)}',
                          subValue: '${_stats?['orders']?['monthly'] ?? 0} orders this week',
                          color: const Color(0xFF10B981),
                          isDark: isDark,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _StatCard(
                          icon: Icons.store,
                          label: context.tr('total_merchants'),
                          value: '${_stats?['merchants']?['total'] ?? 0}',
                          subValue: '${_stats?['merchants']?['active'] ?? 0} ${context.tr('active').toLowerCase()}',
                          color: const Color(0xFF3B82F6),
                          isDark: isDark,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _StatCard(
                          icon: Icons.shopping_bag_rounded,
                          label: context.tr('total_orders'),
                          value: '${_stats?['orders']?['total'] ?? 0}',
                          subValue: '${_stats?['orders']?['pending'] ?? 0} ${context.tr('pending').toLowerCase()}',
                          color: const Color(0xFFF59E0B),
                          isDark: isDark,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _StatCard(
                          icon: Icons.pending_actions_rounded,
                          label: context.tr('pending_applications'),
                          value: '${_stats?['applications']?['pending'] ?? 0}',
                          subValue: context.tr('awaiting_review'),
                          color: const Color(0xFFEF4444),
                          isDark: isDark,
                        ),
                      ),
                    ],
                  ),
            const SizedBox(height: 24),

            // Charts + Top Merchants Row
            if (isWide)
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      flex: 2,
                      child: _RevenueChart(
                        revenueByMonth: (_stats?['revenue']?['by_month'] as List<dynamic>?) ?? [],
                        isDark: isDark,
                      ),
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      child: _TopMerchantsCard(
                        topMerchants: (_stats?['top_merchants'] as List<dynamic>?) ?? [],
                        isDark: isDark,
                      ),
                    ),
                  ],
                ),
              )
            else
              Column(
                children: [
                  _RevenueChart(
                    revenueByMonth: (_stats?['revenue']?['by_month'] as List<dynamic>?) ?? [],
                    isDark: isDark,
                  ),
                  const SizedBox(height: 20),
                  _TopMerchantsCard(
                    topMerchants: (_stats?['top_merchants'] as List<dynamic>?) ?? [],
                    isDark: isDark,
                  ),
                ],
              ),
            const SizedBox(height: 24),

            // Quick Stats Row
            _QuickStatsRow(stats: _stats, isDark: isDark),
          ],
        ),
      ),
    );
  }

  String _formatNumber(dynamic value) {
    if (value == null) return '0';
    final n = double.tryParse(value.toString()) ?? 0;
    if (n >= 1000000) {
      return '${(n / 1000000).toStringAsFixed(1)}M';
    } else if (n >= 1000) {
      return '${(n / 1000).toStringAsFixed(1)}K';
    }
    return n.toStringAsFixed(2);
  }
}

// ---------------------------------------------------------------------------
// Stat Card
// ---------------------------------------------------------------------------
class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final String subValue;
  final Color color;
  final bool isDark;

  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.subValue,
    required this.color,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final bool isMobile = MediaQuery.of(context).size.width < 600;
    return Container(
      padding: EdgeInsets.all(isMobile ? 12 : 20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [color, color.withOpacity(0.82)],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: color.withOpacity(0.25), blurRadius: 12, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: Colors.white, size: 22),
          ),
          const SizedBox(height: 14),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(fontSize: isMobile ? 20 : 26, fontWeight: FontWeight.w700, color: Colors.white),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(fontSize: isMobile ? 11 : 13, color: Colors.white.withOpacity(0.9)),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            subValue,
            style: TextStyle(fontSize: isMobile ? 9.5 : 11, color: Colors.white.withOpacity(0.7)),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Merchant Revenue Bar Chart (Weekly — last 8 weeks)
// ---------------------------------------------------------------------------
class _RevenueChart extends StatelessWidget {
  final List<dynamic> revenueByMonth;
  final bool isDark;

  const _RevenueChart({required this.revenueByMonth, required this.isDark});

  static double? _td(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.toDouble();
    if (v is String) return double.tryParse(v);
    return null;
  }

  static int? _ti(dynamic v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v);
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final textColor = isDark ? Colors.white : AdminColors.lightTextPrimary;
    final gridColor = isDark ? Colors.white.withOpacity(0.05) : const Color(0xFFE2E8F0);

    final List<Map<String, dynamic>> months = revenueByMonth
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();

    double maxRevenue = 100;
    for (final m in months) {
      final rev = _td(m['revenue']) ?? 0;
      if (rev > maxRevenue) maxRevenue = rev;
    }
    final double yInterval = maxRevenue > 0 ? (maxRevenue / 4).ceilToDouble().toDouble() : 25.0;
    final double yMax = yInterval * 5;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isDark ? AdminColors.cardSurface : Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.bar_chart_rounded, color: Color(0xFF10B981), size: 20),
              const SizedBox(width: 8),
              Text(
                'Platform Revenue (Weekly)',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: textColor),
              ),
            ],
          ),
          const SizedBox(height: 24),
          if (months.isEmpty)
            SizedBox(
              height: 200,
              child: Center(
                child: Text('No revenue data yet', style: TextStyle(color: isDark ? Colors.white38 : Colors.grey)),
              ),
            )
          else
            SizedBox(
              height: 220,
              child: BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  maxY: yMax,
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: yInterval,
                    getDrawingHorizontalLine: (value) => FlLine(color: gridColor, strokeWidth: 1),
                  ),
                  titlesData: FlTitlesData(
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 52,
                        interval: yInterval,
                        getTitlesWidget: (value, meta) => Text(
                          value >= 1000 ? '\$${(value / 1000).toStringAsFixed(1)}K' : '\$${value.toInt()}',
                          style: TextStyle(color: isDark ? Colors.white38 : AdminColors.lightTextSecondary, fontSize: 11),
                        ),
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          final idx = value.toInt();
                          if (idx >= 0 && idx < months.length) {
                            return Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                months[idx]['label']?.toString() ?? '',
                                style: TextStyle(color: isDark ? Colors.white38 : AdminColors.lightTextSecondary, fontSize: 11),
                              ),
                            );
                          }
                          return const SizedBox();
                        },
                      ),
                    ),
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  ),
                  borderData: FlBorderData(show: false),
                  barGroups: months.asMap().entries.map((entry) {
                    final rev = _td(entry.value['revenue']) ?? 0;
                    return BarChartGroupData(
                      x: entry.key,
                      barRods: [
                        BarChartRodData(
                          toY: rev,
                          width: 26,
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                          gradient: const LinearGradient(
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                            colors: [Color(0xFF10B981), Color(0xFF34D399)],
                          ),
                        ),
                      ],
                      showingTooltipIndicators: rev > 0 ? [0] : [],
                    );
                  }).toList(),
                  barTouchData: BarTouchData(
                    touchTooltipData: BarTouchTooltipData(
                      tooltipRoundedRadius: 8,
                      getTooltipItem: (group, groupIdx, rod, rodIdx) {
                        final m = months[group.x.toInt()];
                        final orders = _ti(m['order_count']) ?? 0;
                        return BarTooltipItem(
                          '\$${rod.toY.toStringAsFixed(2)}\n$orders orders',
                          const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Top Merchants Card
// ---------------------------------------------------------------------------
class _TopMerchantsCard extends StatelessWidget {
  final List<dynamic> topMerchants;
  final bool isDark;

  const _TopMerchantsCard({required this.topMerchants, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final textColor = isDark ? Colors.white : AdminColors.lightTextPrimary;
    final subColor = isDark ? Colors.white54 : AdminColors.lightTextSecondary;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isDark ? AdminColors.cardSurface : Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.emoji_events_rounded, color: Color(0xFFF59E0B), size: 20),
              const SizedBox(width: 8),
              Text('Top Merchants', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: textColor)),
            ],
          ),
          const SizedBox(height: 16),
          if (topMerchants.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Center(child: Text('No merchants yet', style: TextStyle(color: subColor))),
            )
          else
            ...topMerchants.asMap().entries.map((entry) {
              final m = entry.value is Map ? Map<String, dynamic>.from(entry.value as Map) : <String, dynamic>{};
              final rank = entry.key + 1;
              final name = m['name']?.toString() ?? 'Unknown';
              final orders = (m['order_count'] is num) ? (m['order_count'] as num).toInt() : int.tryParse(m['order_count']?.toString() ?? '') ?? 0;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: rank <= 3
                            ? [const Color(0xFFF59E0B), const Color(0xFF94A3B8), const Color(0xFFCD7F32)][rank - 1].withOpacity(0.15)
                            : (isDark ? Colors.white10 : Colors.grey[100]!),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Center(
                        child: Text(
                          '#$rank',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: rank <= 3
                                ? [const Color(0xFFF59E0B), const Color(0xFF94A3B8), const Color(0xFFCD7F32)][rank - 1]
                                : subColor,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(name, style: TextStyle(fontWeight: FontWeight.w500, color: textColor), overflow: TextOverflow.ellipsis),
                    ),
                    Text('$orders orders', style: TextStyle(fontSize: 12, color: subColor)),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Quick Stats Row (products + operational info)
// ---------------------------------------------------------------------------
class _QuickStatsRow extends StatelessWidget {
  final Map<String, dynamic>? stats;
  final bool isDark;

  const _QuickStatsRow({required this.stats, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final textColor = isDark ? Colors.white : AdminColors.lightTextPrimary;
    final subColor = isDark ? Colors.white54 : AdminColors.lightTextSecondary;
    final cardBg = isDark ? AdminColors.cardSurface : Colors.white;
    final bool isMobile = MediaQuery.of(context).size.width < 600;

    final stat1 = _MiniStat(
      icon: Icons.inventory_2_rounded,
      label: 'Products',
      value: '${stats?['products']?['total'] ?? 0}',
      sub: '${stats?['products']?['active'] ?? 0} active',
      color: const Color(0xFF6366F1),
      cardBg: cardBg,
      textColor: textColor,
      subColor: subColor,
    );
    final stat2 = _MiniStat(
      icon: Icons.people_rounded,
      label: 'Active Merchants',
      value: '${stats?['merchants']?['active'] ?? 0}',
      sub: 'of ${stats?['merchants']?['total'] ?? 0} total',
      color: const Color(0xFF3B82F6),
      cardBg: cardBg,
      textColor: textColor,
      subColor: subColor,
    );
    final stat3 = _MiniStat(
      icon: Icons.local_shipping_rounded,
      label: 'Pending Orders',
      value: '${stats?['orders']?['pending'] ?? 0}',
      sub: 'need attention',
      color: const Color(0xFFEF4444),
      cardBg: cardBg,
      textColor: textColor,
      subColor: subColor,
    );

    return isMobile
        ? Column(
            children: [
              Row(
                children: [
                  Expanded(child: stat1),
                  const SizedBox(width: 12),
                  Expanded(child: stat2),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: stat3),
                ],
              ),
            ],
          )
        : Row(
            children: [
              Expanded(child: stat1),
              const SizedBox(width: 16),
              Expanded(child: stat2),
              const SizedBox(width: 16),
              Expanded(child: stat3),
            ],
          );
  }
}

class _MiniStat extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final String sub;
  final Color color;
  final Color cardBg;
  final Color textColor;
  final Color subColor;

  const _MiniStat({
    required this.icon,
    required this.label,
    required this.value,
    required this.sub,
    required this.color,
    required this.cardBg,
    required this.textColor,
    required this.subColor,
  });

  @override
  Widget build(BuildContext context) {
    final bool isMobile = MediaQuery.of(context).size.width < 600;
    return Container(
      padding: EdgeInsets.all(isMobile ? 12 : 20),
      decoration: BoxDecoration(color: cardBg, borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(isMobile ? 8 : 10),
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: isMobile ? 18 : 22),
          ),
          SizedBox(width: isMobile ? 10 : 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value, style: TextStyle(fontSize: isMobile ? 18 : 22, fontWeight: FontWeight.w700, color: textColor)),
                Text(label, style: TextStyle(fontSize: isMobile ? 11 : 12, fontWeight: FontWeight.w500, color: subColor), maxLines: 1, overflow: TextOverflow.ellipsis),
                Text(sub, style: TextStyle(fontSize: isMobile ? 10 : 11, color: subColor.withOpacity(0.7)), maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
