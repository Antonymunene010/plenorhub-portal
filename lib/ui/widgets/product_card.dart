import 'package:flutter/material.dart';

import '../../services/localization_service.dart';
import '../../theme/merchant_theme.dart';

class ProductCard extends StatelessWidget {
  const ProductCard({
    super.key,
    required this.product,
    required this.isDark,
    required this.onEdit,
    required this.onDelete,
    this.onExport,
    this.isSelectionMode = false,
    this.isSelected = false,
    this.onSelectChanged,
    this.syncedOnShopify = false,
    this.syncedOnWix = false,
  });

  final Map<String, dynamic> product;
  final bool isDark;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback? onExport;
  final bool isSelectionMode;
  final bool isSelected;
  final ValueChanged<bool>? onSelectChanged;
  final bool syncedOnShopify;
  final bool syncedOnWix;

  static String _formatPrice(Map<String, dynamic> product) {
    final price = (product['fiat_price'] as num?)?.toStringAsFixed(2) 
        ?? (product['price'] as num?)?.toStringAsFixed(2) 
        ?? '0.00';
    final currency = (product['price_currency'] as String?) 
        ?? (product['fiat_currency'] as String?) 
        ?? 'USD';
    final symbol = _currencySymbol(currency);
    return '$symbol$price';
  }

  static String _currencySymbol(String code) {
    switch (code.toUpperCase()) {
      case 'CNY': case 'JPY': return '¥';
      case 'EUR': return '€';
      case 'GBP': return '£';
      case 'AUD': return 'A\$';
      case 'MYR': return 'RM ';
      case 'SGD': return 'S\$';
      case 'KRW': return '₩';
      case 'INR': return '₹';
      case 'KES': return 'KSh ';
      default: return '\$';
    }
  }

  List<String> get _channelKeys {
    final raw = product['channel_keys'];
    if (raw is! List) return const [];
    return raw.map((e) => e.toString()).where((e) => e.isNotEmpty).toList();
  }

