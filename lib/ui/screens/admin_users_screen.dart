import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../services/admin_api.dart';
import '../../services/merchant_auth_service.dart';
import '../../theme/merchant_theme.dart';
import '../widgets/roles_matrix_dialog.dart';

class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  final _api = AdminApi.instance;

  bool _isLoading = true;
  String? _error;
  List<Map<String, dynamic>> _users = [];
  final TextEditingController _searchController = TextEditingController();
  String _statusFilter = 'all';

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadUsers() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final users = await _api.fetchPlatformUsers(
        search: _searchController.text.trim(),
        status: _statusFilter != 'all' ? _statusFilter : null,
      );
      setState(() {
        _users = users;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  void _showAddUserDialog() {
    final nameController = TextEditingController();
    final emailController = TextEditingController();
    final phoneController = TextEditingController();
    final passwordController = TextEditingController();
    String selectedRole = 'plenorhub_admin';
    bool isSaving = false;
    bool obscurePassword = true;
    final isSuper = MerchantAuthService().currentSession?.isSuperAdmin ?? false;

    String generateRandomPassword() {
      const chars = 'abcdefghjkmnpqrstuvwxyzABCDEFGHJKLMNPQRSTUVWXYZ23456789!@#%*';
      final rnd = Random.secure();
      return List.generate(12, (_) => chars[rnd.nextInt(chars.length)]).join();
    }

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.add_circle_outline, color: MerchantColors.primaryTeal),
              SizedBox(width: 8),
              Text('Add Platform Administrator'),
            ],
          ),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'Full Name *',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email Address *',
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Phone Number (Optional)',
                    prefixIcon: Icon(Icons.phone),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: selectedRole,
                  decoration: const InputDecoration(
                    labelText: 'Admin Role *',
                    prefixIcon: Icon(Icons.admin_panel_settings_outlined),
                  ),
                  items: [
                    if (isSuper) ...[
                      const DropdownMenuItem(value: 'super_admin', child: Text('Super Admin')),
                      const DropdownMenuItem(value: 'platform_owner', child: Text('Platform Owner')),
                    ],
                    const DropdownMenuItem(value: 'plenorhub_admin', child: Text('PlenorHub Admin')),
                    const DropdownMenuItem(value: 'operations_manager', child: Text('Operations Manager')),
                    const DropdownMenuItem(value: 'finance_admin', child: Text('Finance Admin')),
                    const DropdownMenuItem(value: 'auditor', child: Text('Auditor')),
                    const DropdownMenuItem(value: 'product_owner', child: Text('Product Owner')),
                  ],
                  onChanged: (val) {
                    if (val != null) setDialogState(() => selectedRole = val);
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: passwordController,
                  obscureText: obscurePassword,
                  decoration: InputDecoration(
                    labelText: 'Initial Password *',
                    helperText: 'A welcome email with login credentials will be sent to this user.',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Generate Random Password',
                          icon: const Icon(Icons.auto_awesome, size: 20),
                          onPressed: () {
                            setDialogState(() {
                              passwordController.text = generateRandomPassword();
                              obscurePassword = false;
                            });
                          },
                        ),
                        IconButton(
                          icon: Icon(obscurePassword ? Icons.visibility_off : Icons.visibility),
                          onPressed: () => setDialogState(() => obscurePassword = !obscurePassword),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: isSaving
                  ? null
                  : () async {
                      final name = nameController.text.trim();
                      final email = emailController.text.trim();
                      final password = passwordController.text.trim();

                      if (name.isEmpty || email.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Name and email are required'), backgroundColor: MerchantColors.error),
                        );
                        return;
                      }
                      if (password.length < 8) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Password must be at least 8 characters'), backgroundColor: MerchantColors.error),
                        );
                        return;
                      }

                      setDialogState(() => isSaving = true);
                      try {
                        await _api.createPlatformUser({
                          'display_name': name,
                          'email': email,
                          'role': selectedRole,
                          'password': password,
                          if (phoneController.text.trim().isNotEmpty) 'phone': phoneController.text.trim(),
                        });
                        if (mounted) {
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Platform administrator created'), backgroundColor: MerchantColors.success),
                          );
                        }
                        _loadUsers();
                      } catch (e) {
                        setDialogState(() => isSaving = false);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Failed to create: $e'), backgroundColor: MerchantColors.error),
                          );
                        }
                      }
                    },
              style: FilledButton.styleFrom(backgroundColor: MerchantColors.primaryTeal),
              child: isSaving
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('Create Admin'),
            ),
          ],
        ),
      ),
    );
  }

  void _showEditUserDialog(Map<String, dynamic> user) {
    final nameController = TextEditingController(text: user['display_name'] ?? '');
    final emailController = TextEditingController(text: user['email'] ?? '');
    String status = user['status'] ?? 'active';
    bool isSaving = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Edit User Details'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: 'Display Name',
                  prefixIcon: Icon(Icons.person_outline),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: emailController,
                decoration: const InputDecoration(
                  labelText: 'Email Address',
                  prefixIcon: Icon(Icons.email_outlined),
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: status,
                decoration: const InputDecoration(
                  labelText: 'Status',
                  prefixIcon: Icon(Icons.toggle_on_outlined),
                ),
                items: const [
                  DropdownMenuItem(value: 'active', child: Text('Active')),
                  DropdownMenuItem(value: 'suspended', child: Text('Suspended')),
                  DropdownMenuItem(value: 'frozen', child: Text('Frozen')),
                ],
                onChanged: (val) {
                  if (val != null) setDialogState(() => status = val);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: isSaving
                  ? null
                  : () async {
                      setDialogState(() => isSaving = true);
                      try {
                        await _api.updatePlatformUser((user['kcc_user_id'] ?? user['id']).toString(), {
                          'display_name': nameController.text.trim(),
                          'email': emailController.text.trim(),
                          'status': status,
                        });
                        if (mounted) {
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('User updated successfully'), backgroundColor: MerchantColors.success),
                          );
                        }
                        _loadUsers();
                      } catch (e) {
                        setDialogState(() => isSaving = false);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Failed to update: $e'), backgroundColor: MerchantColors.error),
                          );
                        }
                      }
                    },
              child: isSaving
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('Save Changes'),
            ),
          ],
        ),
      ),
    );
  }

  void _showAssignRoleDialog(Map<String, dynamic> user) {
    const validRoles = [
      'super_admin',
      'platform_owner',
      'plenorhub_admin',
      'operations_manager',
      'finance_admin',
      'product_owner',
      'auditor',
    ];
    final currentRole = user['role']?.toString().toLowerCase() ?? 'plenorhub_admin';
    String selectedRole = validRoles.contains(currentRole) ? currentRole : 'plenorhub_admin';
    bool isSaving = false;
    final isSuper = MerchantAuthService().currentSession?.isSuperAdmin ?? false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Change Admin Role'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('User: ${user['display_name'] ?? user['email'] ?? user['id']}'),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: selectedRole,
                decoration: const InputDecoration(
                  labelText: 'Role',
                  prefixIcon: Icon(Icons.manage_accounts_outlined),
                ),
                items: [
                  if (isSuper) ...[
                    const DropdownMenuItem(value: 'super_admin', child: Text('Super Admin')),
                    const DropdownMenuItem(value: 'platform_owner', child: Text('Platform Owner')),
                  ],
                  const DropdownMenuItem(value: 'plenorhub_admin', child: Text('PlenorHub Admin')),
                  const DropdownMenuItem(value: 'operations_manager', child: Text('Operations Manager')),
                  const DropdownMenuItem(value: 'finance_admin', child: Text('Finance Admin')),
                  const DropdownMenuItem(value: 'product_owner', child: Text('Product Owner')),
                  const DropdownMenuItem(value: 'auditor', child: Text('Auditor')),
                ],
                onChanged: (val) {
                  if (val != null) setDialogState(() => selectedRole = val);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: isSaving
                  ? null
                  : () async {
                      setDialogState(() => isSaving = true);
                      try {
                        await _api.assignPlatformUserRole(
                          (user['kcc_user_id'] ?? user['id']).toString(),
                          selectedRole,
                        );
                        if (mounted) {
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Admin role updated successfully'), backgroundColor: MerchantColors.success),
                          );
                        }
                        _loadUsers();
                      } catch (e) {
                        setDialogState(() => isSaving = false);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Failed to assign role: $e'), backgroundColor: MerchantColors.error),
                          );
                        }
                      }
                    },
              child: isSaving
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('Save Role'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmRevokeUser(Map<String, dynamic> user) async {
    final displayName = user['display_name'] ?? user['email'] ?? 'this admin';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Revoke Access'),
        content: Text('Are you sure you want to revoke admin access for $displayName? They will no longer be able to log in to PlenorHub Portal.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.orange),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Revoke Access'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      try {
        final userId = (user['kcc_user_id'] ?? user['id']).toString();
        await _api.revokePlatformUser(userId);
        _loadUsers();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Admin access revoked successfully.'),
              backgroundColor: MerchantColors.success,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to revoke access: $e'),
              backgroundColor: MerchantColors.error,
            ),
          );
        }
      }
    }
  }

  Future<void> _confirmDeleteUser(Map<String, dynamic> user) async {
    final displayName = user['display_name'] ?? user['email'] ?? 'this admin';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Admin User'),
        content: Text('Are you sure you want to delete $displayName? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: MerchantColors.error),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      try {
        final userId = (user['kcc_user_id'] ?? user['id']).toString();
        await _api.deletePlatformUser(userId);
        _loadUsers();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Admin user deleted successfully.'),
              backgroundColor: MerchantColors.success,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to delete user: $e'),
              backgroundColor: MerchantColors.error,
            ),
          );
        }
      }
    }
  }

  void _showResetPasswordDialog(Map<String, dynamic> user) {
    final passwordController = TextEditingController();
    bool isSaving = false;
    bool obscurePassword = true;

    String generateRandomPassword() {
      const chars = 'abcdefghjkmnpqrstuvwxyzABCDEFGHJKLMNPQRSTUVWXYZ23456789!@#%*';
      final rnd = Random.secure();
      return List.generate(12, (_) => chars[rnd.nextInt(chars.length)]).join();
    }

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Direct Password Override'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Reset password for ${user['display_name'] ?? user['email'] ?? user['id']}.'),
              const SizedBox(height: 16),
              TextField(
                controller: passwordController,
                obscureText: obscurePassword,
                decoration: InputDecoration(
                  labelText: 'New Password',
                  helperText: 'An email will be sent informing the administrator of their new credentials.',
                  prefixIcon: const Icon(Icons.lock_reset),
                  suffixIcon: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Generate Random Password',
                        icon: const Icon(Icons.auto_awesome, size: 20),
                        onPressed: () {
                          setDialogState(() {
                            passwordController.text = generateRandomPassword();
                            obscurePassword = false;
                          });
                        },
                      ),
                      IconButton(
                        icon: Icon(obscurePassword ? Icons.visibility_off : Icons.visibility),
                        onPressed: () => setDialogState(() => obscurePassword = !obscurePassword),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: isSaving
                  ? null
                  : () async {
                      final pwd = passwordController.text.trim();
                      if (pwd.length < 8) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Password must be at least 8 characters'), backgroundColor: MerchantColors.error),
                        );
                        return;
                      }
                      setDialogState(() => isSaving = true);
                      try {
                        await _api.resetPlatformUserPassword(
                          (user['kcc_user_id'] ?? user['id']).toString(),
                          pwd,
                        );
                        if (mounted) {
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Password updated successfully'), backgroundColor: MerchantColors.success),
                          );
                        }
                      } catch (e) {
                        setDialogState(() => isSaving = false);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Failed to reset password: $e'), backgroundColor: MerchantColors.error),
                          );
                        }
                      }
                    },
              child: isSaving
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('Update Password'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canManageAdmins = MerchantAuthService().currentSession?.canManageAdmins ?? false;

    final totalUsers = _users.length;
    final activeUsers = _users.where((u) => u['status'] == 'active').length;
    final suspendedUsers = _users.where((u) => u['status'] == 'suspended' || u['status'] == 'frozen').length;

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final isNarrow = constraints.maxWidth < 650;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Admin Users',
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: isDark ? Colors.white : MerchantColors.lightTextPrimary,
                              ),
                            ),
                            const Text(
                              'Manage platform administrators, assign roles, and override passwords.',
                              style: TextStyle(fontSize: 13, color: Colors.grey),
                            ),
                          ],
                        ),
                      ),
                      if (!isNarrow) ...[
                        OutlinedButton.icon(
                          onPressed: () => RolesMatrixDialog.show(context),
                          icon: const Icon(Icons.shield_outlined, size: 18),
                          label: const Text('Roles & Permissions'),
                        ),
                        if (canManageAdmins) ...[
                          const SizedBox(width: 8),
                          FilledButton.icon(
                            onPressed: _showAddUserDialog,
                            icon: const Icon(Icons.add, size: 18),
                            label: const Text('Add Admin'),
                            style: FilledButton.styleFrom(
                              backgroundColor: MerchantColors.primaryTeal,
                            ),
                          ),
                        ],
                        const SizedBox(width: 8),
                        IconButton(
                          onPressed: _loadUsers,
                          icon: const Icon(Icons.refresh),
                          tooltip: 'Refresh',
                        ),
                      ],
                    ],
                  ),
                  if (isNarrow) ...[
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () => RolesMatrixDialog.show(context),
                          icon: const Icon(Icons.shield_outlined, size: 18),
                          label: const Text('Roles & Permissions'),
                        ),
                        if (canManageAdmins)
                          FilledButton.icon(
                            onPressed: _showAddUserDialog,
                            icon: const Icon(Icons.add, size: 18),
                            label: const Text('Add Admin'),
                            style: FilledButton.styleFrom(
                              backgroundColor: MerchantColors.primaryTeal,
                            ),
                          ),
                        IconButton(
                          onPressed: _loadUsers,
                          icon: const Icon(Icons.refresh),
                          tooltip: 'Refresh',
                        ),
                      ],
                    ),
                  ],
                ],
              );
            },
          ),
          const SizedBox(height: 20),

          // Stats Overview
          LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth < 650) {
                return Column(
                  children: [
                    _buildStatCard('Total Users', totalUsers.toString(), Icons.people, Colors.blue, isDark),
                    const SizedBox(height: 10),
                    _buildStatCard('Active Users', activeUsers.toString(), Icons.check_circle, Colors.green, isDark),
                    const SizedBox(height: 10),
                    _buildStatCard('Suspended/Frozen', suspendedUsers.toString(), Icons.block, Colors.orange, isDark),
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(
                    child: _buildStatCard('Total Users', totalUsers.toString(), Icons.people, Colors.blue, isDark),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildStatCard('Active Users', activeUsers.toString(), Icons.check_circle, Colors.green, isDark),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildStatCard('Suspended/Frozen', suspendedUsers.toString(), Icons.block, Colors.orange, isDark),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 20),

          // Search and Filters
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  onSubmitted: (_) => _loadUsers(),
                  decoration: InputDecoration(
                    hintText: 'Search by name, email, or user ID...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.arrow_forward),
                      onPressed: _loadUsers,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              DropdownButton<String>(
                value: _statusFilter,
                items: const [
                  DropdownMenuItem(value: 'all', child: Text('All Statuses')),
                  DropdownMenuItem(value: 'active', child: Text('Active')),
                  DropdownMenuItem(value: 'suspended', child: Text('Suspended')),
                  DropdownMenuItem(value: 'frozen', child: Text('Frozen')),
                ],
                onChanged: (val) {
                  if (val != null) {
                    setState(() => _statusFilter = val);
                    _loadUsers();
                  }
                },
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Table / List
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.error_outline, size: 48, color: MerchantColors.error),
                            const SizedBox(height: 16),
                            Text(_error!, style: const TextStyle(color: MerchantColors.error)),
                            const SizedBox(height: 16),
                            ElevatedButton(onPressed: _loadUsers, child: const Text('Retry')),
                          ],
                        ),
                      )
                    : _users.isEmpty
                        ? const Center(child: Text('No users found.'))
                        : ListView.builder(
                            itemCount: _users.length,
                            itemBuilder: (context, index) {
                              final user = _users[index];
                              final displayName = user['display_name'] ?? 'No Name';
                              final email = user['email'] ?? user['phone'] ?? 'No Email';
                              final status = user['status'] ?? 'active';
                              final userId = (user['kcc_user_id'] ?? user['id'] ?? '').toString();

                              return Card(
                                margin: const EdgeInsets.only(bottom: 12),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  side: BorderSide(color: isDark ? Colors.white12 : Colors.black12),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        crossAxisAlignment: CrossAxisAlignment.center,
                                        children: [
                                          CircleAvatar(
                                            radius: 20,
                                            backgroundColor: MerchantColors.primaryTeal.withValues(alpha: 0.15),
                                            child: Text(
                                              displayName.isNotEmpty ? displayName[0].toUpperCase() : 'U',
                                              style: const TextStyle(
                                                color: MerchantColors.primaryTeal,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  displayName,
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 15,
                                                  ),
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                                const SizedBox(height: 2),
                                                Text(
                                                  email,
                                                  style: TextStyle(
                                                    fontSize: 13,
                                                    color: isDark ? Colors.white70 : MerchantColors.lightTextSecondary,
                                                  ),
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ],
                                            ),
                                          ),
                                          if (canManageAdmins)
                                            PopupMenuButton<String>(
                                              icon: const Icon(Icons.more_vert, size: 20),
                                              itemBuilder: (context) => [
                                                const PopupMenuItem(
                                                  value: 'role',
                                                  child: Row(
                                                    children: [
                                                      Icon(Icons.admin_panel_settings_outlined, size: 18, color: MerchantColors.primaryTeal),
                                                      SizedBox(width: 8),
                                                      Text('Change Admin Role'),
                                                    ],
                                                  ),
                                                ),
                                                const PopupMenuItem(
                                                  value: 'password',
                                                  child: Row(
                                                    children: [
                                                      Icon(Icons.lock_reset, size: 18, color: Colors.amber),
                                                      SizedBox(width: 8),
                                                      Text('Reset Password'),
                                                    ],
                                                  ),
                                                ),
                                                const PopupMenuItem(
                                                  value: 'edit',
                                                  child: Row(
                                                    children: [
                                                      Icon(Icons.edit_outlined, size: 18),
                                                      SizedBox(width: 8),
                                                      Text('Edit Details'),
                                                    ],
                                                  ),
                                                ),
                                                const PopupMenuItem(
                                                  value: 'revoke',
                                                  child: Row(
                                                    children: [
                                                      Icon(Icons.block_outlined, size: 18, color: Colors.orange),
                                                      SizedBox(width: 8),
                                                      Text('Revoke Access', style: TextStyle(color: Colors.orange)),
                                                    ],
                                                  ),
                                                ),
                                                const PopupMenuItem(
                                                  value: 'delete',
                                                  child: Row(
                                                    children: [
                                                      Icon(Icons.delete_outline, size: 18, color: MerchantColors.error),
                                                      SizedBox(width: 8),
                                                      Text('Delete', style: TextStyle(color: MerchantColors.error)),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                              onSelected: (value) {
                                                if (value == 'role') {
                                                  _showAssignRoleDialog(user);
                                                } else if (value == 'password') {
                                                  _showResetPasswordDialog(user);
                                                } else if (value == 'edit') {
                                                  _showEditUserDialog(user);
                                                } else if (value == 'revoke') {
                                                  _confirmRevokeUser(user);
                                                } else if (value == 'delete') {
                                                  _confirmDeleteUser(user);
                                                }
                                              },
                                            ),
                                        ],
                                      ),
                                      const SizedBox(height: 10),
                                      const Divider(height: 1),
                                      const SizedBox(height: 10),
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 6,
                                        crossAxisAlignment: WrapCrossAlignment.center,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: MerchantColors.primaryTeal.withValues(alpha: 0.15),
                                              borderRadius: BorderRadius.circular(12),
                                            ),
                                            child: Text(
                                              (user['role'] ?? 'USER').toString().toUpperCase().replaceAll('_', ' '),
                                              style: const TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.bold,
                                                color: MerchantColors.primaryTeal,
                                              ),
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: (status == 'active' ? Colors.green : Colors.orange).withValues(alpha: 0.15),
                                              borderRadius: BorderRadius.circular(12),
                                            ),
                                            child: Text(
                                              status.toUpperCase(),
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.bold,
                                                color: status == 'active' ? Colors.green : Colors.orange,
                                              ),
                                            ),
                                          ),
                                          InkWell(
                                            onTap: () {
                                              if (userId.isNotEmpty) {
                                                Clipboard.setData(ClipboardData(text: userId));
                                                ScaffoldMessenger.of(context).showSnackBar(
                                                  const SnackBar(content: Text('User ID copied to clipboard'), duration: Duration(seconds: 1)),
                                                );
                                              }
                                            },
                                            borderRadius: BorderRadius.circular(8),
                                            child: Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                              decoration: BoxDecoration(
                                                color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.05),
                                                borderRadius: BorderRadius.circular(8),
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Text(
                                                    'ID: ${userId.length > 12 ? "${userId.substring(0, 12)}..." : userId}',
                                                    style: const TextStyle(fontSize: 11, fontFamily: 'monospace'),
                                                  ),
                                                  const SizedBox(width: 4),
                                                  const Icon(Icons.copy, size: 12),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(String label, String value, IconData icon, Color color, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.04) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isDark ? Colors.white10 : Colors.black12),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
