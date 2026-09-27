import 'package:flutter/material.dart';
import '../../services/merchant_api.dart';
import '../../services/merchant_auth_service.dart';

/// Localized strings for Staff Management
class _StaffStrings {
  final bool isChinese;
  _StaffStrings(this.isChinese);

  String get title => isChinese ? '员工管理' : 'Staff Management';
  String get addStaff => isChinese ? '添加员工' : 'Add Staff';
  String get addStaffTitle => isChinese ? '添加员工' : 'Add Staff Member';
  String get fullName => isChinese ? '全名' : 'Full Name';
  String get fullNameHint => isChinese ? '张三' : 'John Doe';
  String get email => isChinese ? '电子邮箱' : 'Email Address';
  String get emailHint => isChinese ? 'staff@example.com' : 'staff@example.com';
  String get role => isChinese ? '角色' : 'Role';
  String get adminRole => isChinese ? '管理员' : 'Merchant Admin';
  String get adminRoleDesc => isChinese ? '完全访问所有功能' : 'Full access to all features';
  String get staffRole => isChinese ? '员工' : 'Merchant Staff';
  String get staffRoleDesc => isChinese ? '自定义权限' : 'Custom permissions';
  String get permissions => isChinese ? '权限' : 'Permissions';
  String get basicPermissions => isChinese ? '基本权限' : 'Basic Permissions';
  String get advancedPermissions => isChinese ? '高级权限' : 'Advanced Permissions';
  String get cancel => isChinese ? '取消' : 'Cancel';
  String get add => isChinese ? '添加' : 'Add';
  String get save => isChinese ? '保存' : 'Save';
  String get remove => isChinese ? '移除' : 'Remove';
  String get editPermissions => isChinese ? '编辑权限' : 'Edit Permissions';
  String get removeStaff => isChinese ? '移除员工?' : 'Remove Staff Member?';
  String get noPermission => isChinese ? '您没有权限管理员工' : 'You don\'t have permission to manage staff';
  String get noStaff => isChinese ? '暂无员工' : 'No staff members yet';
  String get noStaffHint => isChinese ? '添加员工来帮助管理您的商店' : 'Add staff to help manage your store';
  String get pleaseEnterName => isChinese ? '请输入姓名' : 'Please enter a name';
  String get pleaseEnterEmail => isChinese ? '请输入电子邮箱' : 'Please enter an email address';
  String get staffAdded => isChinese ? '员工添加成功' : 'Staff member added successfully';
  String get staffUpdated => isChinese ? '员工更新成功' : 'Staff member updated';
  String get staffRemoved => isChinese ? '员工已移除' : 'Staff member removed';
  String get admin => isChinese ? '管理员' : 'Admin';
  String get staff => isChinese ? '员工' : 'Staff';
  String get retry => isChinese ? '重试' : 'Retry';
  String get credentialsSent => isChinese ? '登录凭据已发送至邮箱' : 'Login credentials will be sent to their email';
  
  // Permission labels
  String permLabel(String key) {
    final enLabels = {
      'products:read': 'View products',
      'products:write': 'Create and edit products',
      'products:delete': 'Delete products',
      'orders:read': 'View orders',
      'orders:write': 'Update order status',
      'settings:read': 'View merchant settings',
      'settings:write': 'Update merchant settings',
      'analytics:read': 'View analytics and dashboard',
      'staff:manage': 'Manage staff members',
      'discounts:manage': 'Manage discounts',
      'shipping:manage': 'Manage shipping',
    };
    final zhLabels = {
      'products:read': '查看商品',
      'products:write': '创建和编辑商品',
      'products:delete': '删除商品',
      'orders:read': '查看订单',
      'orders:write': '更新订单状态',
      'settings:read': '查看商户设置',
      'settings:write': '更新商户设置',
      'analytics:read': '查看分析数据',
      'staff:manage': '管理员工',
      'discounts:manage': '管理折扣',
      'shipping:manage': '管理配送',
    };
    return (isChinese ? zhLabels : enLabels)[key] ?? key.split(':').last;
  }
}

