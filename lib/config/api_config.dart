import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_dotenv/flutter_dotenv.dart';

class ApiConfig {
  static const String _envPlenorhubBaseUrl = String.fromEnvironment('PLENORHUB_API_BASE_URL');
  static const String _envPlenorhubServerUrl = String.fromEnvironment('PLENORHUB_SERVER_URL');
  static const String _envPlenorhubKccIdBaseUrl = String.fromEnvironment('PLENORHUB_KCC_ID_BASE_URL');
  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');
  static const String _envServerUrl = String.fromEnvironment('API_SERVER_URL');
  static const String _envKccIdBaseUrl = String.fromEnvironment('KCC_ID_BASE_URL');

  static const String productionUrl = 'https://plenorhub-production.up.railway.app/api/v1';
  static const String localUrl = 'http://localhost:8000/api/v1';

  // KCC ID is a standalone identity service and should not default to PlenorHub
  static const String _prodKccIdUrl = 'https://kccid-production.up.railway.app';
  static const String _localKccIdUrl = 'http://localhost:8050';

  static String? _envValue(String key) {
    try {
      final value = dotenv.env[key];
      if (value != null && value.isNotEmpty) return value;
    } catch (_) {}
    return null;
  }

  /// API Base URL
  static String get baseUrl {
    final v = _envValue('PLENORHUB_API_BASE_URL') ??
        _envValue('API_BASE_URL');
    if (v != null) return v;
    if (_envPlenorhubBaseUrl.isNotEmpty) return _envPlenorhubBaseUrl;
    if (_envBaseUrl.isNotEmpty) return _envBaseUrl;
    return kDebugMode ? localUrl : productionUrl;
  }

  /// Root server URL without the /api suffix
  static String get serverBaseUrl {
    final v = _envValue('PLENORHUB_SERVER_URL') ??
        _envValue('API_SERVER_URL');
    if (v != null) return v;
    if (_envPlenorhubServerUrl.isNotEmpty) return _envPlenorhubServerUrl;
    if (_envServerUrl.isNotEmpty) return _envServerUrl;
    final url = baseUrl;
    if (url.endsWith('/api/v1')) return url.substring(0, url.length - 7);
    if (url.endsWith('/api')) return url.substring(0, url.length - 4);
    return url;
  }

  /// KCC ID base URL — always points to the standalone kccid service
  static String get kccIdBaseUrl {
    final v = _envValue('PLENORHUB_KCC_ID_BASE_URL') ??
        _envValue('KCC_ID_BASE_URL');
    if (v != null) return v;
    if (_envPlenorhubKccIdBaseUrl.isNotEmpty) return _envPlenorhubKccIdBaseUrl;
    if (_envKccIdBaseUrl.isNotEmpty) return _envKccIdBaseUrl;
    // Merchant portal authenticates against the standalone KCC ID service
    return kDebugMode ? _localKccIdUrl : _prodKccIdUrl;
  }

  /// KCC ID OAuth client id for PKCE flows
  static String get kccClientId {
    return merchantKccClientId;
  }

  static String get merchantKccClientId {
    final v = _envValue('PLENORHUB_MERCHANT_KCC_CLIENT_ID') ??
        _envValue('KCC_CLIENT_ID');
    if (v != null) return v;
    return const String.fromEnvironment(
      'PLENORHUB_MERCHANT_KCC_CLIENT_ID',
      defaultValue: 'bigk_merchant',
    );
  }

  static String get adminKccClientId {
    final v = _envValue('PLENORHUB_ADMIN_KCC_CLIENT_ID');
    if (v != null) return v;
    return const String.fromEnvironment(
      'PLENORHUB_ADMIN_KCC_CLIENT_ID',
      defaultValue: 'plenorhub_admin',
    );
  }

  static String get legacyKccClientId {
    final v = _envValue('KCC_CLIENT_ID');
    if (v != null) return v;
    return const String.fromEnvironment('KCC_CLIENT_ID', defaultValue: 'bigk_merchant');
  }
}
