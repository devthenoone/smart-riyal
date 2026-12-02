import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../core/constants/app_constants.dart';
import 'secure_storage_service.dart';

// ---------------------------------------------------------------------------
// Custom exceptions
// ---------------------------------------------------------------------------

class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});
  final String message;
  final int? statusCode;

  @override
  String toString() => 'ApiException($statusCode): $message';
}

class UnauthorisedException extends ApiException {
  const UnauthorisedException() : super('Session expired. Please sign in again.', statusCode: 401);
}

class NetworkException extends ApiException {
  const NetworkException() : super('No internet connection. Please check your network.');
}

// ---------------------------------------------------------------------------
// ApiService
// ---------------------------------------------------------------------------

/// Singleton HTTP client for all Smart Riyal backend calls.
///
/// Features:
/// - Automatic Bearer-token injection from [SecureStorageService].
/// - 401 handling: throws [UnauthorisedException] for the caller to redirect.
/// - Network-error → [NetworkException] with user-friendly message.
/// - Configurable base URL via [kApiBase] (single constant — never hardcoded here).
///
/// PRODUCTION TODO — Certificate Pinning:
/// Replace the default [http.Client] with a custom [HttpClient] that overrides
/// [HttpClient.badCertificateCallback] or, preferably, use the `ssl_pinning_plugin`
/// / `dart_custom_ssl` package and supply your server's certificate SHA-256
/// fingerprint(s).  Example:
///
/// ```dart
/// final httpClient = HttpClient()
///   ..badCertificateCallback = (cert, host, port) {
///     const expected = 'AA:BB:CC:...'; // your cert fingerprint
///     return cert.pem.contains(expected);
///   };
/// _client = IOClient(httpClient);
/// ```
///
/// SECURITY NOTES:
/// - Never log full request / response bodies — they may contain tokens or PII.
/// - All tokens come from [SecureStorageService] — never from widget state.
class ApiService {
  ApiService._();
  static final ApiService instance = ApiService._();

  final http.Client _client = http.Client();
  final _storage = SecureStorageService.instance;

  // ---------------------------------------------------------------------------
  // Private helpers
  // ---------------------------------------------------------------------------

  Future<Map<String, String>> _headers({bool multipart = false}) async {
    final token = await _storage.getToken();
    return {
      if (!multipart) HttpHeaders.contentTypeHeader: 'application/json',
      HttpHeaders.acceptHeader: 'application/json',
      if (token != null) HttpHeaders.authorizationHeader: 'Bearer $token',
    };
  }

  Uri _uri(String path) {
    // kApiBase already contains scheme (http for local dev).
    // In production replace kApiBase with an https:// URL.
    return Uri.parse('$kApiBase$path');
  }

  dynamic _parse(http.Response response) {
    if (response.statusCode == 401) throw const UnauthorisedException();
    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.body.isEmpty) return null;
      return jsonDecode(response.body);
    }

    // Try to extract a backend error message.
    String message = 'Request failed (${response.statusCode})';
    try {
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      message = (body['detail'] ?? body['message'] ?? message).toString();
    } catch (_) {}
    throw ApiException(message, statusCode: response.statusCode);
  }

  Future<T> _guard<T>(Future<T> Function() fn) async {
    try {
      return await fn();
    } on UnauthorisedException {
      rethrow;
    } on ApiException {
      rethrow;
    } on SocketException {
      throw const NetworkException();
    } on HttpException {
      throw const NetworkException();
    } on FormatException catch (e) {
      throw ApiException('Unexpected response format: ${e.message}');
    }
  }

  // ---------------------------------------------------------------------------
  // Public methods
  // ---------------------------------------------------------------------------

  Future<dynamic> get(String path) async {
    return _guard(() async {
      final response = await _client.get(_uri(path), headers: await _headers());
      return _parse(response);
    });
  }

  Future<dynamic> post(String path, Map<String, dynamic> body) async {
    return _guard(() async {
      final response = await _client.post(
        _uri(path),
        headers: await _headers(),
        body: jsonEncode(body),
      );
      return _parse(response);
    });
  }

  /// Sends a form-encoded (application/x-www-form-urlencoded) POST.
  Future<dynamic> postForm(String path, Map<String, String> body) async {
    return _guard(() async {
      final headers = await _headers();
      headers[HttpHeaders.contentTypeHeader] =
          'application/x-www-form-urlencoded';
      final response = await _client.post(
        _uri(path),
        headers: headers,
        body: body,
      );
      return _parse(response);
    });
  }

  Future<dynamic> put(String path, Map<String, dynamic> body) async {
    return _guard(() async {
      final response = await _client.put(
        _uri(path),
        headers: await _headers(),
        body: jsonEncode(body),
      );
      return _parse(response);
    });
  }

  Future<dynamic> patch(String path, Map<String, dynamic> body) async {
    return _guard(() async {
      final response = await _client.patch(
        _uri(path),
        headers: await _headers(),
        body: jsonEncode(body),
      );
      return _parse(response);
    });
  }

  Future<dynamic> delete(String path) async {
    return _guard(() async {
      final response =
          await _client.delete(_uri(path), headers: await _headers());
      return _parse(response);
    });
  }

  /// Uploads a file as multipart/form-data.
  /// [fieldName] is the form field name (e.g. "file").
  /// [fileBytes] is the raw file content.
  /// [fileName] is the suggested filename (e.g. "receipt.jpg").
  /// [mimeType] is the content type (e.g. "image/jpeg").
  Future<dynamic> uploadFile(
    String path, {
    required String fieldName,
    required List<int> fileBytes,
    required String fileName,
    String mimeType = 'image/jpeg',
    Map<String, String> fields = const {},
  }) async {
    return _guard(() async {
      final token = await _storage.getToken();
      final request = http.MultipartRequest('POST', _uri(path));
      if (token != null) {
        request.headers[HttpHeaders.authorizationHeader] = 'Bearer $token';
      }
      request.headers[HttpHeaders.acceptHeader] = 'application/json';
      fields.forEach((k, v) => request.fields[k] = v);
      request.files.add(http.MultipartFile.fromBytes(
        fieldName,
        fileBytes,
        filename: fileName,
        contentType: MediaType.parse(mimeType),
      ));
      final streamed = await request.send();
      final response = await http.Response.fromStream(streamed);
      return _parse(response);
    });
  }
}
