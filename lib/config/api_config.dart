import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_dotenv/flutter_dotenv.dart';

class ApiConfig {
  static const String _envPlenorhubBaseUrl = String.fromEnvironment('PLENORHUB_API_BASE_URL');
  static const String _envPlenorhubServerUrl = String.fromEnvironment('PLENORHUB_SERVER_URL');
  static const String _envPlenorhubKccIdBaseUrl = String.fromEnvironment('PLENORHUB_KCC_ID_BASE_URL');
  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');
  static const String _envServerUrl = String.fromEnvironment('API_SERVER_URL');
  static const String _envKccIdBaseUrl = String.fromEnvironment('KCC_ID_BASE_URL');
  /// Production API URL
  static const String productionUrl = 'https://kcc-backend-production.up.railway.app/api/v1';
  
  /// Local development URL
  static const String localUrl = 'http://localhost:8000/api/v1';

  static String? _envValue(String key) {
    try {
      final value = dotenv.env[key];
      if (value != null && value.isNotEmpty) {
        return value;
      }
    } catch (_) {
    }

    return null;
  }
  
  /// API Base URL - uses local URL for debug, production for release
  static String get baseUrl {
    final appSpecificDotenvValue = _envValue('PLENORHUB_API_BASE_URL');
    if (appSpecificDotenvValue != null) {
      return appSpecificDotenvValue;
    }

    final dotenvValue = _envValue('API_BASE_URL');
    if (dotenvValue != null) {
      return dotenvValue;
    }

    // Check compile-time environment variable first
    if (_envPlenorhubBaseUrl.isNotEmpty) {
      return _envPlenorhubBaseUrl;
    }

    if (_envBaseUrl.isNotEmpty) {
      return _envBaseUrl;
    }
    
    // For debug builds, use local server
    if (kDebugMode) {
      return localUrl;
    }
    
    // For release builds, use production
    return productionUrl;
  }

  /// Root server URL without the /api suffix (used for assets)
  static String get serverBaseUrl {
    final appSpecificDotenvValue = _envValue('PLENORHUB_SERVER_URL');
    if (appSpecificDotenvValue != null) {
      return appSpecificDotenvValue;
    }

    final dotenvValue = _envValue('API_SERVER_URL');
    if (dotenvValue != null) {
      return dotenvValue;
    }

    if (_envPlenorhubServerUrl.isNotEmpty) {
      return _envPlenorhubServerUrl;
    }

    if (_envServerUrl.isNotEmpty) {
      return _envServerUrl;
    }

    final url = baseUrl;
    if (url.endsWith('/api/v1')) {
      return url.substring(0, url.length - 7);
    }
    if (url.endsWith('/api')) {
      return url.substring(0, url.length - 4);
    }
    return url;
  }

  static String get kccIdBaseUrl {
    final appSpecificDotenvValue = _envValue('PLENORHUB_KCC_ID_BASE_URL');
    if (appSpecificDotenvValue != null) {
      return appSpecificDotenvValue;
    }

    final dotenvValue = _envValue('KCC_ID_BASE_URL');
    if (dotenvValue != null) {
      return dotenvValue;
    }

    if (_envPlenorhubKccIdBaseUrl.isNotEmpty) {
      return _envPlenorhubKccIdBaseUrl;
    }

    if (_envKccIdBaseUrl.isNotEmpty) {
      return _envKccIdBaseUrl;
    }

    return serverBaseUrl;
  }

  /// KCC ID OAuth client id for PKCE flows
  static String get kccClientId {
    final dotenvValue = _envValue('KCC_CLIENT_ID');
    if (dotenvValue != null) {
      return dotenvValue;
    }

    return const String.fromEnvironment('KCC_CLIENT_ID', defaultValue: 'bigk_merchant');
  }
}
