import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:universal_html/html.dart' as html;

import '../config/api_config.dart';
import 'merchant_auth_service.dart';

class MultipartBinary {
  const MultipartBinary({
    required this.fieldName,
    required this.bytes,
    required this.filename,
  });

  final String fieldName;
  final List<int> bytes;
  final String filename;
}

class MerchantApiClient {
  MerchantApiClient({MerchantAuthService? authService})
    : _authService = authService ?? MerchantAuthService();

  final MerchantAuthService _authService;

  int get merchantId {
    final id = _authService.merchantId;
    if (id == null) {
      throw Exception('Not authenticated');
    }
    return id;
  }

  String merchantPathFor(int merchantId) => '/kmall/merchant/$merchantId';

  String get merchantPath => merchantPathFor(merchantId);

  String merchantScopedPath(String suffix) {
    return merchantScopedPathFor(merchantId, suffix);
  }

  String merchantScopedPathFor(int merchantId, String suffix) {
    if (!suffix.startsWith('/')) {
      throw ArgumentError.value(
        suffix,
        'suffix',
        'Merchant-scoped path suffix must start with /.',
      );
    }

    return '${merchantPathFor(merchantId)}$suffix';
  }

  Map<String, String> get jsonHeaders => {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
    if (_authService.currentSession != null)
      'Authorization': 'Bearer ${_authService.currentSession!.token}',
  };

  Future<void> _ensureValidToken() async {
    final session = _authService.currentSession;
    if (session != null && session.isExpired) {
      await _authService.refreshSession();
    }
  }

  Future<Map<String, dynamic>> getJson(
    String path, {
    Map<String, String>? queryParams,
  }) async {
    await _ensureValidToken();
    final uri = Uri.parse(
      '${ApiConfig.baseUrl}$path',
    ).replace(queryParameters: queryParams);
    final response = await http
        .get(uri, headers: jsonHeaders)
        .timeout(const Duration(seconds: 30));
    return _handleJsonResponse(
      response,
      retryRequest: () => http
          .get(uri, headers: jsonHeaders)
          .timeout(const Duration(seconds: 30)),
    );
  }

  Future<Map<String, dynamic>> postJson(
    String path, {
    Map<String, dynamic>? body,
    Duration timeout = const Duration(seconds: 30),
  }) async {
    await _ensureValidToken();
    final uri = Uri.parse('${ApiConfig.baseUrl}$path');
    final encoded = body != null ? jsonEncode(body) : null;
    final response = await http
        .post(uri, headers: jsonHeaders, body: encoded)
        .timeout(timeout);
    return _handleJsonResponse(
      response,
      retryRequest: () =>
          http.post(uri, headers: jsonHeaders, body: encoded).timeout(timeout),
    );
  }

  Future<Map<String, dynamic>> putJson(
    String path, {
    Map<String, dynamic>? body,
  }) async {
    await _ensureValidToken();
    final uri = Uri.parse('${ApiConfig.baseUrl}$path');
    final encoded = body != null ? jsonEncode(body) : null;
    final response = await http
        .put(uri, headers: jsonHeaders, body: encoded)
        .timeout(const Duration(seconds: 30));
    return _handleJsonResponse(
      response,
      retryRequest: () => http
          .put(uri, headers: jsonHeaders, body: encoded)
          .timeout(const Duration(seconds: 30)),
    );
  }

  Future<Map<String, dynamic>> deleteJson(String path) async {
    await _ensureValidToken();
    final uri = Uri.parse('${ApiConfig.baseUrl}$path');
    final response = await http
        .delete(uri, headers: jsonHeaders)
        .timeout(const Duration(seconds: 30));
    return _handleJsonResponse(
      response,
      retryRequest: () => http
          .delete(uri, headers: jsonHeaders)
          .timeout(const Duration(seconds: 30)),
    );
  }