  @override
  Widget build(BuildContext context) {
    final inventory = (product['inventory'] as num?)?.toInt() ?? 0;
    final rawStatus = product['status'] as String? ?? 'active';
    final isOutOfStock = inventory <= 0 || rawStatus == 'out_of_stock';
    final statusColor = !isOutOfStock && rawStatus == 'active' ? MerchantColors.success : Colors.grey;
    final statusKey = !isOutOfStock && rawStatus == 'active' ? 'in_stock' : 'out_of_stock';
    final channelKeys = _channelKeys;

    return GestureDetector(
      onTap: isSelectionMode ? () => onSelectChanged?.call(!isSelected) : null,
      child: Container(
        decoration: BoxDecoration(
          color: isSelected
              ? MerchantColors.primaryTeal.withOpacity(0.2)
              : (isDark
                  ? MerchantColors.primaryTeal.withOpacity(0.08)
                  : MerchantColors.primaryTeal.withOpacity(0.06)),
          borderRadius: BorderRadius.circular(16),
          border: isSelected
              ? Border.all(color: MerchantColors.primaryTeal, width: 2)
              : null,
          boxShadow: [
            BoxShadow(
              color: MerchantColors.primaryTeal.withOpacity(0.08),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image with selection checkbox and sync badges
            Stack(
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                  child: AspectRatio(
                    aspectRatio: 16 / 9,
                    child: product['image_url'] != null && (product['image_url'] as String).isNotEmpty
                        ? Image.network(product['image_url'] as String, fit: BoxFit.cover)
                        : Container(
                            color: isDark ? Colors.white10 : MerchantColors.lightBorder,
                            child: Icon(Icons.image, size: 48, color: isDark ? Colors.white24 : Colors.black12),
                          ),
                  ),
                ),
                // Selection checkbox
                if (isSelectionMode)
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(4),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.2),
                            blurRadius: 4,
                          ),
                        ],
                      ),
                      child: SizedBox(
                        width: 24,
                        height: 24,
                        child: Checkbox(
                          value: isSelected,
                          onChanged: (v) => onSelectChanged?.call(v ?? false),
                          activeColor: MerchantColors.primaryTeal,
                          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                      ),
                    ),
                  ),
                // Sync status badges
                if (syncedOnShopify || syncedOnWix)
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (syncedOnShopify)
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: const Color(0xFF95BF47),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Icon(Icons.shopping_bag, size: 14, color: Colors.white),
                          ),
                        if (syncedOnShopify && syncedOnWix) const SizedBox(width: 4),
                        if (syncedOnWix)
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: const Color(0xFF0C6EFC),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Icon(Icons.web, size: 14, color: Colors.white),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
            // Content
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product['name'] as String? ?? 'Unnamed',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (product['sku'] != null && (product['sku'] as String).isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        'SKU: ${product['sku']}',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                          color: isDark ? Colors.white38 : Colors.grey[600],
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    // Description
                    if (product['description'] != null && (product['description'] as String).isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        product['description'] as String,
                        style: TextStyle(
                          fontSize: 11,
                          color: isDark ? Colors.white54 : MerchantColors.lightTextSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Text(
                          _formatPrice(product),
                          style: TextStyle(
                            color: MerchantColors.primaryTeal,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: statusColor.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            context.tr(statusKey).toUpperCase(),
                            style: TextStyle(fontSize: 9, fontWeight: FontWeight.w600, color: statusColor),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    if (channelKeys.isEmpty)
                      Text(
                        'Hidden from all apps',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: MerchantColors.warning,
                        ),
                      )
                    else
                      Wrap(
                        spacing: 4,
                        runSpacing: 2,
                        children: [
                          ...channelKeys.take(3).map((key) {
                            final label = switch (key) {
                              'bigk' => 'BigK',
                              'kincore' => 'Kincore',
                              'shuyi' => 'Shuyi',
                              'numforlife' => 'NumForLife',
                              _ => key,
                            };
                            return Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: MerchantColors.primaryTeal.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                label,
                                style: TextStyle(
                                  fontSize: 9,
                                  fontWeight: FontWeight.w600,
                                  color: MerchantColors.primaryTeal,
                                ),
                              ),
                            );
                          }),
                          if (channelKeys.length > 3)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: (isDark ? Colors.white : Colors.black).withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                '+${channelKeys.length - 3}',
                                style: TextStyle(
                                  fontSize: 9,
                                  fontWeight: FontWeight.w600,
                                  color: isDark ? Colors.white70 : MerchantColors.lightTextSecondary,
                                ),
                              ),
                            ),
                        ],
                      ),
                    const Spacer(),
                    if (!isSelectionMode)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.inventory_2_outlined,
                                  size: 12,
                                  color: inventory <= 0
                                      ? MerchantColors.error
                                      : (isDark ? Colors.white54 : MerchantColors.lightTextSecondary),
                                ),
                                const SizedBox(width: 3),
                                Flexible(
                                  child: Text(
                                    '${context.tr('stock')}: $inventory',
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: inventory <= 0
                                          ? MerchantColors.error
                                          : (isDark ? Colors.white54 : MerchantColors.lightTextSecondary),
                                      fontWeight: inventory <= 0 ? FontWeight.w600 : FontWeight.normal,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (onExport != null)
                                InkWell(
                                  onTap: onExport,
                                  borderRadius: BorderRadius.circular(4),
                                  child: Padding(
                                    padding: const EdgeInsets.all(2),
                                    child: Icon(Icons.cloud_upload_outlined, size: 16, color: MerchantColors.primaryTeal),
                                  ),
                                ),
                              InkWell(
                                onTap: onEdit,
                                borderRadius: BorderRadius.circular(4),
                                child: Padding(
                                  padding: const EdgeInsets.all(2),
                                  child: Icon(Icons.edit_outlined, size: 16, color: isDark ? Colors.white70 : Colors.black54),
                                ),
                              ),
                              InkWell(
                                onTap: onDelete,
                                borderRadius: BorderRadius.circular(4),
                                child: const Padding(
                                  padding: EdgeInsets.all(2),
                                  child: Icon(Icons.delete_outline, size: 16, color: MerchantColors.error),
                                ),
                              ),
                            ],
                          ),
                        ],
                      )
                    else
                      Row(
                        children: [
                          Icon(
                            Icons.inventory_2_outlined,
                            size: 12,
                            color: inventory <= 0
                                ? MerchantColors.error
                                : (isDark ? Colors.white54 : MerchantColors.lightTextSecondary),
                          ),
                          const SizedBox(width: 3),
                          Text(
                            '${context.tr('stock')}: $inventory',
                            style: TextStyle(
                              fontSize: 10,
                              color: inventory <= 0
                                  ? MerchantColors.error
                                  : (isDark ? Colors.white54 : MerchantColors.lightTextSecondary),
                              fontWeight: inventory <= 0 ? FontWeight.w600 : FontWeight.normal,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
