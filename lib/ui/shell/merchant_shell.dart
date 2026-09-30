import 'package:flutter/material.dart';

import '../../config/app_mode.dart';

import '../../services/localization_service.dart';
import '../../services/merchant_auth_service.dart';
import '../../services/merchant_api.dart';
import '../../services/settings_service.dart';
import '../../theme/breakpoints.dart';
import '../../theme/merchant_theme.dart';
import '../screens/admin_dashboard_screen.dart';
import '../screens/admin_merchants_screen.dart';
import '../screens/admin_applications_screen.dart';
import '../screens/admin_categories_screen.dart';
import '../screens/admin_shipments_screen.dart';
import '../screens/admin_products_screen.dart';
import '../screens/admin_orders_screen.dart';
import '../screens/admin_payouts_screen.dart';
import '../screens/admin_settings_screen.dart';
import '../screens/dashboard_screen.dart';
import '../screens/products_screen.dart';
import '../screens/orders_screen.dart';
import '../screens/settings_screen.dart';
import '../screens/staff_management_screen.dart';
import '../screens/merchant_disputes_screen.dart';
import '../screens/admin_disputes_screen.dart';
import '../screens/admin_users_screen.dart';
import '../widgets/desktop_experience_banner.dart';

class MerchantShell extends StatefulWidget {
  const MerchantShell({
    super.key,
    this.onLogout,
    required this.themeMode,
    required this.onThemeModeChanged,
  });

  final VoidCallback? onLogout;
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;

  @override
  State<MerchantShell> createState() => _MerchantShellState();
}

class _MerchantShellState extends State<MerchantShell> {
  int _selectedIndex = 0;
  String? _ordersStatusFilter;
  bool _isLanguageExpanded = false;
  bool _isAdminMode = false; // For PlenorHub admin role switching
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final _authService = MerchantAuthService();
  final _api = MerchantApi.instance;
  bool _storeSetupComplete = true;
  List<String> _missingStoreFields = [];
  String? _profileName;

  IconData _themeIconForMode(ThemeMode mode) {
    return switch (mode) {
      ThemeMode.system => Icons.brightness_auto_outlined,
      ThemeMode.light => Icons.light_mode_outlined,
      ThemeMode.dark => Icons.dark_mode_outlined,
    };
  }

  String _themeLabelForMode(BuildContext context, ThemeMode mode) {
    return switch (mode) {
      ThemeMode.system => 'System',
      ThemeMode.light => context.tr('light_mode'),
      ThemeMode.dark => context.tr('dark_mode'),
    };
  }

  Widget _buildThemeModeMenu(bool isDark, SettingsService settings) {
    final color = isDark ? MerchantColors.darkTextSecondary : MerchantColors.lightTextSecondary;

    return PopupMenuButton<ThemeMode>(
      tooltip: 'Theme',
      onSelected: widget.onThemeModeChanged,
      itemBuilder: (context) => ThemeMode.values
          .map(
            (mode) => PopupMenuItem<ThemeMode>(
              value: mode,
              child: Row(
                children: [
                  if (settings.themeMode == mode)
                    const Icon(Icons.check, size: 18)
                  else
                    const SizedBox(width: 18),
                  const SizedBox(width: 8),
                  Icon(_themeIconForMode(mode), size: 18),
                  const SizedBox(width: 8),
                  Text(_themeLabelForMode(context, mode)),
                ],
              ),
            ),
          )
          .toList(),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Icon(_themeIconForMode(settings.themeMode), color: color, size: 20),
            const SizedBox(width: 12),
            Expanded(child: Text(_themeLabelForMode(context, settings.themeMode), style: TextStyle(color: color))),
            Icon(Icons.expand_more, color: color, size: 20),
          ],
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    // Set mode based on compile-time APP_MODE flag
    _isAdminMode = AppModeConfig.isAdmin;
    _loadStoreSetupStatus();
  }

  Future<void> _loadStoreSetupStatus() async {
    try {
      final profile = await _api.fetchProfile();
      final profileName = profile['name'] as String?;
      if (profileName != null && profileName.trim().isNotEmpty) {
        await _authService.updateSession(storeName: profileName.trim());
      }
      if (!mounted) return;
      setState(() {
        _storeSetupComplete = profile['store_setup_complete'] as bool? ?? true;
        _missingStoreFields = ((profile['missing_store_fields'] as List?) ?? const []).map((e) => e.toString()).toList();
        _profileName = profileName;
      });
    } catch (_) {}
  }