  Future<Map<String, dynamic>> sendMultipart(
    String path, {
    String method = 'POST',
    Map<String, String>? fields,
    List<MultipartBinary> files = const [],
    Duration timeout = const Duration(seconds: 60),
    void Function(double progress)? onProgress,
  }) async {
    await _ensureValidToken();
    final token = _authService.currentSession?.token;
    if (token == null || token.isEmpty) {
      throw Exception('Not authenticated');
    }

    if (kIsWeb) {
      final completer = Completer<Map<String, dynamic>>();
      final xhr = html.HttpRequest();
      xhr.open(method, '${ApiConfig.baseUrl}$path');
      xhr.setRequestHeader('Authorization', 'Bearer $token');
      xhr.setRequestHeader('Accept', 'application/json');

      final formData = html.FormData();
      if (fields != null) {
        fields.forEach((k, v) => formData.append(k, v));
      }
      for (final file in files) {
        final Uint8List u8 = file.bytes is Uint8List
            ? (file.bytes as Uint8List)
            : Uint8List.fromList(file.bytes);
        final blob = html.Blob([u8], inferContentType(file.filename));
        formData.appendBlob(file.fieldName, blob, file.filename);
      }

      if (onProgress != null) {
        xhr.upload.onProgress.listen((e) {
          if (e.lengthComputable == true && e.total != null && e.total! > 0) {
            final ratio = e.loaded! / e.total!;
            onProgress(ratio.clamp(0.0, 1.0));
          }
        });
      }

      xhr.onLoad.listen((_) {
        final status = xhr.status ?? 0;
        final text = xhr.responseText ?? '';
        if (status >= 200 && status < 300) {
          if (text.isEmpty) {
            completer.complete({});
            return;
          }
          try {
            final decoded = jsonDecode(text);
            if (decoded is Map<String, dynamic>) {
              completer.complete(decoded);
            } else if (decoded is Map) {
              completer.complete(Map<String, dynamic>.from(decoded));
            } else {
              completer.complete({'data': decoded});
            }
          } catch (e) {
            completer.completeError(Exception('Invalid response from server'));
          }
        } else {
          try {
            final decoded = jsonDecode(text);
            final msg = (decoded is Map) ? (decoded['message'] ?? decoded['error']) : null;
            completer.completeError(Exception(msg?.toString() ?? 'Upload failed ($status)'));
          } catch (_) {
            completer.completeError(Exception('Upload failed ($status)'));
          }
        }
      });

      xhr.onError.listen((_) => completer.completeError(Exception('Network error during upload')));
      xhr.onTimeout.listen((_) => completer.completeError(Exception('Upload request timed out')));
      xhr.timeout = timeout.inMilliseconds;
      xhr.send(formData);
      return completer.future;
    }

    final request = http.MultipartRequest(
      method,
      Uri.parse('${ApiConfig.baseUrl}$path'),
    );
    request.headers['Authorization'] = 'Bearer $token';
    request.headers['Accept'] = 'application/json';

    if (fields != null) {
      request.fields.addAll(fields);
    }

    for (final file in files) {
      request.files.add(
        http.MultipartFile.fromBytes(
          file.fieldName,
          file.bytes,
          filename: file.filename,
          contentType: MediaType.parse(inferContentType(file.filename)),
        ),
      );
    }

    onProgress?.call(0.1);
    final streamed = await request.send().timeout(timeout);
    onProgress?.call(0.9);
    final response = await http.Response.fromStream(streamed);
    onProgress?.call(1.0);
    return _handleJsonResponse(response);
  }

  List<Map<String, dynamic>> extractList(
    Map<String, dynamic> response, {
    String primaryKey = 'data',
    String? fallbackKey,
  }) {
    final primary = response[primaryKey];
    if (primary is List) {
      return primary
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    if (primary is Map && primary['data'] is List) {
      return (primary['data'] as List)
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    if (fallbackKey != null && response[fallbackKey] is List) {
      return (response[fallbackKey] as List)
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    return [];
  }

  Map<String, dynamic> extractMap(
    Map<String, dynamic> response, {
    String primaryKey = 'data',
    String? fallbackKey,
  }) {
    final primary = response[primaryKey];
    if (primary is Map<String, dynamic>) {
      return primary;
    }
    if (primary is Map) {
      return Map<String, dynamic>.from(primary);
    }
    if (fallbackKey != null && response[fallbackKey] is Map) {
      return Map<String, dynamic>.from(response[fallbackKey] as Map);
    }
    return response;
  }

  String inferContentType(String filename) {
    final extension = filename.split('.').last.toLowerCase();
    return switch (extension) {
      'jpg' || 'jpeg' => 'image/jpeg',
      'png' => 'image/png',
      'gif' => 'image/gif',
      'webp' => 'image/webp',
      _ => 'application/octet-stream',
    };
  }

  Future<Map<String, dynamic>> _handleJsonResponse(
    http.Response response, {
    Future<http.Response> Function()? retryRequest,
  }) async {
    if (response.statusCode == 401) {
      // Try silent refresh first
      if (retryRequest != null) {
        final refreshed = await _authService.handleAuthFailure();
        if (refreshed) {
          // Retry once with the new token
          final retried = await retryRequest();
          if (retried.statusCode != 401) {
            return _handleJsonResponse(retried); // no retry on second call
          }
        }
      } else {
        await _authService.handleAuthFailure();
      }
      throw Exception('Session expired. Please log in again.');
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(_extractErrorMessage(response));
    }

    if (response.body.isEmpty) {
      return {};
    }

    final decoded = jsonDecode(response.body);
    if (decoded is Map<String, dynamic>) {
      return decoded;
    }
    if (decoded is Map) {
      return Map<String, dynamic>.from(decoded);
    }

    debugPrint(
      '[MerchantApiClient] Unexpected response body: ${response.body}',
    );
    return {};
  }

  String _extractErrorMessage(http.Response response) {
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        final errorField = decoded['error'];
        final errorStr = (errorField is String) ? errorField : null;
        return decoded['message'] as String? ??
            errorStr ??
            decoded['error_description'] as String? ??
            'Request failed: ${response.statusCode}';
      }
      if (decoded is Map) {
        final mapped = Map<String, dynamic>.from(decoded);
        final errorField = mapped['error'];
        final errorStr = (errorField is String) ? errorField : null;
        return mapped['message'] as String? ??
            errorStr ??
            mapped['error_description'] as String? ??
            'Request failed: ${response.statusCode}';
      }
    } catch (_) {
      if (response.body.isNotEmpty) {
        return 'Request failed: ${response.statusCode}';
      }
    }
    return 'Request failed: ${response.statusCode}';
  }
}
