// Magic-link auth (TASK-MOB-002): the gateway isolates supabase_flutter so
// the controller/screens/tests never touch the SDK. Sessions persist and
// refresh inside supabase_flutter; the gateway only starts the flow and
// exposes the state-change stream.
import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

/// Events the controller reacts to.
sealed class AuthEvent {}

class AuthSignedIn extends AuthEvent {
  AuthSignedIn(this.userId);
  final String userId;
}

class AuthSignedOut extends AuthEvent {}

abstract class AuthGateway {
  /// Restores any persisted session at startup (kill + relaunch). A no-op
  /// for gateways that auto-restore during Supabase.initialize.
  Future<void> restoreSession();

  bool get hasSession;

  /// Sends the magic link; [redirectTo] is the https app link that reopens
  /// the app (must be in Supabase's redirect allow-list).
  Future<void> sendMagicLink(String email, {required String redirectTo});

  Future<void> signOut();

  Stream<AuthEvent> get authStateChanges;
}

class SupabaseAuthGateway implements AuthGateway {
  SupabaseAuthGateway(this._client);

  final SupabaseClient _client;

  @override
  Future<void> restoreSession() async {}

  @override
  bool get hasSession => _client.auth.currentSession != null;

  @override
  Future<void> sendMagicLink(String email, {required String redirectTo}) =>
      _client.auth.signInWithOtp(
        email: email,
        shouldCreateUser: true,
        emailRedirectTo: redirectTo,
      );

  @override
  Future<void> signOut() => _client.auth.signOut();

  @override
  Stream<AuthEvent> get authStateChanges =>
      _client.auth.onAuthStateChange.map((event) {
        switch (event.event) {
          case AuthChangeEvent.signedIn:
            return AuthSignedIn(event.session!.user.id);
          case AuthChangeEvent.signedOut:
            return AuthSignedOut();
          default:
            return null;
        }
      }).where((e) => e != null).cast<AuthEvent>();
}
