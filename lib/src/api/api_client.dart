import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'api_exception.dart';
import 'cookie_jar.dart';

/// One OpenTodo server plus the credential used to talk to it.
///
/// Two credentials, per the chosen auth design: a session cookie (primary, what
/// a person signs in with) and a bearer token (secondary, for scripts and for
/// servers where SSO has closed password sign-in).
///
/// Cookie-authenticated writes must carry a JSON body and no `Origin` header;
/// a native client satisfies both by default, and this class always sets the
/// content type so the rule holds on every write.
/// A deliberately unusable transport for a local-only account. It makes an
/// accidental request fail loudly instead of trying 127.0.0.1 by convention.
class NoServerClient extends ApiClient {
  NoServerClient()
    : super(baseUrl: Uri.parse('http://127.0.0.1:1'), jar: CookieJar());

  Never _noServer() =>
      throw const ApiException(0, 'local_only', 'this account has no server');

  @override
  Future<dynamic> send(
    String method,
    String path, {
    Object? body,
    Map<String, dynamic>? query,
    String? idempotencyKey,
    Map<String, String> extraHeaders = const {},
    Duration? timeout,
  }) async => _noServer();

  @override
  Future<Uint8List> getBytes(String path, {Duration? timeout}) async =>
      _noServer();

  @override
  Future<dynamic> putBytes(
    String path,
    Uint8List bytes, {
    String contentType = 'application/octet-stream',
    Duration? timeout,
  }) async => _noServer();

  @override
  Future<http.StreamedResponse> openStream(
    String path, {
    Map<String, dynamic>? query,
  }) async => _noServer();
}

class ApiClient {
  ApiClient({
    required Uri baseUrl,
    required this.jar,
    this.token,
    this.accessClientId,
    this.accessClientSecret,
    http.Client? httpClient,
  }) : baseUrl = _normaliseBase(baseUrl),
       _http = httpClient ?? http.Client();

  static Uri _normaliseBase(Uri uri) {
    // A reverse proxy at https://host/todo must keep its sub-path when the API
    // path is resolved; `resolve('api/v1')` would otherwise replace `todo`.
    if (uri.path.isEmpty || uri.path.endsWith('/')) return uri;
    return uri.replace(path: '${uri.path}/');
  }

  final Uri baseUrl;
  final CookieJar jar;
  String? token;

  /// Cloudflare Access service token (`CF-Access-Client-Id` / `-Secret`), for
  /// servers that sit behind Access. Without it Access answers with a redirect
  /// to its own login page, which a native client cannot complete.
  final String? accessClientId;
  final String? accessClientSecret;
  final http.Client _http;

  static const _timeout = Duration(seconds: 30);

  bool get hasSession => !jar.isEmpty;

  Map<String, String> _headers({bool json = false}) {
    final h = <String, String>{'Accept': 'application/json'};
    if (json) h['Content-Type'] = 'application/json';
    final cookie = jar.header;
    if (cookie != null) h['Cookie'] = cookie;
    if (token != null && token!.isNotEmpty)
      h['Authorization'] = 'Bearer $token';
    final id = accessClientId, secret = accessClientSecret;
    if (id != null && id.isNotEmpty && secret != null && secret.isNotEmpty) {
      h['CF-Access-Client-Id'] = id;
      h['CF-Access-Client-Secret'] = secret;
    }
    return h;
  }

  Uri _uri(String path, [Map<String, dynamic>? query]) {
    final clean = path.startsWith('/') ? path.substring(1) : path;
    final uri = baseUrl.resolve(clean);
    if (query == null || query.isEmpty) return uri;
    return uri.replace(
      queryParameters: {
        ...uri.queryParameters,
        for (final e in query.entries)
          if (e.value != null) e.key: e.value.toString(),
      },
    );
  }

  Future<dynamic> get(String path, {Map<String, dynamic>? query}) =>
      send('GET', path, query: query);

  Future<dynamic> post(
    String path, {
    Object? body,
    Map<String, dynamic>? query,
    String? idempotencyKey,
    Duration? timeout,
  }) => send(
    'POST',
    path,
    body: body,
    query: query,
    idempotencyKey: idempotencyKey,
    timeout: timeout,
  );

  Future<dynamic> patch(String path, {Object? body}) =>
      send('PATCH', path, body: body);

  Future<dynamic> put(String path, {Object? body}) =>
      send('PUT', path, body: body);

