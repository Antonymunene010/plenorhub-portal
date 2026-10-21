import 'dart:typed_data';

import 'package:flutter/material.dart';

class VariantDraft {
  VariantDraft({
    this.id,
    required this.size,
    required this.color,
    String? sku,
    double priceAdjustment = 0,
    int stock = 0,
    bool isActive = true,
    Map<String, String>? customAttributes,
  })  : skuController = TextEditingController(text: sku ?? ''),
        priceAdjustmentController = TextEditingController(text: priceAdjustment.toString()),
        stockController = TextEditingController(text: stock.toString()),
        isActive = isActive,
        customAttributes = customAttributes ?? {};

  String? id;
  final String size;
  final String color;
  bool isActive;
  final Map<String, String> customAttributes;

  final TextEditingController skuController;
  final TextEditingController priceAdjustmentController;
  final TextEditingController stockController;

  String get displayName {
    final parts = <String>[];
    // Include custom attributes in display name
    for (final entry in customAttributes.entries) {
      if (entry.value.trim().isNotEmpty) {
        parts.add(entry.value.trim());
      }
    }
    // Fallback to size/color if no custom attributes
    if (parts.isEmpty) {
      if (color.trim().isNotEmpty) parts.add(color.trim());
      if (size.trim().isNotEmpty) parts.add(size.trim());
    }
    return parts.isEmpty ? 'Default' : parts.join(' - ');
  }

  Map<String, dynamic> get attributes {
    final attrs = <String, dynamic>{};
    // Add custom attributes (lowercase keys for consistency)
    for (final entry in customAttributes.entries) {
      if (entry.value.trim().isNotEmpty) {
        attrs[entry.key.toLowerCase()] = entry.value.trim();
      }
    }
    // Add size/color if present and not in custom attributes
    if (size.trim().isNotEmpty && !attrs.containsKey('size')) {
      attrs['size'] = size.trim();
    }
    if (color.trim().isNotEmpty && !attrs.containsKey('color')) {
      attrs['color'] = color.trim();
    }
    return attrs;
  }

  void dispose() {
    skuController.dispose();
    priceAdjustmentController.dispose();
    stockController.dispose();
  }
}

class ImageDraft {
  ImageDraft({
    this.url,
    this.bytes,
    this.name,
    this.isUploading = false,
    this.uploadProgress = 0.0,
  });

  final String? url;
  final Uint8List? bytes;
  final String? name;
  bool isUploading;
  double uploadProgress;
}

String _imageBasename(String url) {
  final uri = Uri.tryParse(url);
  final segments = uri?.pathSegments ?? const [];
  if (segments.isNotEmpty && segments.last.isNotEmpty) {
    return segments.last.toLowerCase();
  }
  return url.toLowerCase();
}

List<ImageDraft> productImageDrafts(Map<String, dynamic>? product) {
  final urls = <String>[];
  final seenBasenames = <String>{};

  final cover = product?['image_url']?.toString().trim();
  if (cover != null && cover.isNotEmpty) {
    urls.add(cover);
    final base = _imageBasename(cover);
    if (base.isNotEmpty && base != 'file.jpg') {
      seenBasenames.add(base);
    }
  }

  for (final item in (product?['images'] as List?) ?? const []) {
    final url = (item as Map?)?['url']?.toString().trim();
    if (url == null || url.isEmpty) continue;
    final base = _imageBasename(url);
    final isGeneric = base.isEmpty || base == 'file.jpg';
    if (isGeneric) {
      if (!urls.contains(url)) urls.add(url);
    } else {
      if (seenBasenames.contains(base)) {
        final existingIdx = urls.indexWhere((u) => _imageBasename(u) == base);
        if (existingIdx != -1 && url.contains('res.cloudinary.com') && !urls[existingIdx].contains('res.cloudinary.com')) {
          urls[existingIdx] = url;
        }
      } else {
        seenBasenames.add(base);
        urls.add(url);
      }
    }
  }

  return urls.map((url) => ImageDraft(url: url)).toList();
}

// Cover-first ordering is shared with the catalog API and newly uploaded images.
void selectCoverImage(List<ImageDraft> images, int index) {
  if (index == 0) return;
  images.insert(0, images.removeAt(index));
}

String productEditorStatus(Map<String, dynamic>? product) {
  final status = product?['status']?.toString() ?? 'active';
  if (status == 'inactive') return 'draft';
  return const ['active', 'out_of_stock', 'draft', 'archived'].contains(status)
      ? status
      : 'draft';
}

/// Category-specific variant options - MUST match CategorySeeder.php categories
const categoryVariantConfig = <String, Map<String, List<String>>>{
  'fashion': {
    'Size': ['XS', 'S', 'M', 'L', 'XL', 'XXL'],
    'Color': ['Black', 'White', 'Red', 'Blue', 'Green', 'Yellow', 'Brown', 'Grey'],
    'Material': ['Cotton', 'Polyester', 'Wool', 'Silk', 'Leather'],
  },
  'electronics': {
    'Storage': ['32GB', '64GB', '128GB', '256GB', '512GB', '1TB'],
    'Color': ['Black', 'White', 'Silver', 'Gold', 'Blue'],
    'RAM': ['4GB', '8GB', '16GB', '32GB'],
  },
  'food': {
    'Weight': ['100g', '250g', '500g', '1kg'],
    'Flavor': ['Original', 'Spicy', 'Sweet', 'Mild'],
  },
  'home_living': {
    'Size': ['Small', 'Medium', 'Large', 'Extra Large'],
    'Color': ['Black', 'White', 'Beige', 'Grey', 'Brown'],
    'Material': ['Wood', 'Metal', 'Plastic', 'Fabric', 'Glass'],
  },
  'sports_fitness': {
    'Size': ['XS', 'S', 'M', 'L', 'XL', 'XXL'],
    'Color': ['Black', 'White', 'Red', 'Blue', 'Green', 'Orange'],
  },
  'beauty_health': {
    'Size': ['Travel', 'Regular', 'Large'],
    'Type': ['Cream', 'Serum', 'Oil', 'Spray', 'Powder'],
  },
  'beauty': {
    'Size': ['Travel', 'Regular', 'Large'],
    'Type': ['Cream', 'Serum', 'Oil', 'Spray', 'Powder'],
  },
  'travel': {
    'Duration': ['1-3 Days', '4-7 Days', '1 Week+'],
    'Type': ['Tour', 'Adventure', 'Relaxation', 'Cultural'],
  },
  'gift_cards': {
    'Value': ['\$50', '\$100', '\$250', '\$500', '\$1000'],
    'Type': ['Digital', 'Physical'],
  },
};
