import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config/api_config.dart';
import '../config/app_mode.dart';

/// Merchant authentication session (using same auth as admin but for merchants)
class MerchantSession {
  final String token;
  final String? refreshToken;
  final String? idToken;
  final String email;
  final String name;
  final String role; // merchant_admin or merchant_staff
  final DateTime expiresAt;
  final List<int> merchantIds;
  final List<String> permissions;
  final String? logoUrl;
  final bool mustChangePassword;
  final Map<String, dynamic>? passwordWarning;
  final String? storeName;
  final String? storeEmail;

  MerchantSession({
    required this.token,
    this.refreshToken,
    this.idToken,
    required this.email,
    required this.name,
    required this.role,
    required this.expiresAt,
    this.merchantIds = const [],
    this.permissions = const [],
    this.logoUrl,
    this.mustChangePassword = false,
    this.passwordWarning,
    this.storeName,
    this.storeEmail,
  });

  bool get isExpired => DateTime.now().isAfter(expiresAt);
  bool get isMerchantAdmin => role == 'merchant_admin';
  bool get isMerchantStaff => role == 'merchant_staff';
  bool get isPlenorHubAdmin => role == 'plenorhub_admin';
  bool get isSuperAdmin {
    final r = role.toLowerCase().trim();
    return r == 'super_admin' || r == 'platform_owner';
  }
  
  /// Check if this is any kind of platform-level admin (not merchant specific)
  bool get isPlatformAdmin =>
      isPlenorHubAdmin ||
      isSuperAdmin ||
      role == 'platform_admin' ||
      role == 'operations_manager' ||
      role == 'finance_admin' ||
      role == 'auditor' ||
      role == 'product_owner';

  /// Whether user has permission to manage platform admin users
  bool get canManageAdmins => hasPermission('admins:manage');

  /// Whether user has permission to view platform admin users
  bool get canViewAdmins => hasPermission('admins:view');

  /// Granular permission getters
  bool get canViewMerchants => hasPermission('merchants:view');
  bool get canEditMerchants => hasPermission('merchants:edit');
  bool get canChangeMerchantStatus => hasPermission('merchants:status');
  bool get canManageApplications => hasPermission('applications:manage');
  bool get canManageCategories => hasPermission('categories:manage');
  bool get canViewProducts => hasPermission('products:view');
  bool get canModerateProducts => hasPermission('products:moderate');
  bool get canViewOrders => hasPermission('orders:view');
  bool get canInterveneOrders => hasPermission('orders:intervene');
  bool get canViewShipments => hasPermission('shipments:view');
  bool get canApprovePayouts => hasPermission('payouts:approve');
  bool get canViewFinanceAnalytics => hasPermission('finance:analytics');
  bool get canResolveDisputes => hasPermission('disputes:resolve');
  bool get canCustomizeRoles => hasPermission('roles:customize');
  bool get canManageSettings => hasPermission('settings:manage');

  /// Whether this identity is shared across multiple KCC ID apps
  bool get isSharedIdentity => passwordWarning?['is_shared_identity'] == true;

  /// Human-readable warning message for password changes
  String? get passwordWarningMessage => passwordWarning?['message'] as String?;

  /// List of other connected app names
  List<String> get connectedAppNames {
    final apps = passwordWarning?['connected_apps'] as List<dynamic>?;
    if (apps == null) return [];
    return apps.map((a) => (a as Map<String, dynamic>)['display_name']?.toString() ?? '').where((n) => n.isNotEmpty).toList();
  }
  
  /// Get primary merchant ID
  int? get merchantId => merchantIds.isNotEmpty ? merchantIds.first : null;

  /// Check if user has a specific permission
  bool hasPermission(String permission) {
    if (isSuperAdmin || isMerchantAdmin) return true;
    return permissions.contains(permission);
  }

