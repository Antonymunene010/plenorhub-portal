import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config/api_config.dart';

/// Merchant authentication session (using same auth as admin but for merchants)
class MerchantSession {
  final String token;
  final String email;
  final String name;
  final String role; // merchant_admin or merchant_staff
  final DateTime expiresAt;
  final List<int> merchantIds;
  final List<String> permissions;
  final String? logoUrl;
  final bool mustChangePassword;

  MerchantSession({
    required this.token,
    required this.email,
    required this.name,
    required this.role,
    required this.expiresAt,
    this.merchantIds = const [],
    this.permissions = const [],
    this.logoUrl,
    this.mustChangePassword = false,
  });

  bool get isExpired => DateTime.now().isAfter(expiresAt);
  bool get isMerchantAdmin => role == 'merchant_admin';
  bool get isMerchantStaff => role == 'merchant_staff';
  bool get isPlenorHubAdmin => role == 'plenorhub_admin';
  bool get isSuperAdmin => role == 'super_admin';
  
  /// Check if this is any kind of platform-level admin (not merchant specific)
  bool get isPlatformAdmin => isPlenorHubAdmin || isSuperAdmin;
  
  /// Get primary merchant ID
  int? get merchantId => merchantIds.isNotEmpty ? merchantIds.first : null;
  
  /// Check if user has a specific permission
  bool hasPermission(String permission) {
    if (isMerchantAdmin || isPlatformAdmin) return true;
    return permissions.contains(permission);
  }

  Map<String, dynamic> toJson() => {
    'token': token,
    'email': email,
    'name': name,
    'role': role,
    'expiresAt': expiresAt.toIso8601String(),
    'merchantIds': merchantIds,
    'permissions': permissions,
    'logoUrl': logoUrl,
    'mustChangePassword': mustChangePassword,
  };

  factory MerchantSession.fromJson(Map<String, dynamic> json) => MerchantSession(
    token: json['token'] as String,
    email: json['email'] as String,
    name: json['name'] as String,
    role: json['role'] as String,
    expiresAt: DateTime.parse(json['expiresAt'] as String),
    merchantIds: (json['merchantIds'] as List<dynamic>?)?.cast<int>() ?? [],
    permissions: (json['permissions'] as List<dynamic>?)?.cast<String>() ?? [],
    logoUrl: json['logoUrl'] as String?,
    mustChangePassword: json['mustChangePassword'] as bool? ?? false,
  );
}

/// Service for merchant authentication (uses same auth endpoint as admin)
class MerchantAuthService {
  static final MerchantAuthService _instance = MerchantAuthService._internal();
  factory MerchantAuthService() => _instance;
  MerchantAuthService._internal();

  static const String _sessionKey = 'merchant_session';
  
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
  
  /// Handle authentication failure
  Future<void> handleAuthFailure() async {
    debugPrint('[MerchantAuth] Authentication failure - clearing session');
    await clearSession();
    onAuthFailure?.call();
  }

  /// Load saved session
  Future<MerchantSession?> loadSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final sessionJson = prefs.getString(_sessionKey);
      
      if (sessionJson == null) return null;
      
      final session = MerchantSession.fromJson(jsonDecode(sessionJson));
      
      if (session.isExpired) {
        await clearSession();
        return null;
      }
      