/// Staff Management Screen
/// Allows merchant admins to add, edit, and remove staff members with custom permissions
class StaffManagementScreen extends StatefulWidget {
  const StaffManagementScreen({super.key});

  @override
  State<StaffManagementScreen> createState() => _StaffManagementScreenState();
}

class _StaffManagementScreenState extends State<StaffManagementScreen> {
  final MerchantApi _api = MerchantApi();
  final MerchantAuthService _authService = MerchantAuthService();
  
  List<Map<String, dynamic>> _staff = [];
  // ignore: unused_field
  Map<String, String> _availablePermissions = {};
  bool _isLoading = true;
  String? _error;

  // Basic permissions (pre-selected by default) - Products + Orders + Analytics
  static const _basicPermissionKeys = [
    'products:read',
    'products:write',
    'products:delete',
    'orders:read',
    'orders:write',
    'analytics:read',
  ];
  
  // Advanced permissions (hidden under dropdown)
  static const _advancedPermissionKeys = [
    'settings:read',
    'settings:write',
    'staff:manage',
    'discounts:manage',
    'shipping:manage',
  ];

  _StaffStrings get _s {
    final locale = Localizations.localeOf(context);
    return _StaffStrings(locale.languageCode == 'zh');
  }

  @override
  void initState() {
    super.initState();
    _loadStaff();
  }