  Map<String, dynamic> toJson() => {
    'token': token,
    'refreshToken': refreshToken,
    'idToken': idToken,
    'email': email,
    'name': name,
    'role': role,
    'expiresAt': expiresAt.toIso8601String(),
    'merchantIds': merchantIds,
    'permissions': permissions,
    'logoUrl': logoUrl,
    'mustChangePassword': mustChangePassword,
    'passwordWarning': passwordWarning,
    'storeName': storeName,
    'storeEmail': storeEmail,
  };

  factory MerchantSession.fromJson(Map<String, dynamic> json) => MerchantSession(
    token: json['token'] as String,
    refreshToken: json['refreshToken'] as String?,
    idToken: json['idToken'] as String?,
    email: json['email'] as String,
    name: json['name'] as String,
    role: json['role'] as String,
    expiresAt: DateTime.parse(json['expiresAt'] as String),
    merchantIds: (json['merchantIds'] as List<dynamic>?)?.cast<int>() ?? [],
    permissions: (json['permissions'] as List<dynamic>?)?.cast<String>() ?? [],
    logoUrl: json['logoUrl'] as String?,
    mustChangePassword: json['mustChangePassword'] as bool? ?? false,
    passwordWarning: json['passwordWarning'] as Map<String, dynamic>?,
    storeName: json['storeName'] as String?,
    storeEmail: json['storeEmail'] as String?,
  );
}

class KccIdTokens {
  const KccIdTokens({
    required this.accessToken,
    this.refreshToken,
    this.idToken,
    required this.expiresAt,
  });

  final String accessToken;
  final String? refreshToken;
  final String? idToken;
  final DateTime expiresAt;
}

/// Service for merchant authentication.
class MerchantAuthService {
  static final MerchantAuthService _instance = MerchantAuthService._internal();
  factory MerchantAuthService() => _instance;
  MerchantAuthService._internal();

  static const _sessionKey = 'merchant_session';
  static const _defaultScope = 'openid profile email';

  /// Mutex flag to prevent concurrent refresh attempts
  bool _isRefreshing = false;

  MerchantSession? _currentSession;
  
  /// Callback for authentication failures
  static void Function()? onAuthFailure;
  
  /// Session change notifier
  final ValueNotifier<MerchantSession?> sessionNotifier = ValueNotifier(null);
  
  /// Get current session
  MerchantSession? get currentSession => _currentSession;
  
  /// Get current merchant ID
  int? get merchantId => _currentSession?.merchantId;
  
  /// Check if authenticated
  bool get isAuthenticated => _currentSession != null && !_currentSession!.isExpired;
  
  /// Handle authentication failure — tries silent refresh first.
  /// Returns true if refresh succeeded (caller can retry the request),
  /// false if the session was cleared and the user must re-login.
  Future<bool> handleAuthFailure() async {
    debugPrint('[MerchantAuth] Authentication failure — attempting silent refresh');
    final refreshed = await refreshSession();
    if (refreshed) {
      debugPrint('[MerchantAuth] Silent refresh succeeded');
      return true;
    }
    debugPrint('[MerchantAuth] Silent refresh failed — clearing session');
    await clearSession();
    onAuthFailure?.call();
    return false;
  }

  /// Load saved session. If the token is expired, attempts a silent refresh
  /// using the stored refresh token before giving up.
  Future<MerchantSession?> loadSession() async {
    final prefs = await SharedPreferences.getInstance();
    final rawSession = prefs.getString(_sessionKey);
    if (rawSession == null || rawSession.isEmpty) {
      _currentSession = null;
      sessionNotifier.value = null;
      return null;
    }

    final decoded = jsonDecode(rawSession) as Map<String, dynamic>;
    final session = MerchantSession.fromJson(decoded);

    if (session.isExpired) {
      // Try to silently refresh before giving up
      _currentSession = session; // temporarily set so refreshSession can read refreshToken
      final refreshed = await refreshSession();
      if (!refreshed) {
        await clearSession();
        return null;
      }
      return _currentSession;
    }

    _currentSession = session;
    sessionNotifier.value = session;

    try {
      final synced = await _syncProfile(session).timeout(const Duration(seconds: 3));
      if (synced != null) {
        return synced;
      }
    } catch (_) {}

    return session;
  }