  String _formatMissingField(String field) {
    const labels = {
      'description': 'description',
      'phone': 'phone',
      'contact_person': 'contact person',
      'city': 'city',
      'categories': 'categories',
      'name': 'store name',
    };
    return labels[field] ?? field.replaceAll('_', ' ');
  }

  Widget _buildStoreSetupBanner(bool isDark) {
    if (_storeSetupComplete || _isAdminMode) return const SizedBox.shrink();

    final bool isMobile = MediaQuery.of(context).size.width < 600;

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.storefront_outlined, color: Colors.orange),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                _missingStoreFields.isEmpty
                    ? 'Complete your store profile before posting products.'
                    : 'Complete your store profile before posting products: ${_missingStoreFields.map(_formatMissingField).join(', ')}',
                style: TextStyle(color: isDark ? Colors.white : MerchantColors.lightTextPrimary),
              ),
            ),
          ],
        ),
        if (isMobile) ...[
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => _navigateToPage(4),
              child: const Text('Complete Store Details'),
            ),
          ),
        ],
      ],
    );

    return Container(
      width: double.infinity,
      margin: EdgeInsets.fromLTRB(isMobile ? 12 : 24, 16, isMobile ? 12 : 24, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.orange.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.orange.withValues(alpha: 0.35)),
      ),
      child: isMobile
          ? content
          : Row(
              children: [
                Expanded(child: content),
                const SizedBox(width: 12),
                FilledButton(
                  onPressed: () => _navigateToPage(4),
                  child: const Text('Complete Store Details'),
                ),
              ],
            ),
    );
  }

  List<_NavItem> _getDestinations(BuildContext context) {
    final session = _authService.currentSession;
    final isAdmin = session?.role == 'merchant_admin';
    
    // Admin build — show platform-wide management nav
    if (AppModeConfig.isAdmin) {
      final items = <_NavItem>[
        _NavItem(
          icon: Icons.dashboard_outlined,
          selectedIcon: Icons.dashboard,
          labelKey: 'dashboard',
          pageIndex: 0,
        ),
      ];

      if (session?.canViewMerchants ?? false) {
        items.add(_NavItem(
          icon: Icons.store_outlined,
          selectedIcon: Icons.store,
          labelKey: 'merchants',
          pageIndex: 10,
        ));
      }

      if (session?.canManageApplications ?? false) {
        items.add(_NavItem(
          icon: Icons.pending_actions_outlined,
          selectedIcon: Icons.pending_actions,
          labelKey: 'applications',
          pageIndex: 11,
        ));
      }

      if (session?.canManageCategories ?? false) {
        items.add(_NavItem(
          icon: Icons.category_outlined,
          selectedIcon: Icons.category,
          labelKey: 'categories',
          pageIndex: 14,
        ));
      }

      if (session?.canViewProducts ?? false) {
        items.add(_NavItem(
          icon: Icons.inventory_2_outlined,
          selectedIcon: Icons.inventory_2,
          labelKey: 'products',
          pageIndex: 12,
        ));
      }

      if (session?.canViewOrders ?? false) {
        items.add(_NavItem(
          icon: Icons.shopping_bag_outlined,
          selectedIcon: Icons.shopping_bag,
          labelKey: 'orders',
          pageIndex: 13,
        ));
      }

      if (session?.canViewShipments ?? false) {
        items.add(_NavItem(
          icon: Icons.local_shipping_outlined,
          selectedIcon: Icons.local_shipping,
          labelKey: 'shipments',
          pageIndex: 15,
        ));
      }

      if ((session?.canApprovePayouts ?? false) || (session?.canViewFinanceAnalytics ?? false)) {
        items.add(_NavItem(
          icon: Icons.payments_outlined,
          selectedIcon: Icons.payments,
          labelKey: 'payouts',
          pageIndex: 17,
        ));
      }

      if (session?.canResolveDisputes ?? false) {
        items.add(_NavItem(
          icon: Icons.gavel_outlined,
          selectedIcon: Icons.gavel,
          labelKey: 'disputes',
          pageIndex: 18,
        ));
      }

      if ((session?.canViewAdmins ?? false) || (session?.canManageAdmins ?? false)) {
        items.add(_NavItem(
          icon: Icons.admin_panel_settings_outlined,
          selectedIcon: Icons.admin_panel_settings,
          labelKey: 'admin_users',
          pageIndex: 19,
        ));
      }

      if (session?.canManageSettings ?? false) {
        items.add(_NavItem(
          icon: Icons.settings_outlined,
          selectedIcon: Icons.settings,
          labelKey: 'settings',
          pageIndex: 16,
        ));
      }

      return items;
    }
    
    // Regular merchant navigation
    final items = <_NavItem>[
      // Dashboard - always visible
      _NavItem(
        icon: Icons.dashboard_outlined,
        selectedIcon: Icons.dashboard,
        labelKey: 'dashboard',
        pageIndex: 0,
      ),
    ];
    
    // Products - require products:read permission (or admin)
    if (isAdmin || (session?.hasPermission('products:read') ?? false)) {
      items.add(_NavItem(
        icon: Icons.inventory_2_outlined,
        selectedIcon: Icons.inventory_2,
        labelKey: 'products',
        pageIndex: 1,
      ));
    }
    
    // Orders - require orders:read permission (or admin)
    if (isAdmin || (session?.hasPermission('orders:read') ?? false)) {
      items.add(_NavItem(
        icon: Icons.shopping_bag_outlined,
        selectedIcon: Icons.shopping_bag,
        labelKey: 'orders',
        pageIndex: 2,
      ));

      items.add(_NavItem(
        icon: Icons.gavel_outlined,
        selectedIcon: Icons.gavel,
        labelKey: 'disputes',
        pageIndex: 5,
      ));
    }
    
    // Staff - require staff:manage permission (or admin)
    if (isAdmin || (session?.hasPermission('staff:manage') ?? false)) {
      items.add(_NavItem(
        icon: Icons.people_outlined,
        selectedIcon: Icons.people,
        labelKey: 'staff',
        pageIndex: 3,
      ));
    }
    
    // Settings - require settings:read permission (or admin)
    if (isAdmin || (session?.hasPermission('settings:read') ?? false)) {
      items.add(_NavItem(
        icon: Icons.settings_outlined,
        selectedIcon: Icons.settings,
        labelKey: 'settings',
        pageIndex: 4,
      ));
    }
    
    return items;
  }

  void _navigateToOrdersWithFilter(String status) {
    setState(() {
      _ordersStatusFilter = status;
      _selectedIndex = 2; // Orders screen index
    });
  }

  Widget _buildPage(int pageIndex) {
    switch (pageIndex) {
      case 0:
        // Dashboard — admin build gets admin dashboard
        if (AppModeConfig.isAdmin) {
          return const AdminDashboardScreen();
        }
        return MerchantDashboardScreen(
          onViewAllOrders: () => _navigateToPage(2),
          onViewOrdersByStatus: _navigateToOrdersWithFilter,
        );
      case 1:
        return const MerchantProductsScreen();
      case 2:
        return MerchantOrdersScreen(
          key: ValueKey(_ordersStatusFilter ?? 'all'),
          initialStatusFilter: _ordersStatusFilter,
          onFilterCleared: () => _ordersStatusFilter = null,
        );
      case 3:
        return const StaffManagementScreen();
      case 4:
        return MerchantSettingsScreen(onProfileSaved: _loadStoreSetupStatus);
      case 5:
        return const MerchantDisputesScreen();
      // PlenorHub Admin screens
      case 10:
        return const AdminMerchantsScreen();
      case 11:
        return const AdminApplicationsScreen();
      case 12:
        return const AdminProductsScreen();
      case 13:
        return const AdminOrdersScreen();
      case 14:
        return const AdminCategoriesScreen();
      case 15:
        return const AdminShipmentsScreen();
      case 17:
        return const AdminPayoutsScreen();
      case 16:
        return const AdminEmailSettingsScreen();
      case 18:
        return const AdminDisputesScreen();
      case 19:
        if (!(_authService.currentSession?.canManageAdmins ?? false)) {
          return const Center(
            child: Text('Access Denied: You do not have permission to manage admin users.'),
          );
        }
        return const AdminUsersScreen();
      default:
        return const SizedBox.shrink();
    }
  }
  
  void _navigateToPage(int pageIndex) {
    final destinations = _getDestinations(context);
    final navIndex = destinations.indexWhere((d) => d.pageIndex == pageIndex);
    if (navIndex >= 0) {
      setState(() => _selectedIndex = navIndex);
    }
  }

  void _selectNav(int index) {
    setState(() => _selectedIndex = index);
    if (_scaffoldKey.currentState?.isDrawerOpen ?? false) {
      Navigator.of(context).pop();
    }
  }

  Widget _buildExpandedSidebar(
    List<_NavItem> destinations,
    bool isDark,
    SettingsService settings,
    MerchantSession? session,
  ) {
    return Container(
      width: 240,
      color: isDark ? MerchantColors.darkSurface : MerchantColors.lightSurface,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.asset(
                      'assets/images/plenorhub_symbol.png',
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _profileName?.isNotEmpty == true
                            ? _profileName!
                            : (session?.name ?? 'Merchant'),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        AppModeConfig.isAdmin
                            ? 'Admin Portal'
                            : context.tr('merchant_portal'),
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark
                              ? MerchantColors.darkTextSecondary
                              : MerchantColors.lightTextSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
              children: [
                for (var i = 0; i < destinations.length; i++)
                  _buildNavItem(i, isDark, destinations),
              ],
            ),
          ),
          const Divider(height: 1),
          _buildBottomProfileSection(isDark, settings, session),
        ],
      ),
    );
  }

  Widget _buildCompactRail(
    List<_NavItem> destinations,
    bool isDark,
    SettingsService settings,
  ) {
    return Container(
      width: 72,
      color: isDark ? MerchantColors.darkSurface : MerchantColors.lightSurface,
      child: Column(
        children: [
          const SizedBox(height: 16),
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.asset(
                'assets/images/plenorhub_symbol.png',
                fit: BoxFit.contain,
              ),
            ),
          ),
          const SizedBox(height: 24),
          Expanded(
            child: ListView(
              children: [
                for (var i = 0; i < destinations.length; i++)
                  _buildCompactNavItem(i, isDark, destinations),
              ],
            ),
          ),
          PopupMenuButton<String>(
            tooltip: context.tr('language'),
            onSelected: (lang) => settings.setLanguage(lang),
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'en',
                child: Row(
                  children: [
                    if (settings.locale.languageCode == 'en')
                      const Icon(Icons.check, size: 18),
                    const SizedBox(width: 8),
                    const Text('English'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'zh',
                child: Row(
                  children: [
                    if (settings.locale.languageCode == 'zh')
                      const Icon(Icons.check, size: 18),
                    const SizedBox(width: 8),
                    const Text('中文'),
                  ],
                ),
              ),
            ],
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Icon(
                Icons.language,
                color: isDark
                    ? MerchantColors.darkTextSecondary
                    : MerchantColors.lightTextSecondary,
              ),
            ),
          ),
          PopupMenuButton<ThemeMode>(
            tooltip: 'Theme',
            onSelected: widget.onThemeModeChanged,
            itemBuilder: (context) => ThemeMode.values
                .map(
                  (mode) => PopupMenuItem<ThemeMode>(
                    value: mode,
                    child: Row(
                      children: [
                        if (settings.themeMode == mode)
                          const Icon(Icons.check, size: 18)
                        else
                          const SizedBox(width: 18),
                        const SizedBox(width: 8),
                        Icon(_themeIconForMode(mode), size: 18),
                        const SizedBox(width: 8),
                        Text(_themeLabelForMode(context, mode)),
                      ],
                    ),
                  ),
                )
                .toList(),
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Icon(
                _themeIconForMode(settings.themeMode),
                color: isDark
                    ? MerchantColors.darkTextSecondary
                    : MerchantColors.lightTextSecondary,
              ),
            ),
          ),
          IconButton(
            onPressed: () => _showChangePasswordDialog(context),
            icon: Icon(
              Icons.lock_reset,
              color: isDark
                  ? MerchantColors.darkTextSecondary
                  : MerchantColors.lightTextSecondary,
            ),
            tooltip: 'Change Password',
          ),
          IconButton(
            onPressed: widget.onLogout,
            icon: Icon(
              Icons.logout,
              color: MerchantColors.error.withValues(alpha: 0.8),
            ),
            tooltip: context.tr('sign_out'),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  void _showEditProfileDialog(BuildContext context) {
    final session = MerchantAuthService().currentSession;
    final nameController = TextEditingController(text: session?.name ?? '');
    final emailController = TextEditingController(text: session?.email ?? '');
    final formKey = GlobalKey<FormState>();
    bool isSaving = false;
    String? errorMessage;

    showDialog(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Row(
            children: [
              Icon(Icons.edit_outlined),
              SizedBox(width: 8),
              Text('Edit Personal Profile'),
            ],
          ),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Update your account name and email address. This will update your login credentials.',
                    style: TextStyle(fontSize: 13, color: Colors.grey),
                  ),
                  const SizedBox(height: 16),
                  if (errorMessage != null) ...[
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.red.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        errorMessage!,
                        style: const TextStyle(color: Colors.red, fontSize: 13),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextFormField(
                    controller: nameController,
                    decoration: const InputDecoration(
                      labelText: 'Full Name',
                      prefixIcon: Icon(Icons.person_outline),
                      border: OutlineInputBorder(),
                    ),
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) {
                        return 'Name is required';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: emailController,
                    decoration: const InputDecoration(
                      labelText: 'Account Email',
                      prefixIcon: Icon(Icons.email_outlined),
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.emailAddress,
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) {
                        return 'Email is required';
                      }
                      if (!RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(val.trim())) {
                        return 'Enter a valid email address';
                      }
                      return null;
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: isSaving ? null : () => Navigator.pop(dialogCtx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: isSaving
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      setDialogState(() {
                        isSaving = true;
                        errorMessage = null;
                      });
                      try {
                        final newName = nameController.text.trim();
                        final newEmail = emailController.text.trim();
                        await _api.updateUserProfile(
                          name: newName,
                          email: newEmail,
                        );
                        await _authService.updateSession(
                          name: newName,
                          email: newEmail,
                        );
                        if (!dialogCtx.mounted) return;
                        Navigator.pop(dialogCtx);
                        if (mounted) {
                          setState(() {});
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Profile updated successfully'),
                              backgroundColor: Colors.green,
                            ),
                          );
                        }
                      } catch (e) {
                        setDialogState(() {
                          isSaving = false;
                          errorMessage = e.toString().replaceFirst('Exception: ', '');
                        });
                      }
                    },
              child: isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Text('Save Changes'),
            ),
          ],
        ),
      ),
    );
  }

  void _showProfileDialog(BuildContext context) {
    final session = MerchantAuthService().currentSession;
    final theme = Theme.of(context);
    final isStaff = session?.isMerchantStaff == true;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.2),
              child: Icon(
                isStaff ? Icons.badge_outlined : Icons.person,
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    session?.name ?? 'Admin Profile',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    session?.email ?? 'admin@plenorhub.com',
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
            ),
          ],
        ),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!_isAdminMode) ...[
                const SizedBox(height: 4),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.storefront_outlined, size: 16, color: Colors.grey),
                          SizedBox(width: 6),
                          Text(
                            'STORE DETAILS',
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 0.5, color: Colors.grey),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        session?.storeName ?? _profileName ?? 'Store',
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                      ),
                      if (session?.storeEmail != null && session!.storeEmail!.isNotEmpty)
                        Text(
                          session.storeEmail!,
                          style: const TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
              ],
              const Divider(),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.badge_outlined),
                title: const Text('Role', style: TextStyle(fontSize: 12, color: Colors.grey)),
                subtitle: Text(
                  isStaff
                      ? 'Merchant Staff'
                      : (session?.role == 'merchant_admin' ? 'Merchant Admin' : (session?.role ?? 'PlenorHub Admin')),
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.email_outlined),
                title: const Text('Account Email', style: TextStyle(fontSize: 12, color: Colors.grey)),
                subtitle: Text(
                  session?.email ?? 'admin@plenorhub.com',
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                ),
              ),
              const ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.security),
                title: Text('Status', style: TextStyle(fontSize: 12, color: Colors.grey)),
                subtitle: Text(
                  'Active & Verified',
                  style: TextStyle(fontSize: 14, color: Colors.green, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
        actions: [
          if (!_isAdminMode)
            TextButton.icon(
              onPressed: () {
                Navigator.pop(ctx);
                _showEditProfileDialog(context);
              },
              icon: const Icon(Icons.edit_outlined, size: 18),
              label: const Text('Edit Profile'),
            ),
          TextButton.icon(
            onPressed: () {
              Navigator.pop(ctx);
              _showChangePasswordDialog(context);
            },
            icon: const Icon(Icons.lock_reset, size: 18),
            label: const Text('Change Password'),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              Navigator.pop(ctx);
              widget.onLogout?.call();
            },
            icon: const Icon(Icons.logout, size: 18),
            label: const Text('Sign Out'),
          ),
        ],
      ),
    );
  }

  void _showChangePasswordDialog(BuildContext context) {
    final oldPasswordController = TextEditingController();
    final newPasswordController = TextEditingController();
    bool isOldPasswordVisible = false;
    bool isNewPasswordVisible = false;
    bool isSaving = false;
    String newPwdValue = '';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final hasMinLength = newPwdValue.length >= 8;
          final hasUppercase = RegExp(r'[A-Z]').hasMatch(newPwdValue);
          final hasDigit = RegExp(r'[0-9]').hasMatch(newPwdValue);
          final hasSpecial = RegExp(r'[@$!%*?&#]').hasMatch(newPwdValue);
          final allPassed = hasMinLength && hasUppercase && hasDigit && hasSpecial;

          Widget ruleRow(String label, bool passed) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                children: [
                  Icon(
                    passed ? Icons.check_circle : Icons.cancel,
                    size: 16,
                    color: passed ? Colors.green : Colors.red.shade300,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 12,
                      color: passed ? Colors.green : Colors.grey,
                    ),
                  ),
                ],
              ),
            );
          }

          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: const Text('Change Password'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Enter your current password and a new password below:'),
                const SizedBox(height: 16),
                TextField(
                  controller: oldPasswordController,
                  obscureText: !isOldPasswordVisible,
                  decoration: InputDecoration(
                    labelText: 'Current (Old) Password',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      icon: Icon(isOldPasswordVisible ? Icons.visibility_off : Icons.visibility),
                      onPressed: () => setDialogState(() => isOldPasswordVisible = !isOldPasswordVisible),
                      tooltip: isOldPasswordVisible ? 'Hide password' : 'Show password',
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: newPasswordController,
                  obscureText: !isNewPasswordVisible,
                  onChanged: (v) => setDialogState(() => newPwdValue = v),
                  decoration: InputDecoration(
                    labelText: 'New Password',
                    prefixIcon: const Icon(Icons.lock_reset),
                    suffixIcon: IconButton(
                      icon: Icon(isNewPasswordVisible ? Icons.visibility_off : Icons.visibility),
                      onPressed: () => setDialogState(() => isNewPasswordVisible = !isNewPasswordVisible),
                      tooltip: isNewPasswordVisible ? 'Hide password' : 'Show password',
                    ),
                  ),
                ),
                if (newPwdValue.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  ruleRow('At least 8 characters', hasMinLength),
                  ruleRow('At least 1 uppercase letter (A-Z)', hasUppercase),
                  ruleRow('At least 1 digit (0-9)', hasDigit),
                  ruleRow('At least 1 special character (@\$!%*?&#)', hasSpecial),
                ],
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: (isSaving || !allPassed)
                    ? null
                    : () async {
                        final oldPwd = oldPasswordController.text.trim();
                        if (oldPwd.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Please enter your current password'), backgroundColor: Colors.red),
                          );
                          return;
                        }
                        setDialogState(() => isSaving = true);
                        try {
                          await MerchantAuthService().changePassword(
                            currentPassword: oldPwd,
                            newPassword: newPwdValue.trim(),
                          );
                          if (context.mounted) {
                            Navigator.pop(ctx);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Password updated successfully'), backgroundColor: Colors.green),
                            );
                          }
                        } catch (e) {
                          setDialogState(() => isSaving = false);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Failed to update password: ${e.toString().replaceAll("Exception: ", "")}'), backgroundColor: Colors.red),
                            );
                          }
                        }
                      },
                child: isSaving
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Text('Update Password'),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final session = _authService.currentSession;
    final destinations = _getDestinations(context);
    final settings = SettingsService.instance;
    final useDrawer = context.useDrawerNav;
    final useExpanded = context.useExpandedSidebar;

    return Scaffold(
      key: _scaffoldKey,
      drawer: useDrawer
          ? Drawer(
              width: 280,
              backgroundColor: isDark
                  ? MerchantColors.darkSurface
                  : MerchantColors.lightSurface,
              child: SafeArea(
                child: _buildExpandedSidebar(
                  destinations,
                  isDark,
                  settings,
                  session,
                ),
              ),
            )
          : null,
      body: Column(
        children: [
          const DesktopExperienceBanner(),
          Expanded(
            child: Row(
              children: [
                if (!useDrawer)
                  useExpanded
                      ? _buildExpandedSidebar(
                          destinations,
                          isDark,
                          settings,
                          session,
                        )
                      : _buildCompactRail(destinations, isDark, settings),
                Expanded(
                  child: Column(
                    children: [
                      if (useDrawer)
                        Material(
                          color: isDark
                              ? MerchantColors.darkSurface
                              : MerchantColors.lightSurface,
                          child: SafeArea(
                            bottom: false,
                            child: SizedBox(
                              height: 56,
                              child: Row(
                                children: [
                                  IconButton(
                                    tooltip: 'Menu',
                                    onPressed: () =>
                                        _scaffoldKey.currentState?.openDrawer(),
                                    icon: const Icon(Icons.menu),
                                  ),
                                  Expanded(
                                    child: Text(
                                      destinations.isNotEmpty
                                          ? _resolveLabel(
                                              context,
                                              destinations[(_selectedIndex >= 0 && _selectedIndex < destinations.length) ? _selectedIndex : 0].labelKey,
                                            )
                                          : 'PlenorHub',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 16,
                                        color: isDark
                                            ? MerchantColors.darkTextPrimary
                                            : MerchantColors.lightTextPrimary,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      _buildStoreSetupBanner(isDark),
                      Expanded(
                        child: _buildPage(destinations.isNotEmpty
                            ? destinations[(_selectedIndex >= 0 && _selectedIndex < destinations.length) ? _selectedIndex : 0].pageIndex
                            : 0),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showLanguagePicker(BuildContext context, bool isDark) {
    final settings = SettingsService.instance;
    
    showModalBottomSheet(
      context: context,
      backgroundColor: isDark ? MerchantColors.darkCard : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                context.tr('language'),
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
            ListTile(
              leading: const Text('🇺🇸', style: TextStyle(fontSize: 24)),
              title: const Text('English'),
              trailing: settings.locale.languageCode == 'en'
                  ? Icon(Icons.check, color: MerchantColors.primaryTeal)
                  : null,
              onTap: () {
                settings.setLanguage('en');
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Text('🇨🇳', style: TextStyle(fontSize: 24)),
              title: const Text('中文'),
              trailing: settings.locale.languageCode == 'zh'
                  ? Icon(Icons.check, color: MerchantColors.primaryTeal)
                  : null,
              onTap: () {
                settings.setLanguage('zh');
                Navigator.pop(context);
              },
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem(int index, bool isDark, List<_NavItem> destinations) {
    final activeIndex = (destinations.isNotEmpty && _selectedIndex >= 0 && _selectedIndex < destinations.length) ? _selectedIndex : 0;
    final isSelected = activeIndex == index;
    final item = destinations[index];
    
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: isSelected
            ? MerchantColors.primaryTeal.withValues(alpha: 0.15)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: () => _selectNav(index),
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Icon(
                  isSelected ? item.selectedIcon : item.icon,
                  color: isSelected
                      ? MerchantColors.primaryTeal
                      : (isDark ? MerchantColors.darkTextSecondary : MerchantColors.lightTextSecondary),
                  size: 22,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    _resolveLabel(context, item.labelKey),
                    style: TextStyle(
                      color: isSelected
                          ? MerchantColors.primaryTeal
                          : (isDark ? MerchantColors.darkTextPrimary : MerchantColors.lightTextPrimary),
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _resolveLabel(BuildContext context, String key) {
    final text = context.tr(key);
    if (text == key || text.isEmpty) {
      if (key == 'admin_users') return 'Access Control';
      return key;
    }
    return text;
  }

  Widget _buildCompactNavItem(int index, bool isDark, List<_NavItem> destinations) {
    final activeIndex = (destinations.isNotEmpty && _selectedIndex >= 0 && _selectedIndex < destinations.length) ? _selectedIndex : 0;
    final isSelected = activeIndex == index;
    final item = destinations[index];
    
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: IconButton(
        onPressed: () => _selectNav(index),
        icon: Icon(
          isSelected ? item.selectedIcon : item.icon,
          color: isSelected
              ? MerchantColors.primaryTeal
              : (isDark ? MerchantColors.darkTextSecondary : MerchantColors.lightTextSecondary),
        ),
        tooltip: _resolveLabel(context, item.labelKey),
      ),
    );
  }

  Widget _buildBottomProfileSection(
    bool isDark,
    SettingsService settings,
    MerchantSession? session,
  ) {
    final storeTitle = _isAdminMode
        ? (session?.name ?? 'Admin')
        : (session?.storeName ?? _profileName ?? session?.name ?? 'Store');
    final userEmail = session?.email ?? (_isAdminMode ? 'admin@plenorhub.com' : '');
    final initial = storeTitle.isNotEmpty ? storeTitle[0].toUpperCase() : 'S';
    final textColor = isDark ? MerchantColors.darkTextPrimary : MerchantColors.lightTextPrimary;
    final secondaryColor = isDark ? MerchantColors.darkTextSecondary : MerchantColors.lightTextSecondary;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // User Info & Profile Trigger Row
          Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              onTap: () => _showProfileDialog(context),
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 16,
                      backgroundColor: MerchantColors.primaryTeal.withValues(alpha: 0.15),
                      child: Text(
                        initial,
                        style: TextStyle(
                          color: MerchantColors.primaryTeal,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            storeTitle,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: textColor,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            userEmail,
                            style: TextStyle(
                              fontSize: 11,
                              color: secondaryColor,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.chevron_right,
                      size: 16,
                      color: secondaryColor,
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          // Horizontal Glyph Actions Bar directly on sidebar background
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              // Language Glyph
              PopupMenuButton<String>(
                tooltip: context.tr('language'),
                onSelected: (lang) => settings.setLanguage(lang),
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: 'en',
                    child: Row(
                      children: [
                        if (settings.locale.languageCode == 'en')
                          const Icon(Icons.check, size: 18),
                        const SizedBox(width: 8),
                        const Text('English (EN)'),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'zh',
                    child: Row(
                      children: [
                        if (settings.locale.languageCode == 'zh')
                          const Icon(Icons.check, size: 18),
                        const SizedBox(width: 8),
                        const Text('中文 (ZH)'),
                      ],
                    ),
                  ),
                ],
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.language,
                        size: 18,
                        color: secondaryColor,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        settings.locale.languageCode.toUpperCase(),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: MerchantColors.primaryTeal,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // Theme Mode Glyph
              PopupMenuButton<ThemeMode>(
                tooltip: 'Theme',
                onSelected: widget.onThemeModeChanged,
                itemBuilder: (context) => ThemeMode.values
                    .map(
                      (mode) => PopupMenuItem<ThemeMode>(
                        value: mode,
                        child: Row(
                          children: [
                            if (settings.themeMode == mode)
                              const Icon(Icons.check, size: 18)
                            else
                              const SizedBox(width: 18),
                            const SizedBox(width: 8),
                            Icon(_themeIconForMode(mode), size: 18),
                            const SizedBox(width: 8),
                            Text(_themeLabelForMode(context, mode)),
                          ],
                        ),
                      ),
                    )
                    .toList(),
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Icon(
                    _themeIconForMode(settings.themeMode),
                    size: 18,
                    color: secondaryColor,
                  ),
                ),
              ),
              // Admin Profile & Security Glyph Menu
              PopupMenuButton<String>(
                tooltip: 'Profile & Security',
                onSelected: (val) {
                  if (val == 'profile') _showProfileDialog(context);
                  if (val == 'password') _showChangePasswordDialog(context);
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'profile',
                    child: Row(
                      children: [
                        Icon(Icons.person_outline, size: 18),
                        SizedBox(width: 8),
                        Text('Admin Profile'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'password',
                    child: Row(
                      children: [
                        Icon(Icons.lock_reset, size: 18),
                        SizedBox(width: 8),
                        Text('Change Password'),
                      ],
                    ),
                  ),
                ],
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Icon(
                    Icons.person_outline,
                    size: 18,
                    color: secondaryColor,
                  ),
                ),
              ),
              // Logout Glyph Button
              IconButton(
                onPressed: widget.onLogout,
                icon: Icon(
                  Icons.logout,
                  size: 18,
                  color: MerchantColors.error,
                ),
                tooltip: context.tr('sign_out'),
                padding: const EdgeInsets.all(8),
                constraints: const BoxConstraints(),
              ),
            ],
          ),
        ],
      ),
    );
  }


}

class _NavItem {
  const _NavItem({
    required this.icon,
    required this.selectedIcon,
    required this.labelKey,
    required this.pageIndex,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String labelKey;
  final int pageIndex;
}

// =============================================================================
// PlenorHub Admin Placeholder Screens
// These will be replaced with proper screens in future updates
// =============================================================================

class _AdminDashboardPlaceholder extends StatelessWidget {
  const _AdminDashboardPlaceholder();

  @override
  Widget build(BuildContext context) {
    return const _PlaceholderScreen(
      icon: Icons.dashboard,
      title: 'PlenorHub Dashboard',
      description: 'Platform-wide statistics and metrics will be shown here.',
    );
  }
}

class _AdminMerchantsPlaceholder extends StatelessWidget {
  const _AdminMerchantsPlaceholder();

  @override
  Widget build(BuildContext context) {
    return const _PlaceholderScreen(
      icon: Icons.store,
      title: 'Merchant Management',
      description: 'View and manage all merchants on the platform.',
    );
  }
}

class _AdminApplicationsPlaceholder extends StatelessWidget {
  const _AdminApplicationsPlaceholder();

  @override
  Widget build(BuildContext context) {
    return const _PlaceholderScreen(
      icon: Icons.pending_actions,
      title: 'Applications',
      description: 'Review and approve merchant applications.',
    );
  }
}

class _AdminShippingPlaceholder extends StatelessWidget {
  const _AdminShippingPlaceholder();

  @override
  Widget build(BuildContext context) {
    return const _PlaceholderScreen(
      icon: Icons.local_shipping,
      title: 'Shipping Settings',
      description: 'Configure shipping carriers and options.',
    );
  }
}

class _PlaceholderScreen extends StatelessWidget {
  const _PlaceholderScreen({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: MerchantColors.primaryTeal.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 64,
                color: MerchantColors.primaryTeal,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              title,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 48),
              child: Text(
                description,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  color: isDark
                      ? MerchantColors.darkTextSecondary
                      : MerchantColors.lightTextSecondary,
                ),
              ),
            ),
            const SizedBox(height: 32),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: MerchantColors.primaryTeal.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                'Coming Soon',
                style: TextStyle(
                  color: MerchantColors.primaryTeal,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
