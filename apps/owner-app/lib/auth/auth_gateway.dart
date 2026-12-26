// Magic-link auth (TASK-MOB-002): the gateway isolates the owned auth API so
// the controller/screens/tests never depend on a transport SDK.
import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;

bool _isLoopbackHost(String host) {
  final normalized = host.toLowerCase();
  return normalized == 'localhost' || normalized == '127.0.0.1' || normalized == '::1';
}

/// Events the controller reacts to.
sealed class AuthEvent {}

class AuthSignedIn extends AuthEvent {
  AuthSignedIn(this.userId);
  final String userId;
}

class AuthSignedOut extends AuthEvent {}

abstract class AuthGateway {
  /// Restores any persisted session at startup.
  Future<void> restoreSession();

  bool get hasSession;

  /// Sends the magic link; [redirectTo] is the app link that reopens the app.
  Future<void> sendMagicLink(String email, {required String redirectTo});

  Future<void> signOut();

  Stream<AuthEvent> get authStateChanges;
}

/// Backend-owned auth gateway. The API contract is `POST /auth/magic-link`
/// for production and returns a session payload for local smoke runs.
class RustAuthGateway implements AuthGateway {
  RustAuthGateway({required String baseUrl, required this.onToken, http.Client? client})
    : _baseUrl = baseUrl.replaceFirst(RegExp(r'/$'), ''),
      _client = client ?? http.Client();

  final String _baseUrl;
  final void Function(String token, String userId) onToken;
  final http.Client _client;
  final _events = StreamController<AuthEvent>.broadcast();
  static const _localDevAuth = bool.fromEnvironment('LOKALAKU_DEV_AUTH', defaultValue: false);
  String? _token;
  String? _userId;

  /// Local development runs (including release wasm web builds served from
  /// localhost) bypass the email magic link for the seeded dev login.
  bool get _useLocalDevAuth {
    if (_localDevAuth) return true;
    if (kIsWeb && _isLoopbackHost(Uri.base.host)) return true;
    final baseHost = Uri.tryParse(_baseUrl)?.host ?? '';
    return _isLoopbackHost(baseHost);
  }

  @override
  Future<void> restoreSession() async {}

  @override
  bool get hasSession => _token != null;

  @override
  Future<void> sendMagicLink(String email, {required String redirectTo}) async {
    final path = _useLocalDevAuth ? 'auth/dev-login' : 'auth/magic-link';
    final response = await _client.post(
      Uri.parse('$_baseUrl/$path'),
      headers: const {'accept': 'application/json', 'content-type': 'application/json'},
      body: jsonEncode({'email': email, 'redirect_to': redirectTo}),
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StateError('Rust local login failed: ${response.statusCode} ${response.body}');
    }
    final payload = Map<String, dynamic>.from(jsonDecode(response.body) as Map);
    _token = payload['token'] as String?;
    _userId = (payload['user'] as Map?)?['id'] as String?;
    if (_token != null && _userId != null) {
      onToken(_token!, _userId!);
      _events.add(AuthSignedIn(_userId!));
    }
  }

  @override
  Future<void> signOut() async {
    final token = _token;
    _token = null;
    final userId = _userId;
    _userId = null;
    _events.add(AuthSignedOut());
    if (userId != null && token != null) {
      // The client intentionally does not block sign-out on a best-effort
      // remote revoke; the local session is cleared first.
      await _client.post(
        Uri.parse('$_baseUrl/auth/logout'),
        headers: {'authorization': 'Bearer $token'},
      );
    }
  }

  @override
  Stream<AuthEvent> get authStateChanges => _events.stream;
}