  Future<void> _loadStaff() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final response = await _api.fetchStaff();
      setState(() {
        _staff = (response['data'] as List<dynamic>?)
            ?.map((e) => e as Map<String, dynamic>)
            .toList() ?? [];
        _availablePermissions = (response['available_permissions'] as Map<String, dynamic>?)
            ?.map((k, v) => MapEntry(k, v.toString())) ?? {};
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = _cleanErrorMessage(e);
        _isLoading = false;
      });
    }
  }

  String _cleanErrorMessage(dynamic e) {
    var str = e.toString();
    if (str.startsWith('Exception: ')) {
      str = str.substring(11);
    }
    return str;
  }

  Future<void> _showAddStaffDialog() async {
    final nameController = TextEditingController();
    final emailController = TextEditingController();
    String selectedRole = 'merchant_staff';
    // Pre-select basic permissions
    List<String> selectedPermissions = List.from(_basicPermissionKeys);
    bool showAdvanced = false;
    bool isSubmitting = false;
    String? dialogError;

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return Dialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            child: Container(
              width: 480, // Increased width
              constraints: const BoxConstraints(maxHeight: 680),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Header with gradient
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Theme.of(context).primaryColor,
                          Theme.of(context).primaryColor.withOpacity(0.8),
                        ],
                      ),
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(Icons.person_add, color: Colors.white, size: 24),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Text(
                                _s.addStaffTitle,
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.close, color: Colors.white70),
                              onPressed: () => Navigator.pop(context),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _s.credentialsSent,
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.8),
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Content
                  Flexible(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Name field
                          _buildTextField(
                            controller: nameController,
                            label: _s.fullName,
                            hint: _s.fullNameHint,
                            icon: Icons.person_outline,
                          ),
                          const SizedBox(height: 16),
                          // Email field
                          _buildTextField(
                            controller: emailController,
                            label: _s.email,
                            hint: _s.emailHint,
                            icon: Icons.email_outlined,
                            keyboardType: TextInputType.emailAddress,
                          ),
                          const SizedBox(height: 24),
                          // Role selection
                          Text(
                            _s.role,
                            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                          ),
                          const SizedBox(height: 8),
                          _buildRoleCard(
                            title: _s.adminRole,
                            subtitle: _s.adminRoleDesc,
                            icon: Icons.admin_panel_settings,
                            color: Colors.amber,
                            isSelected: selectedRole == 'merchant_admin',
                            onTap: () => setDialogState(() => selectedRole = 'merchant_admin'),
                          ),
                          const SizedBox(height: 8),
                          _buildRoleCard(
                            title: _s.staffRole,
                            subtitle: _s.staffRoleDesc,
                            icon: Icons.badge_outlined,
                            color: Colors.blue,
                            isSelected: selectedRole == 'merchant_staff',
                            onTap: () => setDialogState(() => selectedRole = 'merchant_staff'),
                          ),
                          // Permissions (only for staff role)
                          if (selectedRole == 'merchant_staff') ...[
                            const SizedBox(height: 24),
                            Text(
                              _s.basicPermissions,
                              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                            ),
                            const SizedBox(height: 8),
                            ..._basicPermissionKeys.map((key) => _buildPermissionTile(
                              key: key,
                              label: _s.permLabel(key),
                              isSelected: selectedPermissions.contains(key),
                              onChanged: (v) {
                                setDialogState(() {
                                  if (v == true) {
                                    selectedPermissions.add(key);
                                  } else {
                                    selectedPermissions.remove(key);
                                  }
                                });
                              },
                            )),
                            const SizedBox(height: 16),
                            // Advanced permissions (collapsible)
                            InkWell(
                              onTap: () => setDialogState(() => showAdvanced = !showAdvanced),
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                decoration: BoxDecoration(
                                  color: Theme.of(context).colorScheme.surfaceContainerHighest.withOpacity(0.5),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      showAdvanced ? Icons.expand_less : Icons.expand_more,
                                      color: Theme.of(context).colorScheme.primary,
                                    ),
                                    const SizedBox(width: 12),
                                    Text(
                                      _s.advancedPermissions,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        color: Theme.of(context).colorScheme.primary,
                                      ),
                                    ),
                                    const Spacer(),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        '${selectedPermissions.where((p) => _advancedPermissionKeys.contains(p)).length}/${_advancedPermissionKeys.length}',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: Theme.of(context).colorScheme.primary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            if (showAdvanced) ...[
                              const SizedBox(height: 8),
                              ..._advancedPermissionKeys.map((key) => _buildPermissionTile(
                                key: key,
                                label: _s.permLabel(key),
                                isSelected: selectedPermissions.contains(key),
                                onChanged: (v) {
                                  setDialogState(() {
                                    if (v == true) {
                                      selectedPermissions.add(key);
                                    } else {
                                      selectedPermissions.remove(key);
                                    }
                                  });
                                },
                              )),
                            ],
                          ],
                        ],
                      ),
                    ),
                  ),
                  if (dialogError != null)
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.fromLTRB(24, 0, 24, 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.red.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.red.withOpacity(0.3)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.error_outline, color: Colors.red, size: 18),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              dialogError!,
                              style: const TextStyle(color: Colors.red, fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    ),
                  // Actions
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surfaceContainerHighest.withOpacity(0.3),
                      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(20)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: isSubmitting ? null : () => Navigator.pop(context),
                          child: Text(_s.cancel),
                        ),
                        const SizedBox(width: 12),
                        FilledButton.icon(
                          onPressed: isSubmitting
                              ? null
                              : () async {
                                  final name = nameController.text.trim();
                                  final email = emailController.text.trim();
                                  if (name.isEmpty) {
                                    setDialogState(() => dialogError = _s.pleaseEnterName);
                                    return;
                                  }
                                  if (email.isEmpty) {
                                    setDialogState(() => dialogError = _s.pleaseEnterEmail);
                                    return;
                                  }
                                  setDialogState(() {
                                    isSubmitting = true;
                                    dialogError = null;
                                  });
                                  try {
                                    await _api.addStaff(
                                      name: name,
                                      email: email,
                                      role: selectedRole,
                                      permissions: selectedRole == 'merchant_staff' ? selectedPermissions : null,
                                    );
                                    if (context.mounted) {
                                      Navigator.pop(context);
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(content: Text(_s.staffAdded), backgroundColor: Colors.green),
                                      );
                                    }
                                    await _loadStaff();
                                  } catch (e) {
                                    setDialogState(() {
                                      isSubmitting = false;
                                      dialogError = _cleanErrorMessage(e);
                                    });
                                  }
                                },
                          icon: isSubmitting
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                )
                              : const Icon(Icons.check, size: 18),
                          label: Text(_s.add),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType? keyboardType,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      textCapitalization: keyboardType == null ? TextCapitalization.words : TextCapitalization.none,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon),
        filled: true,
        fillColor: Theme.of(context).colorScheme.surfaceContainerHighest.withOpacity(0.3),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Theme.of(context).colorScheme.primary, width: 2),
        ),
      ),
    );
  }

  Widget _buildRoleCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required MaterialColor color,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? color.withOpacity(0.1) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? color : Colors.grey.withOpacity(0.3),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withOpacity(0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color[700], size: 22),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: isSelected ? color[700] : null,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
            Radio<bool>(
              value: true,
              groupValue: isSelected,
              onChanged: (_) => onTap(),
              activeColor: color[700],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPermissionTile({
    required String key,
    required String label,
    required bool isSelected,
    required ValueChanged<bool?> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: InkWell(
        onTap: () => onChanged(!isSelected),
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Row(
            children: [
              SizedBox(
                width: 24,
                height: 24,
                child: Checkbox(
                  value: isSelected,
                  onChanged: onChanged,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(child: Text(label, style: const TextStyle(fontSize: 14))),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showEditStaffDialog(Map<String, dynamic> staff) async {
    String selectedRole = staff['role'] as String? ?? 'merchant_staff';
    List<String> selectedPermissions = List<String>.from(staff['permissions'] as List? ?? []);
    bool showAdvanced = selectedPermissions.any((p) => _advancedPermissionKeys.contains(p));
    bool isSaving = false;
    String? editError;
    final nameController = TextEditingController(text: staff['name'] as String? ?? '');
    final emailController = TextEditingController(text: staff['email'] as String? ?? '');
    final editFormKey = GlobalKey<FormState>();

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return Dialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            child: Container(
              width: 480,
              constraints: const BoxConstraints(maxHeight: 600),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Header
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surfaceContainerHighest,
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: staff['role'] == 'merchant_admin' 
                              ? Colors.amber[100] 
                              : Colors.blue[100],
                          child: Icon(
                            staff['role'] == 'merchant_admin' ? Icons.star : Icons.person,
                            color: staff['role'] == 'merchant_admin' 
                                ? Colors.amber[700] 
                                : Colors.blue[700],
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                staff['name'] as String? ?? 'Unknown',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                              ),
                              Text(
                                staff['email'] as String? ?? '',
                                style: TextStyle(color: Colors.grey[600], fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                  ),
                  // Content
                  Flexible(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      child: Form(
                        key: editFormKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            TextFormField(
                              controller: nameController,
                              decoration: InputDecoration(
                                labelText: _s.isChinese ? '员工姓名' : 'Staff Name',
                                prefixIcon: const Icon(Icons.person_outline),
                                border: const OutlineInputBorder(),
                              ),
                              validator: (v) => (v == null || v.trim().isEmpty) ? 'Name is required' : null,
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: emailController,
                              decoration: InputDecoration(
                                labelText: _s.isChinese ? '电子邮箱' : 'Email Address',
                                prefixIcon: const Icon(Icons.email_outlined),
                                border: const OutlineInputBorder(),
                              ),
                              keyboardType: TextInputType.emailAddress,
                              validator: (v) {
                                if (v == null || v.trim().isEmpty) return 'Email is required';
                                if (!RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(v.trim())) return 'Invalid email';
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),
                            Text(_s.role, style: const TextStyle(fontWeight: FontWeight.w600)),
                            const SizedBox(height: 8),
                          _buildRoleCard(
                            title: _s.adminRole,
                            subtitle: _s.adminRoleDesc,
                            icon: Icons.admin_panel_settings,
                            color: Colors.amber,
                            isSelected: selectedRole == 'merchant_admin',
                            onTap: () => setDialogState(() => selectedRole = 'merchant_admin'),
                          ),
                          const SizedBox(height: 8),
                          _buildRoleCard(
                            title: _s.staffRole,
                            subtitle: _s.staffRoleDesc,
                            icon: Icons.badge_outlined,
                            color: Colors.blue,
                            isSelected: selectedRole == 'merchant_staff',
                            onTap: () => setDialogState(() => selectedRole = 'merchant_staff'),
                          ),
                          if (selectedRole == 'merchant_staff') ...[
                            const SizedBox(height: 20),
                            Text(_s.basicPermissions, style: const TextStyle(fontWeight: FontWeight.w600)),
                            const SizedBox(height: 8),
                            ..._basicPermissionKeys.map((key) => _buildPermissionTile(
                              key: key,
                              label: _s.permLabel(key),
                              isSelected: selectedPermissions.contains(key),
                              onChanged: (v) {
                                setDialogState(() {
                                  if (v == true) selectedPermissions.add(key);
                                  else selectedPermissions.remove(key);
                                });
                              },
                            )),
                            const SizedBox(height: 12),
                            InkWell(
                              onTap: () => setDialogState(() => showAdvanced = !showAdvanced),
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                decoration: BoxDecoration(
                                  color: Theme.of(context).colorScheme.surfaceContainerHighest.withOpacity(0.5),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  children: [
                                    Icon(showAdvanced ? Icons.expand_less : Icons.expand_more,
                                      color: Theme.of(context).colorScheme.primary),
                                    const SizedBox(width: 12),
                                    Text(_s.advancedPermissions,
                                      style: TextStyle(fontWeight: FontWeight.w600,
                                        color: Theme.of(context).colorScheme.primary)),
                                    const Spacer(),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        '${selectedPermissions.where((p) => _advancedPermissionKeys.contains(p)).length}/${_advancedPermissionKeys.length}',
                                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600,
                                          color: Theme.of(context).colorScheme.primary),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            if (showAdvanced)
                              ..._advancedPermissionKeys.map((key) => _buildPermissionTile(
                                key: key,
                                label: _s.permLabel(key),
                                isSelected: selectedPermissions.contains(key),
                                onChanged: (v) {
                                  setDialogState(() {
                                    if (v == true) selectedPermissions.add(key);
                                    else selectedPermissions.remove(key);
                                  });
                                },
                              )),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
                  if (editError != null)
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.red.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.red.withOpacity(0.3)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.error_outline, color: Colors.red, size: 18),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              editError!,
                              style: const TextStyle(color: Colors.red, fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    ),
                  // Actions
                  Container(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: isSaving ? null : () => Navigator.pop(context),
                          child: Text(_s.cancel),
                        ),
                        const SizedBox(width: 12),
                        FilledButton(
                          onPressed: isSaving
                              ? null
                              : () async {
                                  if (!editFormKey.currentState!.validate()) return;
                                  setDialogState(() {
                                    isSaving = true;
                                    editError = null;
                                  });
                                  try {
                                    await _api.updateStaff(
                                      staffId: staff['id'] as int,
                                      name: nameController.text.trim(),
                                      email: emailController.text.trim(),
                                      role: selectedRole,
                                      permissions: selectedRole == 'merchant_staff' ? selectedPermissions : [],
                                    );
                                    if (context.mounted) {
                                      Navigator.pop(context);
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(content: Text(_s.staffUpdated), backgroundColor: Colors.green),
                                      );
                                    }
                                    await _loadStaff();
                                  } catch (e) {
                                    setDialogState(() {
                                      isSaving = false;
                                      editError = _cleanErrorMessage(e);
                                    });
                                  }
                                },
                          child: isSaving
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                )
                              : Text(_s.save),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _confirmRemoveStaff(Map<String, dynamic> staff) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(_s.removeStaff),
        content: Text('${staff['name'] ?? staff['email']}'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(_s.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: Text(_s.remove),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _removeStaff(staff['id'] as int);
    }
  }

  Future<void> _removeStaff(int staffId) async {
    try {
      await _api.removeStaff(staffId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_s.staffRemoved), backgroundColor: Colors.green),
        );
      }
      await _loadStaff();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_cleanErrorMessage(e)), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = _authService.currentSession;
    final hasPermission = (session?.isMerchantAdmin ?? false) || (session?.hasPermission('staff:manage') ?? false);

    if (!hasPermission) {
      return Scaffold(
        appBar: AppBar(title: Text(_s.title)),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.lock_outline, size: 48, color: Colors.grey[500]),
              ),
              const SizedBox(height: 20),
              Text(_s.noPermission, style: TextStyle(color: Colors.grey[600])),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(_s.title),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadStaff,
            tooltip: _s.retry,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddStaffDialog,
        icon: const Icon(Icons.person_add_alt_1),
        label: Text(_s.addStaff),
        elevation: 2,
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.red[50],
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.error_outline, size: 48, color: Colors.red[400]),
            ),
            const SizedBox(height: 20),
            Text('Error: $_error', textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _loadStaff,
              icon: const Icon(Icons.refresh),
              label: Text(_s.retry),
            ),
          ],
        ),
      );
    }

    if (_staff.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer.withOpacity(0.3),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.people_outline,
                size: 56,
                color: Theme.of(context).colorScheme.primary.withOpacity(0.7),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              _s.noStaff,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(
              _s.noStaffHint,
              style: TextStyle(color: Colors.grey[600]),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _staff.length,
      itemBuilder: (context, index) {
        final staff = _staff[index];
        return _buildStaffCard(staff);
      },
    );
  }

  Widget _buildStaffCard(Map<String, dynamic> staff) {
    final isAdmin = staff['role'] == 'merchant_admin';
    final permissions = (staff['permissions'] as List?)?.cast<String>() ?? [];
    final color = isAdmin ? Colors.amber : Colors.blue;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Theme.of(context).colorScheme.outlineVariant.withOpacity(0.5),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: InkWell(
        onTap: () => _showEditStaffDialog(staff),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Avatar
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [color[400]!, color[600]!],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  isAdmin ? Icons.star_rounded : Icons.person_rounded,
                  color: Colors.white,
                  size: 26,
                ),
              ),
              const SizedBox(width: 16),
              // Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            staff['name'] as String? ?? staff['email'] as String? ?? 'Unknown',
                            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [color[100]!, color[50]!],
                            ),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            isAdmin ? _s.admin : _s.staff,
                            style: TextStyle(
                              fontSize: 11,
                              color: color[800],
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      staff['email'] as String? ?? '',
                      style: TextStyle(color: Colors.grey[600], fontSize: 13),
                    ),
                    if (!isAdmin && permissions.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: permissions.take(3).map((p) => Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            _s.permLabel(p),
                            style: TextStyle(
                              fontSize: 11,
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                          ),
                        )).toList(),
                      ),
                    ],
                  ],
                ),
              ),
              // Menu
              PopupMenuButton<String>(
                icon: Icon(Icons.more_vert, color: Colors.grey[500]),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                onSelected: (value) {
                  if (value == 'edit') {
                    _showEditStaffDialog(staff);
                  } else if (value == 'remove') {
                    _confirmRemoveStaff(staff);
                  }
                },
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        const Icon(Icons.edit_outlined, size: 20),
                        const SizedBox(width: 12),
                        Text(_s.editPermissions),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'remove',
                    child: Row(
                      children: [
                        Icon(Icons.delete_outline, size: 20, color: Colors.red[600]),
                        const SizedBox(width: 12),
                        Text(_s.remove, style: TextStyle(color: Colors.red[600])),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