  Future<dynamic> delete(String path, {Duration? timeout}) =>
      send('DELETE', path, timeout: timeout);

  Future<dynamic> send(
    String method,
    String path, {
    Object? body,
    Map<String, dynamic>? query,
    String? idempotencyKey,
    Map<String, String> extraHeaders = const {},
    Duration? timeout,
  }) async {
    // A cookie write with no `Origin` and no `Sec-Fetch-Site` is only accepted by
    // the server when it declares a JSON body; a bodiless DELETE or POST is
    // refused with 403 `bad_origin`. A native client has neither header, so every
    // write carries a body — `{}` when the route takes none.
    final isWrite = const {'POST', 'PUT', 'PATCH', 'DELETE'}.contains(method);
    final payload = body ?? (isWrite ? const <String, Object?>{} : null);

    final request = http.Request(method, _uri(path, query))
      ..headers.addAll({
        ..._headers(json: payload != null),
        if (idempotencyKey != null && idempotencyKey.isNotEmpty)
          'Idempotency-Key': idempotencyKey,
        ...extraHeaders,
      })
      // A redirect could carry the credential to another host.
      ..followRedirects = false;
    if (payload != null) request.body = jsonEncode(payload);

    final response = await _execute(request, timeout: timeout);
    if (response.statusCode >= 400) {
      throw ApiException.fromBody(response.statusCode, response.body);
    }
    if (response.statusCode == 204 || response.body.isEmpty) return null;
    try {
      return jsonDecode(response.body);
    } on FormatException {
      throw ApiException(
        response.statusCode,
        'not_json',
        'the server answered with something that is not JSON',
      );
    }
  }

  /// A response body that is not JSON, such as a profile picture.
  Future<Uint8List> getBytes(String path, {Duration? timeout}) async {
    final request = http.Request('GET', _uri(path))
      ..headers.addAll(_headers(json: false))
      ..followRedirects = false;

    final response = await _execute(request, timeout: timeout);
    if (response.statusCode >= 400) {
      throw ApiException.fromBody(response.statusCode, response.body);
    }
    return response.bodyBytes;
  }

  /// Sends raw bytes (an attachment's content) and reads a JSON answer or none.
  Future<dynamic> putBytes(
    String path,
    Uint8List bytes, {
    String contentType = 'application/octet-stream',
    Duration? timeout,
  }) async {
    final request = http.Request('PUT', _uri(path))
      ..headers.addAll({..._headers(), 'Content-Type': contentType})
      ..followRedirects = false
      ..bodyBytes = bytes;
    final response = await _execute(
      request,
      timeout: timeout ?? const Duration(minutes: 2),
    );
    if (response.statusCode >= 400) {
      throw ApiException.fromBody(response.statusCode, response.body);
    }
    if (response.statusCode == 204 || response.body.isEmpty) return null;
    try {
      return jsonDecode(response.body);
    } on FormatException {
      return null;
    }
  }

  /// One timeout/redirect/cookie policy for every request shape.
  Future<http.Response> _execute(
    http.Request request, {
    Duration? timeout,
  }) async {
    final http.Response response;
    try {
      final streamed = await _http.send(request).timeout(timeout ?? _timeout);
      // Headers arriving is not an answer: a stalled body used to hold sync
      // forever. The same deadline covers both halves of the round trip.
      response = await http.Response.fromStream(streamed)
          .timeout(timeout ?? _timeout);
    } on TimeoutException {
      throw const ApiException(
        0,
        'timeout',
        'the server did not answer in time',
      );
    } on http.ClientException catch (e) {
      throw ApiException(0, 'network', e.message);
    }
    jar.absorb(response.headers['set-cookie']);
    if (response.statusCode >= 300 && response.statusCode < 400) {
      final location = response.headers['location'] ?? '?';
      throw ApiException(
        response.statusCode,
        // Cloudflare Access redirects unauthenticated clients to its login.
        location.contains('cloudflareaccess.com') ? 'access_required' : 'redirect',
        'unexpected redirect to $location',
      );
    }
    return response;
  }

  /// Opens a server-sent event stream (the sync wake-up channel).
  Future<http.StreamedResponse> openStream(
    String path, {
    Map<String, dynamic>? query,
  }) async {
    final request = http.Request('GET', _uri(path, query))
      ..headers.addAll({..._headers(), 'Accept': 'text/event-stream'})
      ..followRedirects = false;
    return _http.send(request).timeout(_timeout);
  }

  void close() => _http.close();
}
