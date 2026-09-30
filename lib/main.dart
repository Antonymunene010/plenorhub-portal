import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'config/app_mode.dart';

import 'services/localization_service.dart';
import 'services/merchant_auth_service.dart';
import 'services/settings_service.dart';
import 'theme/merchant_theme.dart';
import 'ui/screens/login_screen.dart';
import 'ui/screens/change_password_screen.dart';
import 'ui/screens/set_password_screen.dart';
import 'ui/shell/merchant_shell.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await dotenv.load(fileName: '.env');
  } catch (_) {
    try {
      dotenv.testLoad(fileInput: '');
    } catch (_) {}
  }
  await SharedPreferences.getInstance();
  await SettingsService.instance.init();
  runApp(const KCoinMerchantApp());
}

class KCoinMerchantApp extends StatefulWidget {
  const KCoinMerchantApp({super.key});

  @override
  State<KCoinMerchantApp> createState() => _KCoinMerchantAppState();
}

class _KCoinMerchantAppState extends State<KCoinMerchantApp> {
  final _authService = MerchantAuthService();
  final _settings = SettingsService.instance;
  bool _isLoading = true;
  bool _isAuthenticated = false;
  bool _mustChangePassword = false;
  bool _showSetPassword = false;
  String? _inviteEmail;
  String? _inviteToken;

  @override
  void initState() {
    super.initState();
    _settings.addListener(_onSettingsChanged);
    _setupAuthFailureHandler();
    _checkAuth();
  }

  @override
  void dispose() {
    _settings.removeListener(_onSettingsChanged);
    super.dispose();
  }

  void _onSettingsChanged() {
    if (mounted) setState(() {});
  }

  void _setupAuthFailureHandler() {
    MerchantAuthService.onAuthFailure = () {
      if (mounted) {
        setState(() => _isAuthenticated = false);
      }
    };
  }

  Future<void> _checkAuth() async {
    // On web, check URL path for routing
    try {
      final uri = Uri.base;
      if (uri.path == '/login' || uri.path == '/login/') {
        await _authService.clearSession();
        setState(() {
          _isAuthenticated = false;
          _mustChangePassword = false;
          _isLoading = false;
        });
        return;
      }
      // Handle invite registration URL (merchant build only)
      if (AppModeConfig.isMerchant && uri.path.contains('/merchant/register')) {
        final email = uri.queryParameters['email'];
        final token = uri.queryParameters['invitation'];
        if (token != null && token.isNotEmpty) {
          setState(() {
            _showSetPassword = true;
            _inviteToken = token;
            _inviteEmail = email;
            _isLoading = false;
          });
          return;
        }
      }
      // Handle set-password URL from invitation email (merchant build only)
      if (AppModeConfig.isMerchant) {
        final fragment = uri.fragment;
        if (fragment.startsWith('/set-password')) {
          final params = Uri.parse('http://x$fragment').queryParameters;
          final token = params['token'];
          final email = params['email'];
          if (token != null && token.isNotEmpty) {
            setState(() {
              _showSetPassword = true;
              _inviteToken = token;
              _inviteEmail = email;
              _isLoading = false;
            });
            return;
          }
        }
      }
    } catch (_) {}

    final session = await _authService.loadSession();
    setState(() {
      _isAuthenticated = session != null;
      _mustChangePassword = session?.mustChangePassword ?? false;
      _isLoading = false;
    });
  }

  void _onLoginSuccess() {
    // Read the session that was just saved by the login process
    final session = _authService.currentSession;
    setState(() {
      _isAuthenticated = true;
      _mustChangePassword = session?.mustChangePassword ?? false;
    });
  }

  void _onPasswordChanged() {
    // After password is changed, update state
    setState(() => _mustChangePassword = false);
  }

  void _onLogout() {
    _authService.logout();
    setState(() {
      _isAuthenticated = false;
      _mustChangePassword = false;
    });
  }

  void _setThemeMode(ThemeMode mode) {
    _settings.setThemeMode(mode);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppModeConfig.appTitle,
      debugShowCheckedModeBanner: false,
      theme: MerchantTheme.build(dark: false),
      darkTheme: MerchantTheme.build(dark: true),
      themeMode: _settings.themeMode,
      locale: _settings.locale,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('en'),
        Locale('zh'),
      ],
      home: _isLoading
          ? const _LoadingScreen()
          : _showSetPassword
              ? SetPasswordScreen(
                  token: _inviteToken!,
                  email: _inviteEmail ?? '',
                  onSuccess: () => setState(() {
                    _showSetPassword = false;
                    _isAuthenticated = true;
                    _mustChangePassword = false;
                  }),
                )
              : _isAuthenticated
                      ? _mustChangePassword
                          ? ChangePasswordScreen(
                              onPasswordChanged: _onPasswordChanged,
                              onLogout: _onLogout,
                              passwordWarning: _authService.currentSession?.passwordWarning,
                            )
                          : MerchantShell(
                              onLogout: _onLogout,
                              themeMode: _settings.themeMode,
                              onThemeModeChanged: _setThemeMode,
                            )
                      : MerchantLoginScreen(onLoginSuccess: _onLoginSuccess),
    );
  }
}

class _LoadingScreen extends StatelessWidget {
  const _LoadingScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0F766E), Color(0xFF0D9488)],
          ),
        ),
        child: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.storefront, size: 64, color: Colors.white),
              SizedBox(height: 24),
              CircularProgressIndicator(color: Colors.white),
            ],
          ),
        ),
      ),
    );
  }
}