      _currentSession = session;
      sessionNotifier.value = session;
      return session;
    } catch (e) {
      debugPrint('[MerchantAuth] Failed to load session: $e');
      return null;
    }
  }

  /// Login with email and password via KCC ID PKCE flow.
  Future<MerchantSession> login({
    required String email,
    required String password,
  }) async {
    try {
      final codeVerifier = _generateCodeVerifier();
      final codeChallenge = _codeChallenge(codeVerifier);

      final authorizeResponse = await http.post(
        Uri.parse('${ApiConfig.serverBaseUrl}/kcc-id/authorize'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'identifier': email,
          'password': password,
          'client_id': ApiConfig.kccClientId,
          'code_challenge': codeChallenge,
          'code_challenge_method': 'S256',
          'scope': 'openid profile email',
        }),
      ).timeout(
        const Duration(seconds: 30),
        onTimeout: () {
          throw Exception('Connection timed out. Please check your internet connection.');
        },
      );

      if (authorizeResponse.statusCode < 200 || authorizeResponse.statusCode >= 300) {
        final error = jsonDecode(authorizeResponse.body);
        throw Exception(error['message'] ?? error['error_description'] ?? 'Login failed');
      }

      final authorizeData = jsonDecode(authorizeResponse.body) as Map<String, dynamic>;
      final authCode = authorizeData['code'] as String?;
      if (authCode == null || authCode.isEmpty) {
        throw Exception('Missing authorization code');
      }

      final tokenResponse = await http.post(
        Uri.parse('${ApiConfig.serverBaseUrl}/kcc-id/token'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'grant_type': 'authorization_code',
          'client_id': ApiConfig.kccClientId,
          'code': authCode,
          'code_verifier': codeVerifier,
        }),
      ).timeout(
        const Duration(seconds: 30),
        onTimeout: () {
          throw Exception('Connection timed out. Please check your internet connection.');
        },
      );

      if (tokenResponse.statusCode < 200 || tokenResponse.statusCode >= 300) {
        final error = jsonDecode(tokenResponse.body);
        throw Exception(error['message'] ?? error['error_description'] ?? 'Login failed');
      }

      final tokenData = jsonDecode(tokenResponse.body) as Map<String, dynamic>;
      final accessToken = tokenData['access_token'] as String?;
      if (accessToken == null || accessToken.isEmpty) {
        throw Exception('Missing access token');
      }

      final meResponse = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/merchant/me'),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $accessToken',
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
          (meData['merchant'] as Map<String, dynamic>?) ??
          {};

      final merchantIdsList = merchant['merchant_ids'] as List<dynamic>?;
      final merchantIds = merchantIdsList
              ?.map((e) => e is int ? e : int.tryParse(e.toString()) ?? 0)
              .where((e) => e > 0)
              .toList() ??
          [];

      final permsList = merchant['permissions'] as List<dynamic>?;
      final permissions = permsList?.map((e) => e.toString()).toList() ?? [];

      final session = MerchantSession(
        token: accessToken,
        email: merchant['email'] as String? ?? email,
        name: merchant['name'] as String? ?? merchant['contact_person'] as String? ?? 'Merchant',
        role: merchant['role'] as String? ?? 'merchant_admin',
        expiresAt: DateTime.now().add(
          Duration(seconds: (tokenData['expires_in'] as int?) ?? (7 * 24 * 60 * 60)),
        ),
        merchantIds: merchantIds,
        permissions: permissions,
        logoUrl: merchant['logo_url'] as String?,
        mustChangePassword: merchant['must_change_password'] as bool? ?? false,
      );

      await _saveSession(session);
      _currentSession = session;
      sessionNotifier.value = session;

      return session;
    } on http.ClientException catch (e) {
      debugPrint('[MerchantAuth] Network error: $e');
      throw Exception('Network error. Please check your internet connection.');
    } catch (e) {
      debugPrint('[MerchantAuth] Login error: $e');
      rethrow;
    }
  }

  /// Change password
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    if (_currentSession == null) throw Exception('Not authenticated');

    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/merchant/change-password'),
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
        final error = jsonDecode(response.body);
        throw Exception(error['message'] ?? 'Password change failed');
      }
    } catch (e) {
      debugPrint('[MerchantAuth] Change password error: $e');
      rethrow;
    }
  }

  /// Save session to storage
  Future<void> _saveSession(MerchantSession session) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_sessionKey, jsonEncode(session.toJson()));
  }

  /// Clear session
  Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionKey);
    _currentSession = null;
    sessionNotifier.value = null;
  }

  /// Update current session with new data
  Future<void> updateSession({String? logoUrl, String? name, bool? mustChangePassword}) async {
    if (_currentSession == null) {
      debugPrint('[MerchantAuth] updateSession called but no current session!');
      return;
    }
    
    final updatedSession = MerchantSession(
      token: _currentSession!.token,
      email: _currentSession!.email,
      name: name ?? _currentSession!.name,
      role: _currentSession!.role,
      expiresAt: _currentSession!.expiresAt,
      merchantIds: _currentSession!.merchantIds,
      permissions: _currentSession!.permissions,
      logoUrl: logoUrl ?? _currentSession!.logoUrl,
      mustChangePassword: mustChangePassword ?? _currentSession!.mustChangePassword,
    );
    
    await _saveSession(updatedSession);
    _currentSession = updatedSession;
    sessionNotifier.value = updatedSession;
  }

  /// Logout
  Future<void> logout() async {
    if (_currentSession != null) {
      try {
        await http.post(
          Uri.parse('${ApiConfig.baseUrl}/merchant/logout'),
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

  String _generateCodeVerifier() {
    final random = Random.secure();
    final bytes = List<int>.generate(32, (_) => random.nextInt(256));
    return base64UrlEncode(bytes).replaceAll('=', '');
  }

  String _codeChallenge(String verifier) {
    final hash = sha256.convert(utf8.encode(verifier)).bytes;
    return base64UrlEncode(hash).replaceAll('=', '');
  }
}
