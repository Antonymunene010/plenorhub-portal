import 'package:flutter/material.dart';

import '../../services/admin_api.dart';
import '../../services/merchant_auth_service.dart';
import '../../services/localization_service.dart';
import '../../theme/admin_colors.dart';
import '../widgets/admin_buttons.dart';
import '../widgets/admin_forms.dart';
import '../../data/address_data.dart';

class AdminMerchantsScreen extends StatefulWidget {
  const AdminMerchantsScreen({super.key});

  @override
  State<AdminMerchantsScreen> createState() => _AdminMerchantsScreenState();
}

class _AdminMerchantsScreenState extends State<AdminMerchantsScreen> {
  List<Map<String, dynamic>> _merchants = [];
  bool _isLoading = true;
  String? _error;
  String _searchQuery = '';
  String _statusFilter = 'all';
  int _merchantInvitationExpiryHours = 72;
  bool _isSearchExpanded = false;

  @override
  void initState() {
    super.initState();
    _loadMerchants();
    _loadInviteExpiryHours();
  }

  Future<void> _loadInviteExpiryHours() async {
    try {
      final settings = await AdminApi.instance.fetchAppSettings();
      final merchantSettings = settings['merchant'];
      if (merchantSettings is! List) {
        return;
      }

      for (final rawSetting in merchantSettings) {
        final setting = rawSetting is Map
            ? Map<String, dynamic>.from(rawSetting)
            : <String, dynamic>{};
        if (setting['key']?.toString() != 'merchant_invitation_expiry_hours') {
          continue;
        }

        final hours = int.tryParse(setting['value']?.toString() ?? '');
        if (hours != null && mounted) {
          setState(() {
            _merchantInvitationExpiryHours = hours;
          });
        }
        return;
      }
    } catch (_) {}
  }

