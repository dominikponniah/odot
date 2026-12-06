// A server behind Cloudflare Access needs the service-token headers; without
// them Access redirects to its login page, which must read as its own error.
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:odot/src/api/api_client.dart';
import 'package:odot/src/api/api_exception.dart';
import 'package:odot/src/api/cookie_jar.dart';

ApiClient client(
  Future<http.Response> Function(http.Request) handler, {
  String? id,
  String? secret,
}) => ApiClient(
  baseUrl: Uri.parse('https://todo.example.com'),
  jar: CookieJar(),
  accessClientId: id,
  accessClientSecret: secret,
  httpClient: MockClient(handler),
);

void main() {
  test('service token headers are sent when both parts are set', () async {
    late http.Request seen;
    final c = client((r) async {
      seen = r;
      return http.Response('{}', 200);
    }, id: 'abc.access', secret: 's3cret');
    await c.get('/api/v1/me');
    expect(seen.headers['CF-Access-Client-Id'], 'abc.access');
    expect(seen.headers['CF-Access-Client-Secret'], 's3cret');
  });

  test('no headers without a token', () async {
    late http.Request seen;
    final c = client((r) async {
      seen = r;
      return http.Response('{}', 200);
    }, id: '', secret: '');
    await c.get('/api/v1/me');
    expect(seen.headers.containsKey('CF-Access-Client-Id'), isFalse);
  });

  test('a redirect to cloudflareaccess.com is access_required', () async {
    final c = client(
      (r) async => http.Response(
        '',
        302,
        headers: {'location': 'https://team.cloudflareaccess.com/cdn-cgi/access/login/x'},
      ),
    );
    expect(
      () => c.get('/api/v1/me'),
      throwsA(isA<ApiException>().having((e) => e.code, 'code', 'access_required')),
    );
  });
}