  Future<MerchantSession?> _syncProfile(MerchantSession session) async {
    try {
      final meResponse = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/kmall/me'),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer ${session.token}',
        },
      ).timeout(const Duration(seconds: 3));

      if (meResponse.statusCode >= 200 && meResponse.statusCode < 300) {
        final meData = jsonDecode(meResponse.body) as Map<String, dynamic>;
        final dataNode = meData['data'] as Map<String, dynamic>?;
        final merchant = (dataNode?['merchant'] as Map<String, dynamic>?) ??
            dataNode ??
            {};

        final merchantIdsList = merchant['merchant_ids'] as List<dynamic>?;
        final merchantIds = merchantIdsList
                ?.map((e) => e is int ? e : int.tryParse(e.toString()) ?? 0)
                .where((e) => e > 0)
                .toList() ??
            [];

        if (merchantIds.isNotEmpty) {
          final updated = MerchantSession(
            token: session.token,
            refreshToken: session.refreshToken,
            idToken: session.idToken,
            email: merchant['email'] as String? ?? session.email,
            name: merchant['name'] as String? ?? merchant['contact_person'] as String? ?? session.name,
            role: merchant['role'] as String? ?? session.role,
            expiresAt: session.expiresAt,
            merchantIds: merchantIds,
            permissions: (merchant['permissions'] as List<dynamic>?)
                    ?.map((e) => e.toString())
                    .toList() ??
                session.permissions,
            logoUrl: merchant['logo_url'] as String? ?? session.logoUrl,
            mustChangePassword: merchant['must_change_password'] as bool? ??
                session.mustChangePassword,
            storeName: merchant['store_name'] as String? ?? merchant['name'] as String? ?? session.storeName,
            storeEmail: merchant['store_email'] as String? ?? merchant['email'] as String? ?? session.storeEmail,
          );
          await _saveSession(updated);
          _currentSession = updated;
          sessionNotifier.value = updated;
          return updated;
        }
      }
    } catch (_) {}
    return null;
  }

  /// Silently refresh the access token using the stored refresh token.
  /// Returns true if refresh succeeded, false otherwise.
  Future<bool> refreshSession() async {
    if (_isRefreshing) {
      // Wait for concurrent refresh to finish
      await Future.delayed(const Duration(milliseconds: 500));
      return _currentSession != null && !_currentSession!.isExpired;
    }

    final refreshToken = _currentSession?.refreshToken;
    if (refreshToken == null || refreshToken.isEmpty) {
      debugPrint('[MerchantAuth] No refresh token available');
      return false;
    }

    _isRefreshing = true;
    try {
      debugPrint('[MerchantAuth] Refreshing access token...');
      final isAdmin = AppModeConfig.isAdmin ||
          _currentSession?.role == 'plenorhub_admin' ||
          _currentSession?.role == 'super_admin' ||
          _currentSession?.role == 'admin';
      final clientId = isAdmin ? ApiConfig.adminKccClientId : ApiConfig.merchantKccClientId;

      final response = await http.post(
        Uri.parse('${ApiConfig.kccIdBaseUrl}/kccid/v1/token'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'grant_type': 'refresh_token',
          'refresh_token': refreshToken,
          'client_id': clientId,
        }),
      ).timeout(const Duration(seconds: 30));

      if (response.statusCode < 200 || response.statusCode >= 300) {
        debugPrint('[MerchantAuth] Refresh token rejected: ${response.statusCode}');
        return false;
      }

      final body = jsonDecode(response.body) as Map<String, dynamic>;
      final tokens = _parseTokenResponse(body);

      // Rebuild session with new tokens, preserving all other fields
      final existing = _currentSession!;
      final refreshedSession = MerchantSession(
        token: tokens.accessToken,
        refreshToken: tokens.refreshToken ?? existing.refreshToken,
        idToken: tokens.idToken ?? existing.idToken,
        email: existing.email,
        name: existing.name,
        role: existing.role,
        expiresAt: tokens.expiresAt,
        merchantIds: existing.merchantIds,
        permissions: existing.permissions,
        logoUrl: existing.logoUrl,
        mustChangePassword: existing.mustChangePassword,
      );

      await _saveSession(refreshedSession);
      _currentSession = refreshedSession;
      sessionNotifier.value = refreshedSession;
      debugPrint('[MerchantAuth] Token refreshed — new expiry: ${tokens.expiresAt}');
      return true;
    } catch (e) {
      debugPrint('[MerchantAuth] Refresh error: $e');
      return false;
    } finally {
      _isRefreshing = false;
    }
  }

  /// Login with email and password via KCC ID.
  Future<MerchantSession> login({
    required String email,
    required String password,
    String? clientId,
  }) async {
    final resolvedClientId = clientId ?? ApiConfig.merchantKccClientId;

    try {
      final tokenResult = await _loginWithKccId(
        identifier: email,
        password: password,
        clientId: resolvedClientId,
      );

      // Fetch merchant profile from PlenorHub backend
      final meResponse = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/kmall/me'),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer ${tokenResult.accessToken}',
        },
      ).timeout(const Duration(seconds: 30));

      if (meResponse.statusCode < 200 || meResponse.statusCode >= 300) {
        final error = jsonDecode(meResponse.body);
        throw Exception(error['message'] ?? 'Failed to load merchant profile');
      }

      final meData = jsonDecode(meResponse.body) as Map<String, dynamic>;
      final dataNode = meData['data'] as Map<String, dynamic>?;
      final merchant = (dataNode?['merchant'] as Map<String, dynamic>?) ??
          dataNode ??
          {};

      final merchantIdsList = merchant['merchant_ids'] as List<dynamic>?;
      final merchantIds = merchantIdsList
              ?.map((e) => e is int ? e : int.tryParse(e.toString()) ?? 0)
              .where((e) => e > 0)
              .toList() ??
          [];

      final permsList = merchant['permissions'] as List<dynamic>?;
      final permissions = permsList?.map((e) => e.toString()).toList() ?? [];

      final passwordWarning = merchant['password_warning'] as Map<String, dynamic>?;
      final storeName = merchant['store_name'] as String? ?? merchant['name'] as String?;
      final storeEmail = merchant['store_email'] as String? ?? merchant['email'] as String?;

      final session = MerchantSession(
        token: tokenResult.accessToken,
        refreshToken: tokenResult.refreshToken,
        idToken: tokenResult.idToken,
        email: merchant['email'] as String? ?? email,
        name: merchant['name'] as String? ?? merchant['contact_person'] as String? ?? 'Merchant',
        role: merchant['role'] as String? ?? 'merchant_admin',
        expiresAt: tokenResult.expiresAt,
        merchantIds: merchantIds,
        permissions: permissions,
        logoUrl: merchant['logo_url'] as String?,
        mustChangePassword: merchant['must_change_password'] as bool? ?? false,
        passwordWarning: passwordWarning,
        storeName: storeName,
        storeEmail: storeEmail,
      );

      await _saveSession(session);
      _currentSession = session;
      sessionNotifier.value = session;

      return session;
    } on http.ClientException catch (e) {
      debugPrint('[MerchantAuth] Network error: $e');
      throw Exception('Network error. Please check your internet connection.');
    } catch (e) {
      if (_shouldAttemptMerchantRecovery(e.toString())) {
        final recovered = await _attemptMerchantRecovery(email: email, password: password);
        if (recovered) {
          final tokenResult = await _loginWithKccId(
            identifier: email,
            password: password,
            clientId: resolvedClientId,
          );

          final meResponse = await http.get(
            Uri.parse('${ApiConfig.baseUrl}/kmall/me'),
            headers: {
              'Accept': 'application/json',
              'Authorization': 'Bearer ${tokenResult.accessToken}',
            },
          ).timeout(const Duration(seconds: 30));

          if (meResponse.statusCode < 200 || meResponse.statusCode >= 300) {
            final error = jsonDecode(meResponse.body);
            throw Exception(error['message'] ?? 'Failed to load merchant profile');
          }

          final meData = jsonDecode(meResponse.body) as Map<String, dynamic>;
          final dataNode = meData['data'] as Map<String, dynamic>?;
          final merchant = (dataNode?['merchant'] as Map<String, dynamic>?) ?? dataNode ?? {};

          final merchantIdsList = merchant['merchant_ids'] as List<dynamic>?;
          final merchantIds = merchantIdsList
                  ?.map((value) => value is int ? value : int.tryParse(value.toString()) ?? 0)
                  .where((value) => value > 0)
                  .toList() ??
              [];

          final permsList = merchant['permissions'] as List<dynamic>?;
          final permissions = permsList?.map((value) => value.toString()).toList() ?? [];

          final storeName = merchant['store_name'] as String? ?? merchant['name'] as String?;
          final storeEmail = merchant['store_email'] as String? ?? merchant['email'] as String?;

          final session = MerchantSession(
            token: tokenResult.accessToken,
            refreshToken: tokenResult.refreshToken,
            idToken: tokenResult.idToken,
            email: merchant['email'] as String? ?? email,
            name: merchant['name'] as String? ?? merchant['contact_person'] as String? ?? 'Merchant',
            role: merchant['role'] as String? ?? 'merchant_admin',
            expiresAt: tokenResult.expiresAt,
            merchantIds: merchantIds,
            permissions: permissions,
            logoUrl: merchant['logo_url'] as String?,
            mustChangePassword: merchant['must_change_password'] as bool? ?? false,
            storeName: storeName,
            storeEmail: storeEmail,
          );

          await _saveSession(session);
          _currentSession = session;
          sessionNotifier.value = session;

          return session;
        }
      }

      debugPrint('[MerchantAuth] Login error: $e');
      rethrow;
    }
  }

  bool _shouldAttemptMerchantRecovery(String error) {
    final normalized = error.toLowerCase();
    return normalized.contains('invalid credentials') ||
        normalized.contains('provided credentials are invalid') ||
        normalized.contains('invalid_grant');
  }

  Future<bool> _attemptMerchantRecovery({
    required String email,
    required String password,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/auth/merchant/recover-login'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'email': email.trim(),
          'password': password,
        }),
      ).timeout(const Duration(seconds: 30));

      return response.statusCode >= 200 && response.statusCode < 300;
    } catch (e) {
      debugPrint('[MerchantAuth] Recovery error: $e');
      return false;
    }
  }

  /// Change password
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    if (_currentSession == null) throw Exception('Not authenticated');

    final isPlatformAdmin = _currentSession!.isPlatformAdmin;
    final merchantId = _currentSession!.merchantId;

    if (isPlatformAdmin || merchantId == null) {
      final endpoint = '${ApiConfig.kccIdBaseUrl}/kccid/v1/change-password';
      final response = await http.post(
        Uri.parse(endpoint),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer ${_currentSession!.token}',
        },
        body: jsonEncode({
          'current_password': currentPassword,
          'new_password': newPassword,
        }),
      );

      if (response.statusCode == 200) {
        await updateSession(mustChangePassword: false);
      } else {
        if (response.statusCode == 401) {
          await handleAuthFailure();
        }
        final error = jsonDecode(response.body);
        throw Exception(error['message'] ?? 'Password change failed');
      }
      return;
    }

    final endpoint = '${ApiConfig.baseUrl}/kmall/merchant/$merchantId/change-password';

    try {
      final response = await http.post(
        Uri.parse(endpoint),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer ${_currentSession!.token}',
        },
        body: jsonEncode({
          'current_password': currentPassword,
          'new_password': newPassword,
          'new_password_confirmation': newPassword,
        }),
      );

      if (response.statusCode == 200) {
        // Update session
        await updateSession(mustChangePassword: false);
      } else {
        if (response.statusCode == 401) {
          await handleAuthFailure();
        }
        final error = jsonDecode(response.body);
        throw Exception(error['message'] ?? 'Password change failed');
      }
    } catch (e) {
      debugPrint('[MerchantAuth] Change password error: $e');
      rethrow;
    }
  }

  /// Clear session
  Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionKey);
    _currentSession = null;
    sessionNotifier.value = null;
  }

  /// Update current session with new data
  Future<void> updateSession({
    String? logoUrl,
    String? name,
    String? email,
    String? storeName,
    String? storeEmail,
    bool? mustChangePassword,
  }) async {
    if (_currentSession == null) {
      debugPrint('[MerchantAuth] updateSession called but no current session!');
      return;
    }
    
    final updatedSession = MerchantSession(
      token: _currentSession!.token,
      refreshToken: _currentSession!.refreshToken,
      idToken: _currentSession!.idToken,
      email: email ?? _currentSession!.email,
      name: name ?? _currentSession!.name,
      role: _currentSession!.role,
      expiresAt: _currentSession!.expiresAt,
      merchantIds: _currentSession!.merchantIds,
      permissions: _currentSession!.permissions,
      logoUrl: logoUrl ?? _currentSession!.logoUrl,
      mustChangePassword: mustChangePassword ?? _currentSession!.mustChangePassword,
      passwordWarning: _currentSession!.passwordWarning,
      storeName: storeName ?? _currentSession!.storeName,
      storeEmail: storeEmail ?? _currentSession!.storeEmail,
    );
    
    await _saveSession(updatedSession);
    _currentSession = updatedSession;
    sessionNotifier.value = updatedSession;
  }

  /// Logout
  Future<void> logout() async {
    if (_currentSession != null) {
      final merchantId = _currentSession!.merchantId;
      final endpoint = '${ApiConfig.baseUrl}/kmall/merchant/$merchantId/logout';

      try {
        await http.post(
          Uri.parse(endpoint),
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
            'Authorization': 'Bearer ${_currentSession!.token}',
          },
        );
      } catch (e) {
        debugPrint('[MerchantAuth] Logout API call failed: $e');
      }
    }
    
    await clearSession();
  }

  Future<void> _saveSession(MerchantSession session) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_sessionKey, jsonEncode(session.toJson()));
  }

  Future<KccIdTokens> _loginWithKccId({
    required String identifier,
    required String password,
    required String clientId,
  }) async {
    final response = await http.post(
      Uri.parse('${ApiConfig.kccIdBaseUrl}/kccid/v1/login'),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
      body: jsonEncode({
        'identifier': identifier,
        'password': password,
        'client_id': clientId,
        'scope': _defaultScope,
      }),
    ).timeout(const Duration(seconds: 30));

    final responseBody = response.body.isNotEmpty
        ? jsonDecode(response.body) as Map<String, dynamic>
        : <String, dynamic>{};

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        responseBody['message'] ??
            responseBody['error_description'] ??
            responseBody['error'] ??
            'Login failed',
      );
    }

    return _parseTokenResponse(responseBody);
  }

  KccIdTokens _parseTokenResponse(Map<String, dynamic> response) {
    final accessToken = response['access_token'] as String?;
    final refreshToken = response['refresh_token'] as String?;
    final idToken = response['id_token'] as String?;
    final expiresIn = response['expires_in'] as int?;

    if (accessToken == null || accessToken.isEmpty) {
      throw Exception('Invalid token response');
    }

    return KccIdTokens(
      accessToken: accessToken,
      refreshToken: refreshToken,
      idToken: idToken,
      expiresAt: DateTime.now().add(Duration(seconds: expiresIn ?? 3600)),
    );
  }
}
