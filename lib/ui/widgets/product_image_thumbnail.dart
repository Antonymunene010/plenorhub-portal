import 'package:flutter/material.dart';

import '../../theme/merchant_theme.dart';

class ProductImageThumbnail extends StatelessWidget {
  const ProductImageThumbnail({
    super.key,
    required this.image,
    required this.isCover,
    required this.onSelectCover,
  });

  final Widget image;
  final bool isCover;
  final VoidCallback? onSelectCover;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: isCover,
      label: isCover ? 'Cover image' : 'Use image as cover',
      child: Tooltip(
        message: isCover ? 'Current cover' : 'Click to use as cover',
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onSelectCover,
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
                  if (isCover)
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
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
