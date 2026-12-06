import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../api/cookie_jar.dart';

/// How the app talks to the server.
enum AuthMethod {
  /// Email + password, kept as a session cookie. Primary.
  session,

  /// A pasted API token (`ot_…`). Secondary.
  token,

  /// No server: the replica is the whole app.
  local,
}

/// What the app remembers about a signed-in server between launches.
///
/// Lives in the platform keystore, never in shared preferences: it holds a
/// live session cookie or an API token.
class StoredAccount {
  StoredAccount({
    required this.serverUrl,
    required this.jar,
    required this.method,
    this.token,
    this.userId = '',
    this.userEmail = '',
    this.userName = '',
    this.userRole = '',
    this.dbName,
    this.accessClientId,
    this.accessClientSecret,
  });

  final String serverUrl;
  final CookieJar jar;
  final AuthMethod method;
  final String? token;
  final String userId;
  final String userEmail;
  final String userName;
  final String userRole;

  /// The local replica this account uses. Normally null (the user-id name), but
  /// an offline account can be detached to a fixed local file.
  final String? dbName;

  /// Cloudflare Access service token, when the server is behind Access.
  final String? accessClientId;
  final String? accessClientSecret;

  bool get isLocal => method == AuthMethod.local;

  String get displayName => userName.isNotEmpty ? userName : userEmail;

  StoredAccount copyWith({
    String? userId,
    String? userEmail,
    String? userName,
    String? userRole,
    String? dbName,
  }) => StoredAccount(
    serverUrl: serverUrl,
    jar: jar,
    method: method,
    token: token,
    userId: userId ?? this.userId,
    userEmail: userEmail ?? this.userEmail,
    userName: userName ?? this.userName,
    userRole: userRole ?? this.userRole,
    dbName: dbName ?? this.dbName,
    accessClientId: accessClientId,
    accessClientSecret: accessClientSecret,
  );
}

class SessionStore {
  SessionStore([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  static const _key = 'otda.account.v1';
  final FlutterSecureStorage _storage;

  Future<StoredAccount?> read() async {
    final raw = await _storage.read(key: _key);
    if (raw == null || raw.isEmpty) return null;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final method = switch (map['method']) {
        'token' => AuthMethod.token,
        'local' => AuthMethod.local,
        _ => AuthMethod.session,
      };
      return StoredAccount(
        serverUrl: map['serverUrl'] as String? ?? '',
        jar: CookieJar.fromJson(map['cookies'] as String?),
        method: method,
        token: map['token'] as String?,
        userId: map['userId'] as String? ?? '',
        userEmail: map['userEmail'] as String? ?? '',
        userName: map['userName'] as String? ?? '',
        userRole: map['userRole'] as String? ?? '',
        dbName: map['dbName'] as String?,
        accessClientId: map['accessClientId'] as String?,
        accessClientSecret: map['accessClientSecret'] as String?,
      );
    } on FormatException {
      return null; // an unreadable record is the same as signed out
    }
  }

  Future<void> write(StoredAccount account) => _storage.write(
    key: _key,
    value: jsonEncode({
      'serverUrl': account.serverUrl,
      'cookies': account.jar.toJson(),
      'method': account.method.name,
      'token': account.token,
      'userId': account.userId,
      'userEmail': account.userEmail,
      'userName': account.userName,
      'userRole': account.userRole,
      'dbName': account.dbName,
      'accessClientId': account.accessClientId,
      'accessClientSecret': account.accessClientSecret,
    }),
  );

  Future<void> clear() => _storage.delete(key: _key);
}
