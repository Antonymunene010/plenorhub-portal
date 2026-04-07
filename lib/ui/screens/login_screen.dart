import 'package:flutter/material.dart';

import '../../config/api_config.dart';
import '../../services/localization_service.dart';
import '../../services/merchant_auth_service.dart';
import '../../services/settings_service.dart';
import '../../theme/merchant_theme.dart';
import 'merchant_apply_screen.dart';

class MerchantLoginScreen extends StatefulWidget {
  const MerchantLoginScreen({super.key, required this.onLoginSuccess});

  final VoidCallback onLoginSuccess;

  @override
  State<MerchantLoginScreen> createState() => _MerchantLoginScreenState();
}

class _MerchantLoginScreenState extends State<MerchantLoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _authService = MerchantAuthService();
  final _settings = SettingsService.instance;
  
  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _isAdminLogin = false; // Toggle between Admin and Merchant login
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final session = await _authService.login(
        email: _emailController.text.trim(),
        password: _passwordController.text,
        clientId: _isAdminLogin
            ? ApiConfig.adminKccClientId
            : ApiConfig.merchantKccClientId,
      );

      // Validate that the returned role matches the selected login mode
      final role = session.role;
      final isAdmin = role == 'plenorhub_admin' || role == 'super_admin';

      if (_isAdminLogin && !isAdmin) {
        // Selected PlenorHub Admin but logged in with merchant credentials
        await _authService.logout();
        setState(() {
          _error = 'This account is a merchant account. Please select "Merchant" to log in.';
        });
        return;
      }

      if (!_isAdminLogin && isAdmin) {
        // Selected Merchant but logged in with admin credentials
        await _authService.logout();
        setState(() {
          _error = 'This account is an admin account. Please select "PlenorHub Admin" to log in.';
        });
        return;
      }

      widget.onLoginSuccess();
    } catch (e) {
      setState(() {
        _error = _formatErrorMessage(e.toString());
      });
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  String _formatErrorMessage(String error) {
    final msg = error.replaceFirst('Exception: ', '').trim();
    // Map common backend errors to user-friendly messages
    if (msg.contains('Invalid credentials') || msg.contains('Login failed') || msg.contains('401')) {
      return 'Invalid email or password. Please check your credentials and try again.';
    }
    if (msg.contains('route') && msg.contains('could not be found')) {
      return 'Unable to connect to the login service. Please try again later.';
    }
    if (msg.contains('timed out') || msg.contains('timeout')) {
      return 'Connection timed out. Please check your internet connection and try again.';
    }
    if (msg.contains('Network error') || msg.contains('SocketException') || msg.contains('ClientException')) {
      return 'Network error. Please check your internet connection and try again.';
    }
    if (msg.contains('500') || msg.contains('502') || msg.contains('503')) {
      return 'The server is temporarily unavailable. Please try again in a few minutes.';
    }
    if (msg.contains('422')) {
      return 'Invalid request. Please check your email and password format.';
    }
    // Return the original message if none of the patterns match, but cleaned up
    if (msg.length > 100) return '${msg.substring(0, 100)}...';
    return msg;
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

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Scaffold(
      body: Container(
        color: isDark ? MerchantColors.darkBackground : Colors.white,
        child: Stack(
          children: [
            // Theme toggle + Language selector in top right
            Positioned(
              top: 16,
              right: 16,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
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
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: isDark ? Colors.white.withValues(alpha: 0.1) : Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        _themeIconForMode(_settings.themeMode),
                        color: isDark ? Colors.amber.shade300 : Colors.orange,
                        size: 22,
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
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: isDark ? Colors.white.withValues(alpha: 0.1) : Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.language, color: isDark ? Colors.white : Colors.black54, size: 20),
                          const SizedBox(width: 4),
                          Text(
                            _settings.locale.languageCode.toUpperCase(),
                            style: TextStyle(color: isDark ? Colors.white : Colors.black87, fontWeight: FontWeight.w500),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Main content
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Logo
                      Image.asset(
                        isDark
                            ? 'assets/images/plenorhub_logo_with_name_dark.png'
                            : 'assets/images/plenorhub_logo_with_name.png',
                        height: 120,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _isAdminLogin 
                            ? 'Platform administration portal' 
                            : context.tr('manage_products_sales'),
                        style: TextStyle(
                          fontSize: 14,
                          color: isDark ? Colors.white70 : MerchantColors.lightTextSecondary,
                        ),
                      ),
                      const SizedBox(height: 48),
                      
                      // Login form card
                      Container(
                        padding: const EdgeInsets.all(32),
                        decoration: BoxDecoration(
                          color: Theme.of(context).scaffoldBackgroundColor,
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.2),
                              blurRadius: 20,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                context.tr('sign_in'),
                                style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 32),
                              
                              // Error message
                              if (_error != null) ...[
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: MerchantColors.error.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: MerchantColors.error.withValues(alpha: 0.3)),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.error_outline, color: MerchantColors.error, size: 20),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          _error!,
                                          style: const TextStyle(color: MerchantColors.error),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 24),
                              ],
                              
                              // Email field
                              TextFormField(
                                controller: _emailController,
                                keyboardType: TextInputType.emailAddress,
                                decoration: InputDecoration(
                                  labelText: context.tr('email'),
                                  prefixIcon: const Icon(Icons.email_outlined),
                                ),
                                validator: (value) {
                                  if (value == null || value.isEmpty) {
                                    return 'Please enter your email address';
                                  }
                                  if (!value.contains('@')) {
                                    return 'Please enter a valid email address';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 16),
                              
                              // Password field
                              TextFormField(
                                controller: _passwordController,
                                obscureText: _obscurePassword,
                                decoration: InputDecoration(
                                  labelText: context.tr('password'),
                                  prefixIcon: const Icon(Icons.lock_outlined),
                                  suffixIcon: IconButton(
                                    icon: Icon(
                                      _obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                                    ),
                                    onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                                  ),
                                ),
                                validator: (value) {
                                  if (value == null || value.isEmpty) {
                                    return 'Please enter your password';
                                  }
                                  return null;
                                },
                                onFieldSubmitted: (_) => _handleLogin(),
                              ),
                              const SizedBox(height: 32),
                              
                              // Login button
                              SizedBox(
                                height: 50,
                                child: ElevatedButton(
                                  onPressed: _isLoading ? null : _handleLogin,
                                  child: _isLoading
                                      ? const SizedBox(
                                          width: 24,
                                          height: 24,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white,
                                          ),
                                        )
                                      : Text(
                                          context.tr('sign_in'),
                                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                                        ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      
                      const SizedBox(height: 24),
                      
                      // Become a Merchant CTA
                      _buildApplyBanner(context, isDark),
                      
                      const SizedBox(height: 20),
                      Text(
                        '© ${DateTime.now().year} PlenorHub. All rights reserved.',
                        style: TextStyle(
                          color: isDark ? Colors.white54 : MerchantColors.lightTextSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            // Admin/Merchant dropdown selector in bottom right
            Positioned(
              bottom: 24,
              right: 24,
              child: PopupMenuButton<bool>(
                onSelected: (value) => setState(() => _isAdminLogin = value),
                tooltip: 'Select login type',
                offset: const Offset(0, -120),
                color: isDark ? const Color(0xFF1E293B) : Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: false,
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: MerchantColors.primaryTeal.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            Icons.store,
                            color: MerchantColors.primaryTeal,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Merchant',
                              style: TextStyle(fontWeight: FontWeight.w600, color: isDark ? Colors.white : MerchantColors.lightTextPrimary),
                            ),
                            Text(
                              'Manage your store',
                              style: TextStyle(fontSize: 12, color: isDark ? Colors.white54 : MerchantColors.lightTextSecondary),
                            ),
                          ],
                        ),
                        if (!_isAdminLogin) ...[
                          const SizedBox(width: 12),
                          const Icon(Icons.check_circle, color: Colors.green, size: 20),
                        ],
                      ],
                    ),
                  ),
                  const PopupMenuDivider(),
                  PopupMenuItem(
                    value: true,
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.purple.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.admin_panel_settings,
                            color: Colors.purpleAccent,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'PlenorHub Admin',
                          style: TextStyle(fontWeight: FontWeight.w600, color: isDark ? Colors.white : MerchantColors.lightTextPrimary),
                        ),
                        if (_isAdminLogin) ...[
                          const SizedBox(width: 12),
                          const Icon(Icons.check_circle, color: Colors.green, size: 20),
                        ],
                      ],
                    ),
                  ),
                ],
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: isDark ? Colors.white.withValues(alpha: 0.1) : Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isDark ? Colors.white.withValues(alpha: 0.2) : Colors.grey.shade300,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.06),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: isDark ? Colors.white.withValues(alpha: 0.15) : MerchantColors.primaryTeal.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Icon(
                          _isAdminLogin ? Icons.admin_panel_settings : Icons.store,
                          color: isDark ? Colors.white : MerchantColors.primaryTeal,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        _isAdminLogin ? 'PlenorHub Admin' : 'Merchant',
                        style: TextStyle(
                          color: isDark ? Colors.white : MerchantColors.lightTextPrimary,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        Icons.keyboard_arrow_down,
                        color: isDark ? Colors.white54 : Colors.black45,
                        size: 20,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildApplyBanner(BuildContext context, bool isDark) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        PageRouteBuilder(
          pageBuilder: (_, __, ___) => const MerchantApplyScreen(),
          transitionsBuilder: (_, animation, __, child) {
            return FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 0.1),
                  end: Offset.zero,
                ).animate(CurvedAnimation(
                  parent: animation,
                  curve: Curves.easeOutCubic,
                )),
                child: child,
              ),
            );
          },
          transitionDuration: const Duration(milliseconds: 400),
        ),
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        decoration: BoxDecoration(
          color: isDark ? Colors.white.withValues(alpha: 0.06) : Colors.grey.shade50,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: isDark ? Colors.white.withValues(alpha: 0.12) : Colors.grey.shade200),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              "Don't have an account? ",
              style: TextStyle(
                color: isDark ? Colors.white54 : MerchantColors.lightTextSecondary,
                fontSize: 13,
              ),
            ),
            Text(
              'Apply to become a merchant now',
              style: TextStyle(
                color: isDark ? Colors.white : MerchantColors.primaryTeal,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

