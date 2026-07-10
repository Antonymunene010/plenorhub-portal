import 'package:flutter/material.dart';

/// Shared layout breakpoints for PlenorHub merchant / admin dashboards.
class Breakpoints {
  Breakpoints._();

  static const double mobile = 600;
  static const double tablet = 900;
  static const double desktop = 900;
  static const double wide = 1400;
}

enum ScreenSize { mobile, tablet, desktop, wide }

class AppSpacing {
  AppSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;

  static EdgeInsets pagePadding(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width < Breakpoints.mobile) {
      return const EdgeInsets.all(AppSpacing.lg);
    }
    if (width < Breakpoints.tablet) {
      return const EdgeInsets.all(AppSpacing.xl);
    }
    return const EdgeInsets.all(AppSpacing.xxl);
  }
}

extension ResponsiveContext on BuildContext {
  Size get screenSize => MediaQuery.sizeOf(this);

  double get screenWidth => screenSize.width;

  ScreenSize get layoutSize {
    final w = screenWidth;
    if (w < Breakpoints.mobile) return ScreenSize.mobile;
    if (w < Breakpoints.tablet) return ScreenSize.tablet;
    if (w < Breakpoints.wide) return ScreenSize.desktop;
    return ScreenSize.wide;
  }

  bool get isMobile => screenWidth < Breakpoints.mobile;

  bool get isTablet =>
      screenWidth >= Breakpoints.mobile && screenWidth < Breakpoints.tablet;

  bool get isDesktop => screenWidth >= Breakpoints.desktop;

  bool get isCompact => screenWidth < Breakpoints.tablet;

  bool get useDrawerNav => screenWidth < Breakpoints.mobile;

  bool get useExpandedSidebar => screenWidth >= Breakpoints.tablet;

  double dialogWidth({double preferred = 400}) {
    return (screenWidth - 48).clamp(280.0, preferred);
  }

  EdgeInsets get pagePadding => AppSpacing.pagePadding(this);
}
