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

  @override
  Widget build(BuildContext context) {
    final status = product['status'] as String? ?? 'active';
    final statusColor = status == 'active' ? MerchantColors.success : Colors.grey;
    final statusKey = status == 'active' ? 'in_stock' : 'out_of_stock';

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
                    // Description
                    if (product['description'] != null && (product['description'] as String).isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        product['description'] as String,
                        style: TextStyle(
                          fontSize: 11,
                          color: isDark ? Colors.white54 : MerchantColors.lightTextSecondary,
                        ),
                        maxLines: 2,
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
                    const Spacer(),
                    if (!isSelectionMode)
                      Row(
                        children: [
                          Icon(Icons.inventory, size: 14, color: isDark ? Colors.white54 : MerchantColors.lightTextSecondary),
                          const SizedBox(width: 4),
                          Text(
                            '${context.tr('stock')}: ${product['inventory'] ?? 0}',
                            style: TextStyle(fontSize: 12, color: isDark ? Colors.white54 : MerchantColors.lightTextSecondary),
                          ),
                          const Spacer(),
                          if (onExport != null) ...[
                            IconButton(
                              icon: Icon(Icons.cloud_upload, size: 18, color: MerchantColors.primaryTeal),
                              onPressed: onExport,
                              tooltip: 'Export to Shopify/Wix',
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                            ),
                            const SizedBox(width: 8),
                          ],
                          IconButton(
                            icon: const Icon(Icons.edit, size: 18),
                            onPressed: onEdit,
                            tooltip: context.tr('edit'),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                          ),
                          const SizedBox(width: 8),
                          IconButton(
                            icon: const Icon(Icons.delete, size: 18, color: MerchantColors.error),
                            onPressed: onDelete,
                            tooltip: context.tr('delete'),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                          ),
                        ],
                      )
                    else
                      Row(
                        children: [
                          Icon(Icons.inventory, size: 14, color: isDark ? Colors.white54 : MerchantColors.lightTextSecondary),
                          const SizedBox(width: 4),
                          Text(
                            '${context.tr('stock')}: ${product['inventory'] ?? 0}',
                            style: TextStyle(fontSize: 12, color: isDark ? Colors.white54 : MerchantColors.lightTextSecondary),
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
