import 'package:flutter/material.dart';

import '../../services/localization_service.dart';
import '../../services/merchant_auth_service.dart';
import '../../services/settings_service.dart';
import '../../theme/merchant_theme.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({
    super.key,
    this.onPasswordChanged,
    this.onLogout,
    this.passwordWarning,
  });

  final VoidCallback? onPasswordChanged;
  final VoidCallback? onLogout;
  final Map<String, dynamic>? passwordWarning;

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _authService = MerchantAuthService();
  final _settings = SettingsService.instance;
  
  bool _isLoading = false;
  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;
  String? _error;

  // Password requirement states
  bool _hasMinLength = false;
  bool _hasUppercase = false;
  bool _hasNumber = false;
  bool _hasSpecialChar = false;
  bool _passwordsMatch = false;

  @override
  void initState() {
    super.initState();
    _newPasswordController.addListener(_validatePassword);
    _confirmPasswordController.addListener(_validatePassword);
  }

  @override
  void dispose() {
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _validatePassword() {
    final password = _newPasswordController.text;
    final confirm = _confirmPasswordController.text;
    
    setState(() {
      _hasMinLength = password.length >= 6;
      _hasUppercase = password.contains(RegExp(r'[A-Z]'));
      _hasNumber = password.contains(RegExp(r'[0-9]'));
      _hasSpecialChar = password.contains(RegExp(r'[!@#$%^&*(),.?":{}|<>_\-+=\[\]\\\/`~]'));
      _passwordsMatch = password.isNotEmpty && password == confirm;
    });
  }

  bool get _isPasswordValid => _hasMinLength && _hasUppercase && _hasNumber && _hasSpecialChar && _passwordsMatch;

  bool get _isSharedIdentity => widget.passwordWarning?['is_shared_identity'] == true;

  String get _warningMessage {
    final msg = widget.passwordWarning?['message'] as String?;
    if (msg != null) return msg;
    final apps = widget.passwordWarning?['connected_apps'] as List<dynamic>?;
    final names = apps?.map((a) => (a as Map<String, dynamic>)['display_name']?.toString() ?? '').where((n) => n.isNotEmpty).toList() ?? [];
    if (names.isEmpty) return 'This account is managed by KCC ID. Changes will apply across all connected apps.';
    return 'This account is managed by KCC ID. Changing your password will also apply to: ${names.join(', ')}.';
  }

  List<String> get _connectedAppNames {
    final apps = widget.passwordWarning?['connected_apps'] as List<dynamic>?;
    if (apps == null) return [];
    return apps.map((a) => (a as Map<String, dynamic>)['display_name']?.toString() ?? '').where((n) => n.isNotEmpty).toList();
  }

  Future<void> _handleLogout() async {
    try {
      await _authService.logout();
    } catch (_) {}
    widget.onLogout?.call();
    MerchantAuthService.onAuthFailure?.call();
  }

  IconData _themeIconForMode(ThemeMode mode) {
    return switch (mode) {
      ThemeMode.system => Icons.brightness_auto_outlined,
      ThemeMode.light => Icons.light_mode_rounded,
      ThemeMode.dark => Icons.dark_mode_rounded,
    };
  }

  String _themeLabelForMode(ThemeMode mode) {
    return switch (mode) {
      ThemeMode.system => 'System',
      ThemeMode.light => 'Light',
      ThemeMode.dark => 'Dark',
    };
  }

  Future<void> _handleChangePassword() async {
    if (!_formKey.currentState!.validate()) return;

    if (!_isPasswordValid) {
      setState(() => _error = 'Please ensure all password requirements are met');
      return;
    }

    // Show confirmation dialog if shared identity
    if (_isSharedIdentity && _connectedAppNames.isNotEmpty) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: Colors.amber.shade700),
              const SizedBox(width: 8),
              const Text('Confirm Password Change'),
            ],
          ),
          content: Text(
            'This will change your password for all connected apps:\n\n'
            '${_connectedAppNames.map((n) => '  \u2022 $n').join('\n')}\n\n'
            'Are you sure you want to continue?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: FilledButton.styleFrom(
                backgroundColor: Colors.amber.shade700,
              ),
              child: const Text('Change Password'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      await _authService.changePassword(
        currentPassword: _currentPasswordController.text,
        newPassword: _newPasswordController.text,
      );
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white),
                const SizedBox(width: 12),
                const Text('Password changed successfully!'),
              ],
            ),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
        widget.onPasswordChanged?.call();
      }
    } catch (e) {
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Widget _buildRequirementRow(String text, bool isMet, bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              color: isMet ? Colors.green : Colors.transparent,
              border: Border.all(
                color: isMet ? Colors.green : (isDark ? Colors.white30 : Colors.grey.shade400),
                width: 2,
              ),
              borderRadius: BorderRadius.circular(10),
            ),
            child: isMet
                ? const Icon(Icons.check, size: 14, color: Colors.white)
                : null,
          ),
          const SizedBox(width: 12),
          Text(
            text,
            style: TextStyle(
              fontSize: 13,
              color: isMet
                  ? (isDark ? Colors.green.shade400 : Colors.green.shade700)
                  : (isDark ? MerchantColors.darkTextSecondary : Colors.grey.shade600),
              fontWeight: isMet ? FontWeight.w500 : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? MerchantColors.darkBackground : MerchantColors.lightBackground,
      body: SafeArea(
        child: Column(
          children: [
            // Top action bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton.icon(
                    onPressed: _isLoading ? null : _handleLogout,
                    icon: Icon(
                      Icons.logout,
                      size: 16,
                      color: isDark ? MerchantColors.darkTextSecondary : MerchantColors.lightTextSecondary,
                    ),
                    label: Text(
                      'Log out',
                      style: TextStyle(
                        fontSize: 13,
                        color: isDark ? MerchantColors.darkTextSecondary : MerchantColors.lightTextSecondary,
                      ),
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Theme toggle
                      PopupMenuButton<ThemeMode>(
                        tooltip: 'Theme',
                        onSelected: _settings.setThemeMode,
                        itemBuilder: (context) => ThemeMode.values
                            .map(
                              (mode) => PopupMenuItem<ThemeMode>(
                                value: mode,
                                child: Row(
                                  children: [
                                    if (_settings.themeMode == mode)
                                      const Icon(Icons.check, size: 18)
                                    else
                                      const SizedBox(width: 18),
                                    const SizedBox(width: 8),
                                    Icon(_themeIconForMode(mode), size: 18),
                                    const SizedBox(width: 8),
                                    Text(_themeLabelForMode(mode)),
                                  ],
                                ),
                              ),
                            )
                            .toList(),
                        child: Container(
                          height: 38,
                          width: 38,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: isDark ? Colors.white.withValues(alpha: 0.1) : Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            _themeIconForMode(_settings.themeMode),
                            color: isDark ? Colors.amber.shade300 : Colors.orange,
                            size: 20,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Language selector
                      PopupMenuButton<String>(
                        tooltip: context.tr('language'),
                        onSelected: (lang) => _settings.setLanguage(lang),
                        itemBuilder: (context) => [
                          PopupMenuItem(
                            value: 'en',
                            child: Row(
                              children: [
                                if (_settings.locale.languageCode == 'en')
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
                                if (_settings.locale.languageCode == 'zh')
                                  const Icon(Icons.check, size: 18),
                                const SizedBox(width: 8),
                                const Text('中文'),
                              ],
                            ),
                          ),
                        ],
                        child: Container(
                          height: 38,
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: isDark ? Colors.white.withValues(alpha: 0.1) : Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.language,
                                color: isDark ? Colors.white : Colors.black54,
                                size: 18,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                _settings.locale.languageCode.toUpperCase(),
                                style: TextStyle(
                                  color: isDark ? Colors.white : Colors.black87,
                                  fontWeight: FontWeight.w500,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 460),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Icon
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: MerchantColors.primaryTeal.withValues(alpha: isDark ? 0.2 : 0.1),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Icon(
                            Icons.lock_reset,
                            size: 48,
                            color: MerchantColors.primaryTeal,
                          ),
                        ),
                        const SizedBox(height: 24),
                        Text(
                          'Change Password',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: isDark ? MerchantColors.darkTextPrimary : MerchantColors.lightTextPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Please update your temporary password to continue.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14,
                            color: isDark ? MerchantColors.darkTextSecondary : MerchantColors.lightTextSecondary,
                          ),
                        ),
                        const SizedBox(height: 24),

                        // KCC ID shared identity warning
                        if (_isSharedIdentity) ...[
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: isDark ? Colors.amber.shade900.withValues(alpha: 0.2) : Colors.amber.shade50,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isDark ? Colors.amber.shade700.withValues(alpha: 0.4) : Colors.amber.shade300,
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: isDark ? Colors.amber.shade800.withValues(alpha: 0.3) : Colors.amber.shade100,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Icon(
                                    Icons.link,
                                    size: 20,
                                    color: isDark ? Colors.amber.shade300 : Colors.amber.shade800,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Linked KCC ID Account',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13,
                                          color: isDark ? Colors.amber.shade200 : Colors.amber.shade900,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        _warningMessage,
                                        style: TextStyle(
                                          fontSize: 12,
                                          height: 1.4,
                                          color: isDark ? Colors.amber.shade100.withValues(alpha: 0.9) : Colors.amber.shade800,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 24),
                        ],

                        // Form Card
                        Container(
                          padding: const EdgeInsets.all(32),
                          decoration: BoxDecoration(
                            color: isDark ? MerchantColors.darkSurface : MerchantColors.lightSurface,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(
                              color: isDark ? Colors.white.withValues(alpha: 0.08) : MerchantColors.lightBorder,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.06),
                                blurRadius: 24,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                // Error Message
                                if (_error != null) ...[
                                  Container(
                                    padding: const EdgeInsets.all(14),
                                    decoration: BoxDecoration(
                                      color: MerchantColors.error.withValues(alpha: 0.08),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(color: MerchantColors.error.withValues(alpha: 0.2)),
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(6),
                                          decoration: BoxDecoration(
                                            color: MerchantColors.error.withValues(alpha: 0.1),
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: const Icon(Icons.warning_amber_rounded, color: MerchantColors.error, size: 20),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              const Text(
                                                'Unable to update password',
                                                style: TextStyle(
                                                  color: MerchantColors.error,
                                                  fontWeight: FontWeight.w600,
                                                  fontSize: 13,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                _error!,
                                                style: TextStyle(
                                                  color: MerchantColors.error.withValues(alpha: 0.8),
                                                  fontSize: 12,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        IconButton(
                                          icon: Icon(Icons.close, size: 18, color: MerchantColors.error.withValues(alpha: 0.6)),
                                          onPressed: () => setState(() => _error = null),
                                          padding: EdgeInsets.zero,
                                          constraints: const BoxConstraints(),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 24),
                                ],
                                
                                // Current Password
                                TextFormField(
                                  controller: _currentPasswordController,
                                  obscureText: _obscureCurrent,
                                  decoration: InputDecoration(
                                    labelText: 'Current Password',
                                    hintText: 'Enter your temporary password',
                                    prefixIcon: const Icon(Icons.lock_outline),
                                    suffixIcon: IconButton(
                                      icon: Icon(_obscureCurrent ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                                      onPressed: () => setState(() => _obscureCurrent = !_obscureCurrent),
                                    ),
                                  ),
                                  validator: (v) => v?.isEmpty == true ? 'Please enter your current password' : null,
                                ),
                                const SizedBox(height: 20),
                                
                                // New Password
                                TextFormField(
                                  controller: _newPasswordController,
                                  obscureText: _obscureNew,
                                  decoration: InputDecoration(
                                    labelText: 'New Password',
                                    hintText: 'Create a strong password',
                                    prefixIcon: const Icon(Icons.lock_outline),
                                    suffixIcon: IconButton(
                                      icon: Icon(_obscureNew ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                                      onPressed: () => setState(() => _obscureNew = !_obscureNew),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                
                                // Password Requirements
                                Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: isDark ? Colors.white.withValues(alpha: 0.04) : Colors.grey.shade50,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: isDark ? Colors.white.withValues(alpha: 0.08) : Colors.grey.shade200,
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Icon(
                                            Icons.security,
                                            size: 18,
                                            color: isDark ? MerchantColors.darkTextSecondary : Colors.grey.shade600,
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            'Password Requirements',
                                            style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w600,
                                              color: isDark ? MerchantColors.darkTextPrimary : Colors.grey.shade700,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 12),
                                      _buildRequirementRow('At least 6 characters', _hasMinLength, isDark),
                                      _buildRequirementRow('One uppercase letter (A-Z)', _hasUppercase, isDark),
                                      _buildRequirementRow('One number (0-9)', _hasNumber, isDark),
                                      _buildRequirementRow('One special character (!@#\$%^&*)', _hasSpecialChar, isDark),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 20),
                                
                                // Confirm Password
                                TextFormField(
                                  controller: _confirmPasswordController,
                                  obscureText: _obscureConfirm,
                                  decoration: InputDecoration(
                                    labelText: 'Confirm Password',
                                    hintText: 'Re-enter your new password',
                                    prefixIcon: const Icon(Icons.lock_outline),
                                    suffixIcon: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        if (_confirmPasswordController.text.isNotEmpty)
                                          Icon(
                                            _passwordsMatch ? Icons.check_circle : Icons.cancel,
                                            color: _passwordsMatch ? Colors.green : Colors.red,
                                            size: 20,
                                          ),
                                        IconButton(
                                          icon: Icon(_obscureConfirm ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                                          onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                
                                // Match indicator
                                if (_confirmPasswordController.text.isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      Icon(
                                        _passwordsMatch ? Icons.check_circle : Icons.info_outline,
                                        size: 16,
                                        color: _passwordsMatch
                                            ? (isDark ? Colors.green.shade400 : Colors.green)
                                            : (isDark ? Colors.orange.shade300 : Colors.orange),
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        _passwordsMatch ? 'Passwords match!' : 'Passwords do not match',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: _passwordsMatch
                                              ? (isDark ? Colors.green.shade400 : Colors.green)
                                              : (isDark ? Colors.orange.shade300 : Colors.orange),
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                                const SizedBox(height: 32),
                                
                                // Submit Button
                                SizedBox(
                                  height: 52,
                                  child: ElevatedButton(
                                    onPressed: _isLoading || !_isPasswordValid ? null : _handleChangePassword,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: _isPasswordValid
                                          ? MerchantColors.primaryTeal
                                          : (isDark ? Colors.white.withValues(alpha: 0.08) : Colors.grey.shade300),
                                      foregroundColor: _isPasswordValid
                                          ? Colors.white
                                          : (isDark ? Colors.white38 : Colors.grey.shade600),
                                      elevation: _isPasswordValid ? 2 : 0,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    child: _isLoading
                                        ? const SizedBox(
                                            width: 24,
                                            height: 24,
                                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                          )
                                        : Row(
                                            mainAxisAlignment: MainAxisAlignment.center,
                                            children: [
                                              Icon(
                                                _isPasswordValid ? Icons.lock_open : Icons.lock,
                                                size: 20,
                                              ),
                                              const SizedBox(width: 8),
                                              const Text('Update Password'),
                                            ],
                                          ),
                                  ),
                                ),
                                
                                // Strength indicator
                                if (_newPasswordController.text.isNotEmpty) ...[
                                  const SizedBox(height: 16),
                                  _buildStrengthIndicator(isDark),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStrengthIndicator(bool isDark) {
    int strength = 0;
    if (_hasMinLength) strength++;
    if (_hasUppercase) strength++;
    if (_hasNumber) strength++;
    if (_hasSpecialChar) strength++;

    Color color;
    String label;
    if (strength <= 1) {
      color = Colors.red;
      label = 'Weak';
    } else if (strength == 2) {
      color = Colors.orange;
      label = 'Fair';
    } else if (strength == 3) {
      color = Colors.amber;
      label = 'Good';
    } else {
      color = Colors.green;
      label = 'Strong';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Password Strength',
              style: TextStyle(
                fontSize: 12,
                color: isDark ? MerchantColors.darkTextSecondary : Colors.grey.shade600,
              ),
            ),
            Text(
              label,
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: strength / 4,
            backgroundColor: isDark ? Colors.white.withValues(alpha: 0.1) : Colors.grey.shade200,
            valueColor: AlwaysStoppedAnimation<Color>(color),
            minHeight: 6,
          ),
        ),
      ],
    );
  }
}