  Future<void> _handleSuspendMerchant(
    Map<String, dynamic> merchant, {
    bool closeDialog = false,
  }) async {
    final merchantName = merchant['name']?.toString() ?? context.tr('merchant');
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Suspend $merchantName?'),
        content: const Text(
          'The merchant and their products will be temporarily disabled until restored.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(context.tr('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: AdminColors.warning),
            child: Text(context.tr('suspend')),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await AdminApi.instance.suspendMerchant(merchant['id']);
      _loadMerchants();
      if (closeDialog && mounted) Navigator.pop(context);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$merchantName suspended'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${context.tr('error_occurred')}: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _handleRestoreMerchant(
    Map<String, dynamic> merchant, {
    bool closeDialog = false,
  }) async {
    final merchantName = merchant['name']?.toString() ?? context.tr('merchant');
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Restore $merchantName?'),
        content: const Text(
          'This will reactivate the merchant account and allow trading again.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(context.tr('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(context.tr('restore')),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await AdminApi.instance.restoreMerchant(merchant['id']);
      _loadMerchants();
      if (closeDialog && mounted) Navigator.pop(context);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$merchantName restored'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${context.tr('error_occurred')}: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _handleDeleteMerchant(
    Map<String, dynamic> merchant, {
    bool closeDialog = false,
  }) async {
    final merchantName = merchant['name']?.toString() ?? context.tr('merchant');
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete $merchantName?'),
        content: const Text(
          'The merchant will be deactivated and can be restored later.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(context.tr('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: AdminColors.danger),
            child: Text(context.tr('delete')),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await AdminApi.instance.deleteMerchant(merchant['id']);
      await _loadMerchants();
      if (closeDialog && mounted) Navigator.pop(context);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$merchantName deleted and deactivated'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${context.tr('error_occurred')}: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _handlePermanentDeleteMerchant(
    Map<String, dynamic> merchant, {
    bool closeDialog = false,
  }) async {
    final merchantName = merchant['name']?.toString() ?? context.tr('merchant');
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Permanently delete $merchantName?'),
        content: const Text(
          'This action is irreversible and permanently removes the merchant from the portal.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(context.tr('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: AdminColors.danger),
            child: const Text('Delete Permanently'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await AdminApi.instance.permanentlyDeleteMerchant(merchant['id']);
      _loadMerchants();
      if (closeDialog && mounted) Navigator.pop(context);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$merchantName permanently deleted'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${context.tr('error_occurred')}: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _handleCancelMerchantInvitation(
    Map<String, dynamic> merchant, {
    bool closeDialog = false,
  }) async {
    final merchantName = merchant['name']?.toString() ?? context.tr('merchant');
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Cancel invitation for $merchantName?'),
        content: const Text(
          'This will revoke the pending invitation and remove it from the merchants list.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(context.tr('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: AdminColors.danger),
            child: const Text('Cancel Invitation'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await AdminApi.instance.cancelInvitation(merchant['invitation_id']);
      await _loadMerchants();
      if (closeDialog && mounted) Navigator.pop(context);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Invitation cancelled for ${merchant['email'] ?? merchantName}'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to cancel invitation: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _loadMerchants() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final merchants = await AdminApi.instance.fetchMerchants(
        search: _searchQuery.isNotEmpty ? _searchQuery : null,
        status: _statusFilter != 'all' ? _statusFilter : null,
      );
      if (!mounted) return;
      setState(() {
        _merchants = merchants;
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

  void _showAddMerchantDialog() {
    showDialog(
      context: context,
      builder: (context) => _MerchantFormDialog(
        onSave: (data) async {
          try {
            await AdminApi.instance.createMerchant(data);
            _loadMerchants();
            if (mounted) Navigator.pop(context);
          } catch (e) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('${context.tr('error_occurred')}: $e'),
                backgroundColor: Colors.red,
              ),
            );
          }
        },
      ),
    );
  }

  void _showEditMerchantDialog(Map<String, dynamic> merchant) {
    showDialog(
      context: context,
      builder: (context) => _MerchantFormDialog(
        merchant: merchant,
        onSave: (data) async {
          try {
            await AdminApi.instance.updateMerchant(merchant['id'], data);
            _loadMerchants();
            if (mounted) Navigator.pop(context);
          } catch (e) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('${context.tr('error_occurred')}: $e'),
                backgroundColor: Colors.red,
              ),
            );
          }
        },
      ),
    );
  }

  Future<void> _showInviteMerchantDialog() async {
    await _loadInviteExpiryHours();
    final emailController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(context.tr('invite_merchant')),
        content: SizedBox(
          width: 450,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Send an invitation email for a merchant to register their business.',
                style: TextStyle(fontSize: 14, color: Colors.grey),
              ),
              const SizedBox(height: 8),
              Text(
                'This invite will expire in $_merchantInvitationExpiryHours hour${_merchantInvitationExpiryHours == 1 ? '' : 's'} based on the current admin setting.',
                style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: emailController,
                decoration: InputDecoration(
                  labelText: context.tr('email'),
                  hintText: 'merchant@business.com',
                  prefixIcon: const Icon(Icons.email_outlined),
                ),
                keyboardType: TextInputType.emailAddress,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(context.tr('cancel')),
          ),
          ElevatedButton.icon(
            onPressed: () async {
              final email = emailController.text.trim();
              if (email.isEmpty || !email.contains('@')) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(context.tr('enter_valid_email')),
                    backgroundColor: Colors.red,
                  ),
                );
                return;
              }
              Navigator.pop(ctx);
              try {
                await AdminApi.instance.inviteMerchant(email: email);
                await _loadMerchants();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Invitation sent to $email. Expires in $_merchantInvitationExpiryHours hour${_merchantInvitationExpiryHours == 1 ? '' : 's'}.'),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Failed to send invitation: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
            icon: const Icon(Icons.send),
            label: Text(context.tr('send')),
          ),
        ],
      ),
    );
  }

  bool _isPendingInvitation(Map<String, dynamic> merchant) {
    return merchant['is_pending_invitation'] == true ||
        merchant['record_type'] == 'invitation';
  }

  bool _isDeletedMerchant(Map<String, dynamic> merchant) {
    return merchant['status']?.toString().toLowerCase() == 'deleted';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final bool isMobile = MediaQuery.of(context).size.width < 700;

    return Scaffold(
      backgroundColor: isDark
          ? AdminColors.darkBackground
          : AdminColors.lightBackground,
      body: Padding(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            isMobile
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _isSearchExpanded
                          ? Row(
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.arrow_back),
                                  onPressed: () => setState(() {
                                    _isSearchExpanded = false;
                                    _searchQuery = '';
                                    _loadMerchants();
                                  }),
                                ),
                                Expanded(
                                  child: AdminSearchField(
                                    controller: TextEditingController()..text = _searchQuery,
                                    hintText: '${context.tr('search')}...',
                                    onChanged: (value) {
                                      _searchQuery = value;
                                      _loadMerchants();
                                    },
                                    width: double.infinity,
                                  ),
                                ),
                              ],
                            )
                          : Row(
                              children: [
                                Icon(Icons.store, size: 24, color: AdminColors.primaryBlue),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    context.tr('merchant_management'),
                                    style: theme.textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.search),
                                  onPressed: () => setState(() => _isSearchExpanded = true),
                                ),
                                IconButton(
                                  onPressed: _loadMerchants,
                                  icon: const Icon(Icons.refresh),
                                  tooltip: context.tr('refresh'),
                                ),
                              ],
                            ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: AdminFilterDropdown<String>(
                              value: _statusFilter,
                              items: [
                                DropdownMenuItem(
                                  value: 'all',
                                  child: Text(context.tr('all_status')),
                                ),
                                DropdownMenuItem(
                                  value: 'active',
                                  child: Text(context.tr('active')),
                                ),
                                DropdownMenuItem(
                                  value: 'pending',
                                  child: Text(context.tr('pending')),
                                ),
                                DropdownMenuItem(
                                  value: 'suspended',
                                  child: Text(context.tr('suspended')),
                                ),
                                const DropdownMenuItem(
                                  value: 'deleted',
                                  child: Text('Deleted'),
                                ),
                              ],
                              onChanged: (value) {
                                if (value != null) {
                                  _statusFilter = value;
                                  _loadMerchants();
                                }
                              },
                            ),
                          ),
                          if (MerchantAuthService().currentSession?.canEditMerchants ?? false) ...[
                            const SizedBox(width: 8),
                            AdminIconButton(
                              icon: Icons.add,
                              onPressed: _showAddMerchantDialog,
                              tooltip: context.tr('add_merchant'),
                            ),
                            const SizedBox(width: 8),
                            AdminIconButton(
                              icon: Icons.mail_outline,
                              onPressed: _showInviteMerchantDialog,
                              tooltip: context.tr('invite'),
                            ),
                          ],
                        ],
                      ),
                    ],
                  )
                : Row(
                    children: [
                      Icon(Icons.store, size: 28, color: AdminColors.primaryBlue),
                      const SizedBox(width: 12),
                      Text(
                        context.tr('merchant_management'),
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Spacer(),
                      // Search
                      AdminSearchField(
                        controller: TextEditingController()..text = _searchQuery,
                        hintText: '${context.tr('search')}...',
                        onChanged: (value) {
                          _searchQuery = value;
                          _loadMerchants();
                        },
                        width: 220,
                      ),
                      const SizedBox(width: 16),
                      // Status filter
                      AdminFilterDropdown<String>(
                        value: _statusFilter,
                        items: [
                          DropdownMenuItem(
                            value: 'all',
                            child: Text(context.tr('all_status')),
                          ),
                          DropdownMenuItem(
                            value: 'active',
                            child: Text(context.tr('active')),
                          ),
                          DropdownMenuItem(
                            value: 'pending',
                            child: Text(context.tr('pending')),
                          ),
                          DropdownMenuItem(
                            value: 'suspended',
                            child: Text(context.tr('suspended')),
                          ),
                          const DropdownMenuItem(
                            value: 'deleted',
                            child: Text('Deleted'),
                          ),
                        ],
                        onChanged: (value) {
                          if (value != null) {
                            _statusFilter = value;
                            _loadMerchants();
                          }
                        },
                      ),
                      const SizedBox(width: 16),
                      if (MerchantAuthService().currentSession?.canEditMerchants ?? false) ...[
                        AdminPrimaryButton(
                          onPressed: _showAddMerchantDialog,
                          icon: Icons.add,
                          label: context.tr('add_merchant'),
                        ),
                        const SizedBox(width: 12),
                        AdminSecondaryButton(
                          onPressed: _showInviteMerchantDialog,
                          icon: Icons.mail_outline,
                          label: context.tr('invite'),
                        ),
                        const SizedBox(width: 8),
                      ],
                      IconButton(
                        onPressed: _loadMerchants,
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
                          Icon(
                            Icons.error,
                            size: 48,
                            color: AdminColors.danger,
                          ),
                          const SizedBox(height: 16),
                          Text(_error!),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: _loadMerchants,
                            child: Text(context.tr('refresh')),
                          ),
                        ],
                      ),
                    )
                  : _merchants.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.store_outlined,
                            size: 64,
                            color: isDark
                                ? Colors.white24
                                : AdminColors.lightBorder,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            context.tr('no_data'),
                            style: TextStyle(
                              color: isDark
                                  ? Colors.white54
                                  : AdminColors.lightTextSecondary,
                            ),
                          ),
                        ],
                      ),
                    )
                  : _buildMerchantGrid(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMerchantGrid() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        int crossAxisCount = 3;
        if (width < 650) {
          crossAxisCount = 1;
        } else if (width < 950) {
          crossAxisCount = 2;
        } else if (width < 1300) {
          crossAxisCount = 3;
        } else {
          crossAxisCount = 4;
        }

        final cardWidth = (width - (crossAxisCount - 1) * 16) / crossAxisCount;
        final childAspectRatio = cardWidth / 330;

        return GridView.builder(
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            mainAxisSpacing: 16,
            crossAxisSpacing: 16,
            childAspectRatio: childAspectRatio,
          ),
          itemCount: _merchants.length,
          itemBuilder: (context, index) {
            final merchant = _merchants[index];
            final isPendingInvitation = _isPendingInvitation(merchant);
            final isDeletedMerchant = _isDeletedMerchant(merchant);
            return _MerchantCard(
              merchant: merchant,
              onEdit: isPendingInvitation || isDeletedMerchant
                  ? null
                  : () => _showEditMerchantDialog(merchant),
              onSuspend: isPendingInvitation ? null : () => _handleSuspendMerchant(merchant),
              onRestore: isPendingInvitation ? null : () => _handleRestoreMerchant(merchant),
              onDelete: isPendingInvitation
                  ? () => _handleCancelMerchantInvitation(merchant)
                  : () => _handleDeleteMerchant(merchant),
              onPermanentDelete: isPendingInvitation || !isDeletedMerchant
                  ? null
                  : () => _handlePermanentDeleteMerchant(merchant),
              onViewProducts: () {
                if (isPendingInvitation) return;
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => MerchantProductsScreenWrapper(
                      merchantId: merchant['id'],
                      merchantName: merchant['name'] ?? context.tr('merchant'),
                    ),
                  ),
                );
              },
              onTap: () => _showMerchantDetails(merchant),
            );
          },
        );
      },
    );
  }

  void _showMerchantDetails(Map<String, dynamic> merchant) {
    showDialog(
      context: context,
      builder: (context) => _MerchantDetailDialog(
        merchant: merchant,
        onEdit: _isPendingInvitation(merchant) || _isDeletedMerchant(merchant)
            ? null
            : () {
                Navigator.pop(context);
                _showEditMerchantDialog(merchant);
              },
        onSuspend: _isPendingInvitation(merchant)
            ? null
            : () => _handleSuspendMerchant(merchant, closeDialog: true),
        onRestore: _isPendingInvitation(merchant)
            ? null
            : () => _handleRestoreMerchant(merchant, closeDialog: true),
        onDelete: () => _isPendingInvitation(merchant)
            ? _handleCancelMerchantInvitation(merchant, closeDialog: true)
            : _handleDeleteMerchant(merchant, closeDialog: true),
        onPermanentDelete: _isPendingInvitation(merchant) || !_isDeletedMerchant(merchant)
            ? null
            : () => _handlePermanentDeleteMerchant(merchant, closeDialog: true),
        onViewProducts: () {
          if (_isPendingInvitation(merchant)) return;
          Navigator.pop(context);
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => MerchantProductsScreenWrapper(
                merchantId: merchant['id'],
                merchantName: merchant['name'] ?? context.tr('merchant'),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Wrapper to pass merchant context to products screen
class MerchantProductsScreenWrapper extends StatelessWidget {
  final dynamic merchantId;
  final String merchantName;

  const MerchantProductsScreenWrapper({
    super.key,
    required this.merchantId,
    required this.merchantName,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('$merchantName - ${context.tr('products')}')),
      body: _MerchantProductsView(merchantId: merchantId),
    );
  }
}

class _MerchantProductsView extends StatefulWidget {
  final dynamic merchantId;

  const _MerchantProductsView({required this.merchantId});

  @override
  State<_MerchantProductsView> createState() => _MerchantProductsViewState();
}

class _MerchantProductsViewState extends State<_MerchantProductsView> {
  List<Map<String, dynamic>> _products = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  Future<void> _loadProducts() async {
    try {
      final products = await AdminApi.instance.fetchMerchantProducts(
        merchantId: widget.merchantId is int
            ? widget.merchantId as int
            : int.tryParse(widget.merchantId.toString()),
      );
      if (mounted)
        setState(() {
          _products = products;
          _isLoading = false;
        });
    } catch (e) {
      if (mounted)
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 64, color: Colors.red),
            const SizedBox(height: 16),
            Text(
              '${context.tr('error_occurred')}: $_error',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () {
                setState(() {
                  _isLoading = true;
                  _error = null;
                });
                _loadProducts();
              },
              icon: const Icon(Icons.refresh),
              label: Text(context.tr('retry')),
            ),
          ],
        ),
      );
    }
    if (_products.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.inventory_2_outlined,
              size: 64,
              color: Colors.grey,
            ),
            const SizedBox(height: 16),
            Text(context.tr('no_products_found')),
          ],
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _products.length,
      itemBuilder: (context, index) {
        final product = _products[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            leading: product['image_url'] != null
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: Image.network(
                      product['image_url'],
                      width: 50,
                      height: 50,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) =>
                          const Icon(Icons.image_outlined),
                    ),
                  )
                : const Icon(Icons.image_outlined),
            title: Text(product['name'] ?? context.tr('unknown')),
            subtitle: Text(
              '\$${product['fiat_price'] ?? product['price'] ?? 0}',
            ),
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: (product['status'] ?? 'active') == 'active'
                    ? Colors.green.withOpacity(0.1)
                    : Colors.grey.withOpacity(0.1),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                product['status'] ?? 'active',
                style: TextStyle(
                  fontSize: 12,
                  color: (product['status'] ?? 'active') == 'active'
                      ? Colors.green
                      : Colors.grey,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _MerchantCard extends StatelessWidget {
  const _MerchantCard({
    required this.merchant,
    this.onEdit,
    this.onSuspend,
    this.onRestore,
    required this.onDelete,
    this.onPermanentDelete,
    required this.onViewProducts,
    this.onTap,
  });

  final Map<String, dynamic> merchant;
  final VoidCallback? onEdit;
  final VoidCallback? onSuspend;
  final VoidCallback? onRestore;
  final VoidCallback onDelete;
  final VoidCallback? onPermanentDelete;
  final VoidCallback onViewProducts;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final status = merchant['status'] as String? ?? 'pending';
    final session = MerchantAuthService().currentSession;
    final canEditMerchants = session?.canEditMerchants ?? false;
    final canChangeStatus = session?.canChangeMerchantStatus ?? false;
    final isPendingInvitation = merchant['is_pending_invitation'] == true ||
        merchant['record_type'] == 'invitation';
    final isDeletedMerchant = status == 'deleted';

    final coverImageUrl = merchant['banner_url'] ?? merchant['logo_url'];

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(
          color: isDark
              ? AdminColors.cardSurface
              : AdminColors.lightCardSurface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isDark ? Colors.white10 : AdminColors.lightBorder,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Banner/Logo
            Container(
              height: 140,
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(16),
                ),
                gradient: coverImageUrl == null
                    ? LinearGradient(
                        colors: [
                          AdminColors.accentEnd.withOpacity(0.3),
                          AdminColors.accentStart.withOpacity(0.3),
                        ],
                      )
                    : null,
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (coverImageUrl != null)
                    ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(16),
                      ),
                      child: Image.network(
                        coverImageUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  AdminColors.accentEnd.withOpacity(0.3),
                                  AdminColors.accentStart.withOpacity(0.3),
                                ],
                              ),
                            ),
                            child: Center(
                              child: Icon(
                                Icons.store,
                                size: 48,
                                color: isDark ? Colors.white30 : Colors.black26,
                              ),
                            ),
                          );
                        },
                      ),
                    )
                  else
                    Center(
                      child: Icon(
                        Icons.store,
                        size: 48,
                        color: isDark ? Colors.white30 : Colors.black26,
                      ),
                    ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: _StatusBadge(status: status),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            // Content
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    merchant['name'] ?? context.tr('unknown'),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    merchant['email'] ?? '',
                    style: TextStyle(
                      color: isDark
                          ? Colors.white54
                          : AdminColors.lightTextSecondary,
                      fontSize: 13,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _InfoChip(
                        icon: Icons.shopping_bag_outlined,
                        label:
                            '${merchant['products_count'] ?? 0} ${context.tr('products').toLowerCase()}',
                      ),
                      const SizedBox(width: 8),
                      _InfoChip(
                        icon: Icons.percent,
                        label: '${merchant['cashback_rate'] ?? 0}%',
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Spacer(),
            // Actions
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: isPendingInvitation ? null : onViewProducts,
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          isPendingInvitation ? 'Awaiting signup' : context.tr('products'),
                          maxLines: 1,
                          softWrap: false,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (canChangeStatus) ...[
                    if (isPendingInvitation)
                      IconButton(
                        onPressed: onDelete,
                        icon: const Icon(Icons.cancel_outlined, size: 20),
                        tooltip: 'Cancel Invitation',
                      )
                    else if (status == 'active')
                      IconButton(
                        onPressed: onSuspend,
                        icon: const Icon(Icons.pause_circle_outline, size: 20),
                        tooltip: context.tr('suspend'),
                      )
                    else
                      IconButton(
                        onPressed: onRestore,
                        icon: const Icon(Icons.play_circle_outline, size: 20),
                        tooltip: context.tr('restore'),
                      ),
                    if (!isPendingInvitation && !isDeletedMerchant)
                      IconButton(
                        onPressed: onDelete,
                        icon: const Icon(Icons.delete_outline, size: 20),
                        tooltip: context.tr('delete'),
                      ),
                  ],
                  if (canEditMerchants && onEdit != null && !isPendingInvitation && !isDeletedMerchant)
                    IconButton(
                      onPressed: onEdit,
                      icon: const Icon(Icons.edit_outlined, size: 20),
                      tooltip: context.tr('edit'),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MerchantDetailDialog extends StatefulWidget {
  final Map<String, dynamic> merchant;
  final VoidCallback? onEdit;
  final VoidCallback? onSuspend;
  final VoidCallback? onRestore;
  final VoidCallback onDelete;
  final VoidCallback? onPermanentDelete;
  final VoidCallback onViewProducts;

  const _MerchantDetailDialog({
    required this.merchant,
    required this.onEdit,
    required this.onSuspend,
    required this.onRestore,
    required this.onDelete,
    required this.onPermanentDelete,
    required this.onViewProducts,
  });

  @override
  State<_MerchantDetailDialog> createState() => _MerchantDetailDialogState();
}

class _MerchantDetailDialogState extends State<_MerchantDetailDialog> {
  Map<String, dynamic>? _dashboardData;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    if (widget.merchant['is_pending_invitation'] == true ||
        widget.merchant['record_type'] == 'invitation') {
      _isLoading = false;
    } else {
      _loadDashboard();
    }
  }

  Future<void> _loadDashboard() async {
    try {
      final data = await AdminApi.instance.fetchMerchantDashboard(
        widget.merchant['id'],
      );
      if (mounted)
        setState(() {
          _dashboardData = data;
          _isLoading = false;
        });
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _formatCountryCode(String? code) {
    if (code == null || code.isEmpty) return '-';
    final country = AddressData.getCountry(code);
    if (country != null) {
      return '${country.flag} ${country.name}';
    }
    return code;
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.merchant;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bool isMobile = MediaQuery.of(context).size.width < 600;
    final coverImageUrl = m['banner_url'] ?? m['logo_url'];
    final status = (m['status'] as String?) ?? 'pending';
    final session = MerchantAuthService().currentSession;
    final canEditMerchants = session?.canEditMerchants ?? false;
    final canChangeStatus = session?.canChangeMerchantStatus ?? false;
    final isPendingInvitation = m['is_pending_invitation'] == true ||
        m['record_type'] == 'invitation';
    final isDeletedMerchant = status == 'deleted';

    return Dialog(
      child: Container(
        width: MediaQuery.of(context).size.width * 0.95,
        constraints: const BoxConstraints(maxWidth: 600, maxHeight: 700),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header with cover image
            Container(
              height: 180,
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(12),
                ),
                gradient: coverImageUrl == null
                    ? LinearGradient(
                        colors: [
                          AdminColors.accentEnd.withOpacity(0.5),
                          AdminColors.accentStart.withOpacity(0.5),
                        ],
                      )
                    : null,
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (coverImageUrl != null)
                    ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(12),
                      ),
                      child: Image.network(
                        coverImageUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                AdminColors.accentEnd.withOpacity(0.5),
                                AdminColors.accentStart.withOpacity(0.5),
                              ],
                            ),
                          ),
                          child: const Center(
                            child: Icon(
                              Icons.store,
                              size: 64,
                              color: Colors.white30,
                            ),
                          ),
                        ),
                      ),
                    ),
                  Container(
                    decoration: BoxDecoration(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(12),
                      ),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.black.withOpacity(0.7),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 16,
                    left: 16,
                    right: 16,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                m['name'] ?? context.tr('unknown'),
                                style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            _StatusBadge(status: m['status'] ?? 'pending'),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          m['email'] ?? '',
                          style: const TextStyle(color: Colors.white70),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close, color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
            // Content
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Stats
                    if (_isLoading)
                      const Center(child: CircularProgressIndicator())
                    else if (_dashboardData != null) ...[
                      Text(
                        context.tr('statistics'),
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 12),
                      isMobile
                          ? Column(
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: _StatCard(
                                        icon: Icons.inventory_2,
                                        label: context.tr('products'),
                                        value: '${_dashboardData!['product_count'] ?? 0}',
                                        color: AdminColors.primaryBlue,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: _StatCard(
                                        icon: Icons.shopping_cart,
                                        label: context.tr('orders'),
                                        value: '${_dashboardData!['order_count'] ?? 0}',
                                        color: AdminColors.success,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(
                                      child: _StatCard(
                                        icon: Icons.pending,
                                        label: context.tr('pending'),
                                        value: '${_dashboardData!['pending_orders'] ?? 0}',
                                        color: AdminColors.warning,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: _StatCard(
                                        icon: Icons.attach_money,
                                        label: context.tr('revenue'),
                                        value: '\$${_dashboardData!['revenue'] ?? 0}',
                                        color: AdminColors.accentStart,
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
                                    icon: Icons.inventory_2,
                                    label: context.tr('products'),
                                    value: '${_dashboardData!['product_count'] ?? 0}',
                                    color: AdminColors.primaryBlue,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _StatCard(
                                    icon: Icons.shopping_cart,
                                    label: context.tr('orders'),
                                    value: '${_dashboardData!['order_count'] ?? 0}',
                                    color: AdminColors.success,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _StatCard(
                                    icon: Icons.pending,
                                    label: context.tr('pending'),
                                    value: '${_dashboardData!['pending_orders'] ?? 0}',
                                    color: AdminColors.warning,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _StatCard(
                                    icon: Icons.attach_money,
                                    label: context.tr('revenue'),
                                    value: '\$${_dashboardData!['revenue'] ?? 0}',
                                    color: AdminColors.accentStart,
                                  ),
                                ),
                              ],
                            ),
                      const SizedBox(height: 24),
                    ] else if (isPendingInvitation) ...[
                      Text(
                        'Invitation details',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 12),
                      _DetailRow(
                        label: 'Invite status',
                        value: 'Pending acceptance',
                      ),
                      _DetailRow(
                        label: 'Expires',
                        value: (m['expires_at'] ?? '-').toString(),
                      ),
                      const SizedBox(height: 24),
                    ],
                    // Details
                    Text(
                      context.tr('details'),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _DetailRow(
                      label: context.tr('contact'),
                      value: m['contact_person'] ?? '-',
                    ),
                    _DetailRow(
                      label: context.tr('phone'),
                      value: m['phone'] ?? '-',
                    ),
                    _DetailRow(
                      label: context.tr('city'),
                      value: m['city'] ?? '-',
                    ),
                    _DetailRow(
                      label: 'State/Province',
                      value: m['province'] ?? '-',
                    ),
                    _DetailRow(
                      label: 'Country',
                      value: _formatCountryCode(m['country_code'] as String?),
                    ),
                    _DetailRow(
                      label: context.tr('cashback_rate'),
                      value: '${m['cashback_rate'] ?? 0}%',
                    ),
                    if (m['description'] != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        context.tr('description'),
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        m['description'],
                        style: TextStyle(
                          color: isDark ? Colors.white70 : Colors.black54,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            // Actions
            Padding(
              padding: const EdgeInsets.all(16),
              child: Builder(
                builder: (context) {
                  final bool isMobile = MediaQuery.of(context).size.width < 600;
                  final List<Widget> buttons = [];
                  if (canChangeStatus) {
                    if (isPendingInvitation) {
                      buttons.add(
                        OutlinedButton.icon(
                          onPressed: widget.onDelete,
                          icon: const Icon(Icons.cancel_outlined, size: 18),
                          label: const Text('Cancel'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AdminColors.danger,
                          ),
                        ),
                      );
                    } else if (status == 'active') {
                      buttons.add(
                        OutlinedButton.icon(
                          onPressed: widget.onSuspend,
                          icon: const Icon(Icons.pause_circle_outline, size: 18),
                          label: Text(context.tr('suspend')),
                        ),
                      );
                    } else {
                      buttons.add(
                        OutlinedButton.icon(
                          onPressed: widget.onRestore,
                          icon: const Icon(Icons.play_circle_outline, size: 18),
                          label: Text(context.tr('restore')),
                        ),
                      );
                    }
                    if (!isPendingInvitation && !isDeletedMerchant) {
                      buttons.add(
                        OutlinedButton.icon(
                          onPressed: widget.onDelete,
                          icon: const Icon(Icons.delete_outline, size: 18),
                          label: Text(context.tr('delete')),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AdminColors.danger,
                          ),
                        ),
                      );
                    }
                    if (widget.onPermanentDelete != null) {
                      buttons.add(
                        OutlinedButton.icon(
                          onPressed: widget.onPermanentDelete,
                          icon: const Icon(Icons.delete_forever_outlined, size: 18),
                          label: const Text('Permanent'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AdminColors.danger,
                          ),
                        ),
                      );
                    }
                  }
                  if (!isPendingInvitation) {
                    buttons.add(
                      OutlinedButton.icon(
                        onPressed: widget.onViewProducts,
                        icon: const Icon(Icons.inventory_2_outlined, size: 18),
                        label: Text(context.tr('products')),
                      ),
                    );
                  }
                  if (canEditMerchants && widget.onEdit != null && !isPendingInvitation && !isDeletedMerchant) {
                    buttons.add(
                      OutlinedButton.icon(
                        onPressed: widget.onEdit,
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        label: Text(context.tr('edit')),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AdminColors.accentStart,
                        ),
                      ),
                    );
                  }

                  if (buttons.isEmpty) return const SizedBox.shrink();

                  return isMobile
                      ? Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (int i = 0; i < buttons.length; i += 2) ...[
                              Row(
                                children: [
                                  Expanded(child: buttons[i]),
                                  if (i + 1 < buttons.length) ...[
                                    const SizedBox(width: 8),
                                    Expanded(child: buttons[i + 1]),
                                  ] else
                                    const Spacer(),
                                ],
                              ),
                              if (i + 2 < buttons.length) const SizedBox(height: 8),
                            ],
                          ],
                        )
                      : Row(
                          children: buttons
                              .map((b) => Expanded(child: b))
                              .expand((b) => [b, const SizedBox(width: 8)])
                              .toList()
                            ..removeLast(),
                        );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              style: TextStyle(fontSize: 12, color: color.withOpacity(0.8)),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: TextStyle(color: isDark ? Colors.white54 : Colors.black45),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    Color color;
    switch (status.toLowerCase()) {
      case 'active':
        color = AdminColors.success;
        break;
      case 'pending':
        color = AdminColors.warning;
        break;
      case 'suspended':
        color = AdminColors.danger;
        break;
      case 'deleted':
        color = AdminColors.danger;
        break;
      default:
        color = Colors.grey;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white10
            : AdminColors.lightBorder.withOpacity(0.5),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 14,
            color: isDark ? Colors.white54 : AdminColors.lightTextSecondary,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: isDark ? Colors.white54 : AdminColors.lightTextSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _MerchantFormDialog extends StatefulWidget {
  const _MerchantFormDialog({this.merchant, required this.onSave});

  final Map<String, dynamic>? merchant;
  final Future<void> Function(Map<String, dynamic>) onSave;

  @override
  State<_MerchantFormDialog> createState() => _MerchantFormDialogState();
}

class _MerchantFormDialogState extends State<_MerchantFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _emailController;
  late TextEditingController _phoneController;
  late TextEditingController _descriptionController;
  late TextEditingController _cashbackController;
  late TextEditingController _contactPersonController;
  late TextEditingController _cityController;
  String? _selectedCountryCode;
  String? _selectedState;
  String _status = 'pending';
  List<Map<String, dynamic>> _availableCategories = [];
  Set<String> _selectedCategories = {};
  bool _isCategoriesLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final m = widget.merchant;
    _nameController = TextEditingController(text: m?['name'] ?? '');
    _emailController = TextEditingController(text: m?['email'] ?? '');
    _phoneController = TextEditingController(text: m?['phone'] ?? '');
    _descriptionController = TextEditingController(
      text: m?['description'] ?? '',
    );
    _cashbackController = TextEditingController(
      text: (m?['cashback_rate'] ?? 0).toString(),
    );
    _contactPersonController = TextEditingController(
      text: m?['contact_person'] ?? '',
    );
    _cityController = TextEditingController(text: m?['city'] ?? '');
    _selectedCountryCode = m?['country_code'] as String?;
    _selectedState = m?['province'] as String?;
    _status = m?['status'] ?? 'pending';

    final rawCategories = m?['categories'];
    if (rawCategories is List) {
      _selectedCategories = rawCategories
          .map((e) => e.toString())
          .where((e) => e.isNotEmpty)
          .toSet();
    } else {
      final single = m?['category'];
      if (single != null && single.toString().isNotEmpty) {
        _selectedCategories = {single.toString()};
      }
    }

    _loadCategories();
  }

  Future<void> _loadCategories() async {
    try {
      final categories = await AdminApi.instance.fetchCategories();
      if (!mounted) return;
      setState(() {
        _availableCategories = categories;
        _isCategoriesLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isCategoriesLoading = false);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _descriptionController.dispose();
    _cashbackController.dispose();
    _contactPersonController.dispose();
    _cityController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    final data = {
      'name': _nameController.text,
      'email': _emailController.text,
      'phone': _phoneController.text,
      'description': _descriptionController.text,
      'cashback_rate': double.tryParse(_cashbackController.text) ?? 0,
      'categories': _selectedCategories.toList(),
      'contact_person': _contactPersonController.text,
      'city': _cityController.text,
      'country_code': _selectedCountryCode,
      'province': _selectedState,
      'status': _status,
      if (widget.merchant == null) 'password': 'merchant123',
    };

    await widget.onSave(data);
    setState(() => _isSaving = false);
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.merchant != null;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AdminDialog(
      title: isEdit ? context.tr('edit_merchant') : context.tr('add_merchant'),
      icon: Icons.storefront,
      width: 550,
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AdminDialogInput(
              controller: _nameController,
              label: context.tr('merchant_name'),
              hint: 'Enter merchant name',
              textCapitalization: TextCapitalization.words,
              validator: (v) => v?.isEmpty == true ? 'Required' : null,
            ),
            const SizedBox(height: AdminFormConstants.fieldSpacing),
            AdminDialogInput(
              controller: _emailController,
              label: context.tr('email'),
              hint: 'merchant@example.com',
              keyboardType: TextInputType.emailAddress,
              textCapitalization: TextCapitalization.none,
              validator: (v) => v?.isEmpty == true ? 'Required' : null,
            ),
            const SizedBox(height: AdminFormConstants.fieldSpacing),
            Row(
              children: [
                Expanded(
                  child: AdminDialogInput(
                    controller: _phoneController,
                    label: context.tr('phone'),
                    hint: '+254...',
                    keyboardType: TextInputType.phone,
                    textCapitalization: TextCapitalization.none,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: AdminDialogInput(
                    controller: _cashbackController,
                    label: context.tr('cashback_rate'),
                    hint: '0.05',
                    keyboardType: TextInputType.number,
                    textCapitalization: TextCapitalization.none,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AdminFormConstants.fieldSpacing),
            AdminDialogInput(
              controller: _contactPersonController,
              label: context.tr('contact'),
              hint: 'Contact name',
              textCapitalization: TextCapitalization.words,
            ),
            const SizedBox(height: AdminFormConstants.fieldSpacing),
            AdminDialogInput(
              controller: _cityController,
              label: context.tr('city'),
              hint: 'Enter city',
              textCapitalization: TextCapitalization.words,
              validator: (v) => v?.isEmpty == true ? 'Required' : null,
            ),
            const SizedBox(height: AdminFormConstants.fieldSpacing),
            DropdownButtonFormField<String>(
              value: _selectedCountryCode,
              decoration: InputDecoration(
                labelText: 'Country',
                filled: true,
                fillColor: isDark 
                    ? Colors.white.withOpacity(0.05) 
                    : const Color(0xFFF1F5F9),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide.none,
                ),
              ),
              items: AddressData.countries.map((c) {
                return DropdownMenuItem(
                  value: c.code,
                  child: Text('${c.flag}  ${c.name}'),
                );
              }).toList(),
              validator: (v) => v?.isEmpty == true ? 'Required' : null,
              onChanged: (val) {
                if (val != null) {
                  setState(() {
                    _selectedCountryCode = val;
                    final country = AddressData.getCountry(val);
                    if (country != null && country.states.isNotEmpty) {
                      _selectedState = country.states.first;
                    } else {
                      _selectedState = null;
                    }
                  });
                }
              },
            ),
            Builder(
              builder: (context) {
                final country = AddressData.getCountry(_selectedCountryCode ?? '');
                final hasStates = country != null && country.formConfig.showState && country.states.isNotEmpty;
                if (!hasStates) return const SizedBox.shrink();
                final stateLabel = country.formConfig.stateLabel;
                return Column(
                  children: [
                    const SizedBox(height: AdminFormConstants.fieldSpacing),
                    DropdownButtonFormField<String>(
                      value: _selectedState != null && country.states.contains(_selectedState)
                          ? _selectedState
                          : null,
                      decoration: InputDecoration(
                        labelText: stateLabel,
                        filled: true,
                        fillColor: isDark 
                            ? Colors.white.withOpacity(0.05) 
                            : const Color(0xFFF1F5F9),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      items: country.states.map((s) {
                        return DropdownMenuItem(
                          value: s,
                          child: Text(s),
                        );
                      }).toList(),
                      validator: (v) => v?.isEmpty == true ? 'Required' : null,
                      onChanged: (val) {
                        if (val != null) {
                          setState(() {
                            _selectedState = val;
                          });
                        }
                      },
                    ),
                  ],
                );
              }
            ),
            const SizedBox(height: AdminFormConstants.fieldSpacing),
            AdminDialogInput(
              controller: _descriptionController,
              label: context.tr('description'),
              hint: 'Business description',
              maxLines: 2,
              textCapitalization: TextCapitalization.sentences,
            ),
            const SizedBox(height: AdminFormConstants.fieldSpacing),
            // Categories
            Row(
              children: [
                Text(
                  context.tr('categories'),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white60 : Colors.grey.shade600,
                  ),
                ),
                const SizedBox(width: 8),
                if (_selectedCategories.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AdminColors.primaryBlue.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${_selectedCategories.length} selected',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AdminColors.primaryBlue,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            if (_isCategoriesLoading)
              const SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            else if (_availableCategories.isEmpty)
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'No categories available',
                  style: TextStyle(
                    color: isDark ? Colors.white54 : Colors.black54,
                  ),
                ),
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _availableCategories.map((c) {
                  final name = (c['name'] ?? '').toString();
                  final isSelected = _selectedCategories.contains(name);
                  return AdminSelectionChip(
                    label: name,
                    isSelected: isSelected,
                    onTap: () => setState(() {
                      if (isSelected) {
                        _selectedCategories.remove(name);
                      } else {
                        _selectedCategories.add(name);
                      }
                    }),
                  );
                }).toList(),
              ),
            const SizedBox(height: AdminFormConstants.fieldSpacing),
            AdminDialogDropdown<String>(
              value: _status,
              label: context.tr('status'),
              items: [
                DropdownMenuItem(
                  value: 'pending',
                  child: Text(context.tr('pending')),
                ),
                DropdownMenuItem(
                  value: 'active',
                  child: Text(context.tr('active')),
                ),
                DropdownMenuItem(
                  value: 'suspended',
                  child: Text(context.tr('suspended')),
                ),
              ],
              onChanged: (v) => setState(() => _status = v ?? 'pending'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.tr('cancel')),
        ),
        const SizedBox(width: 12),
        ElevatedButton(
          onPressed: _isSaving ? null : _save,
          style: ElevatedButton.styleFrom(
            backgroundColor: AdminColors.primaryBlue,
            foregroundColor: Colors.white,
          ),
          child: _isSaving
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : Text(context.tr('save')),
        ),
      ],
    );
  }
}
