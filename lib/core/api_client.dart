import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../config/app_config.dart';
import 'api_exception.dart';
import 'reauth.dart';
import 'session.dart';

class ApiClient {
  ApiClient(this._session);
  final Session _session;

  Future<bool>? _refreshInFlight;

  Map<String, String> _headers({bool json = true}) => {
        if (json) 'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (_session.jwtToken != null)
          'Authorization': 'Bearer ${_session.jwtToken}',
      };

  Map<String, String> _headersWithToken(String token, {bool json = true}) => {
        if (json) 'Content-Type': 'application/json',
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      };

  void _logRequest(String method, Uri uri, {Object? body}) {
    if (!kDebugMode) return;
    debugPrint('--> $method $uri');
    if (body != null) debugPrint('    body: ${jsonEncode(body)}');
  }

  void _logResponse(http.Response resp) {
    if (!kDebugMode) return;
    debugPrint('<-- ${resp.statusCode} ${resp.request?.url}');
    debugPrint('    body: ${resp.body}');
  }

  dynamic _unwrap(http.Response resp) => _unwrapResult(resp).data;

  ApiResult _unwrapResult(http.Response resp) {
    _logResponse(resp);
    Map<String, dynamic> body;
    try {
      body = resp.body.isEmpty
          ? <String, dynamic>{}
          : jsonDecode(resp.body) as Map<String, dynamic>;
    } catch (_) {
      if (resp.statusCode >= 200 && resp.statusCode < 300) return const ApiResult(null, null);
      throw ApiException('Unexpected response', statusCode: resp.statusCode);
    }

    final status = (body['Status'] ?? body['status'])?.toString();
    final errorList = body['ErrorMessages'] ?? body['errorMessages'];
    final details = errorList is List ? errorList.map((e) => e.toString()).where((e) => e.isNotEmpty).toList() : const <String>[];
    final message = details.isNotEmpty
        ? details.join('\n')
        : (body['Message'] ?? body['message'])?.toString() ?? 'Request failed';

    if (resp.statusCode == 401) {
      throw ApiException('Your session has expired. Please log in again.', statusCode: 401);
    }
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw ApiException(message, statusCode: resp.statusCode);
    }
    if (status != null && status.toLowerCase() == 'failed') {
      throw ApiException(message, statusCode: resp.statusCode);
    }
    return ApiResult(
      (body['Message'] ?? body['message'])?.toString(),
      body['data'] ?? body['Data'] ?? body,
    );
  }

  Future<ApiResult> postResult(String path, {Object? body, Map<String, dynamic>? query}) async {
    final uri = AppConfig.instance.buildUri(path, query);
    final resp = await _withAuthRetry(() {
      _logRequest('POST', uri, body: body);
      return http.post(uri, headers: _headers(), body: jsonEncode(body ?? {}));
    });
    return _unwrapResult(resp);
  }

  Future<dynamic> get(String path, {Map<String, dynamic>? query}) async {
    final uri = AppConfig.instance.buildUri(path, query);
    final resp = await _withAuthRetry(() {
      _logRequest('GET', uri);
      return http.get(uri, headers: _headers());
    });
    return _unwrap(resp);
  }

  Future<dynamic> post(String path, {Object? body, Map<String, dynamic>? query}) async {
    final uri = AppConfig.instance.buildUri(path, query);
    final resp = await _withAuthRetry(() {
      _logRequest('POST', uri, body: body);
      return http.post(uri, headers: _headers(), body: jsonEncode(body ?? {}));
    });
    return _unwrap(resp);
  }

  Future<dynamic> put(String path, {Object? body, Map<String, dynamic>? query}) async {
    final uri = AppConfig.instance.buildUri(path, query);
    final resp = await _withAuthRetry(() {
      _logRequest('PUT', uri, body: body);
      return http.put(uri, headers: _headers(), body: jsonEncode(body ?? {}));
    });
    return _unwrap(resp);
  }

  Future<dynamic> delete(String path, {Map<String, dynamic>? query}) async {
    final uri = AppConfig.instance.buildUri(path, query);
    final resp = await _withAuthRetry(() {
      _logRequest('DELETE', uri);
      return http.delete(uri, headers: _headers());
    });
    return _unwrap(resp);
  }

  Future<http.Response> _withAuthRetry(Future<http.Response> Function() send) async {
    var resp = await send();
    if (resp.statusCode != 401) return resp;

    if (await _tryRefresh()) {
      resp = await send();
      if (resp.statusCode != 401) return resp;
    }
    if (await Reauth.instance.request(_session)) {
      resp = await send();
      if (resp.statusCode != 401) return resp;
    }
    await _session.signOut();
    return resp;
  }

  Future<bool> _tryRefresh() {
    return _refreshInFlight ??= _doRefresh().whenComplete(() => _refreshInFlight = null);
  }

  Future<bool> _doRefresh() async {
    final accessToken = _session.jwtToken;
    final refreshToken = _session.refreshToken;
    if (accessToken == null || accessToken.isEmpty || refreshToken == null || refreshToken.isEmpty) {
      return false;
    }
    try {
      final uri = AppConfig.instance.buildUri('api/Refresh/{token}');
      _logRequest('POST', uri, body: {'AccessToken': '<redacted>', 'RefreshToken': '<redacted>'});
      final resp = await http.post(
        uri,
        headers: _headers(),
        body: jsonEncode({'AccessToken': accessToken, 'RefreshToken': refreshToken}),
      );
      _logResponse(resp);
      if (resp.statusCode < 200 || resp.statusCode >= 300 || resp.body.isEmpty) return false;
      final decoded = jsonDecode(resp.body) as Map<String, dynamic>;
      final newJwt = (decoded['JwtToken'] ?? decoded['jwtToken'])?.toString();
      final newRefresh = (decoded['RefreshToken'] ?? decoded['refreshToken'])?.toString();
      if (newJwt == null || newJwt.isEmpty) return false;
      await _session.updateTokens(jwtToken: newJwt, refreshToken: newRefresh ?? refreshToken);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<Map<String, dynamic>> postRaw(String path, {Object? body}) async {
    final uri = AppConfig.instance.buildUri(path);
    _logRequest('POST', uri, body: body);
    final resp = await http.post(uri, headers: _headers(), body: jsonEncode(body ?? {}));
    _logResponse(resp);
    final decoded = resp.body.isEmpty ? <String, dynamic>{} : jsonDecode(resp.body);
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      final msg = (decoded is Map ? decoded['Message'] ?? decoded['message'] : null)
              ?.toString() ??
          'Login failed';
      throw ApiException(msg, statusCode: resp.statusCode);
    }
    return decoded as Map<String, dynamic>;
  }

  Future<dynamic> getWithToken(String path, {Map<String, dynamic>? query, required String bearerToken}) async {
    final uri = AppConfig.instance.buildUri(path, query);
    _logRequest('GET', uri);
    final resp = await http.get(uri, headers: _headersWithToken(bearerToken));
    return _unwrap(resp);
  }

  Future<dynamic> postWithToken(String path, {Object? body, Map<String, dynamic>? query, required String bearerToken}) async {
    final uri = AppConfig.instance.buildUri(path, query);
    _logRequest('POST', uri, body: body);
    final resp = await http.post(uri, headers: _headersWithToken(bearerToken), body: jsonEncode(body ?? {}));
    return _unwrap(resp);
  }

  Future<({List<int> bytes, String contentType})> getBytes(String path, {Map<String, dynamic>? query}) async {
    final uri = AppConfig.instance.buildUri(path, query);
    final resp = await _withAuthRetry(() {
      _logRequest('GET (bytes)', uri);
      return http.get(uri, headers: {..._headers(json: false), 'Accept': '*/*'});
    });
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      _unwrapResult(resp);
      throw ApiException('Download failed', statusCode: resp.statusCode);
    }
    return (bytes: resp.bodyBytes, contentType: resp.headers['content-type'] ?? 'application/octet-stream');
  }

  Future<dynamic> uploadFile(
    String path, {
    required String fieldName,
    required String fileName,
    required List<int> bytes,
    Map<String, String>? fields,
  }) async {
    final uri = AppConfig.instance.buildUri(path);
    final resp = await _withAuthRetry(() async {
      _logRequest('POST (multipart)', uri, body: fields);
      final request = http.MultipartRequest('POST', uri);
      request.headers.addAll(_headers(json: false));
      if (fields != null) request.fields.addAll(fields);
      request.files.add(http.MultipartFile.fromBytes(fieldName, bytes, filename: fileName));
      final streamed = await request.send();
      return http.Response.fromStream(streamed);
    });
    return _unwrap(resp);
  }
}

class ApiResult {
  const ApiResult(this.message, this.data);
  final String? message;
  final dynamic data;
}
