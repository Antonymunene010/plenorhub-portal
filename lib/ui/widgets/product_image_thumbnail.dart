import 'package:flutter/material.dart';

import '../../theme/merchant_theme.dart';

class ProductImageThumbnail extends StatelessWidget {
  const ProductImageThumbnail({
    super.key,
    required this.image,
    required this.isCover,
    required this.onSelectCover,
    this.onEdit,
    this.isUploading = false,
    this.uploadProgress = 0.0,
  });

  final Widget image;
  final bool isCover;
  final VoidCallback? onSelectCover;
  final VoidCallback? onEdit;
  final bool isUploading;
  final double uploadProgress;

  @override
  Widget build(BuildContext context) {
    final percent = (uploadProgress * 100).clamp(0, 100).toInt();

    return Semantics(
      button: true,
      selected: isCover,
      label: isCover ? 'Cover image' : 'Use image as cover',
      child: Tooltip(
        message: isUploading
            ? 'Uploading ($percent%)'
            : (isCover ? 'Current cover' : 'Click to use as cover'),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: isUploading ? null : onSelectCover,
            child: SizedBox(
              width: 100,
              height: 100,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  image,
                  IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isCover
                              ? MerchantColors.primaryTeal
                              : Theme.of(context).dividerColor,
                          width: isCover ? 3 : 1,
                        ),
                      ),
                    ),
                  ),
                  if (isCover && !isUploading)
                    Positioned(
                      left: 5,
                      bottom: 5,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: MerchantColors.primaryTeal,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'Cover',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  if (onEdit != null && !isUploading)
                    Positioned(
                      right: 4,
                      top: 4,
                      child: Tooltip(
                        message: 'Crop / Rescale',
                        child: Material(
                          color: Colors.black.withValues(alpha: 0.65),
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: onEdit,
                            child: const Padding(
                              padding: EdgeInsets.all(4),
                              child: Icon(
                                Icons.crop,
                                size: 14,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (isUploading)
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.68),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text(
                            'Uploading...',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: uploadProgress > 0 ? uploadProgress.clamp(0.0, 1.0) : null,
                              minHeight: 5,
                              backgroundColor: Colors.white24,
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                MerchantColors.primaryTeal,
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '$percent%',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 10,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
