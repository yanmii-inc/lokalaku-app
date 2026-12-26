// Login state machine (TASK-MOB-002 AC5): idle → sending → linkSent →
// authenticated (via the gateway's signed-in event, which fires when the
// deep link completes sign-in) or error. The machine is what widget tests
// exercise; transport details stay behind the gateway.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'auth_gateway.dart';

sealed class AuthUi {
  const AuthUi();
}

class AuthIdle extends AuthUi {
  const AuthIdle();
}

class AuthSending extends AuthUi {
  const AuthSending();
}

class AuthLinkSent extends AuthUi {
  const AuthLinkSent(this.email);
  final String email;
}

class Authenticated extends AuthUi {
  const Authenticated(this.userId);
  final String userId;
}

class AuthError extends AuthUi {
  const AuthError(this.message);
  final String message;
}

class AuthController extends StateNotifier<AuthUi> {
  AuthController({required AuthGateway gateway, required String redirectOrigin})
    : _gateway = gateway,
      _redirectOrigin = redirectOrigin,
      super(const AuthIdle()) {
    _subscription = gateway.authStateChanges.listen(_onEvent);
  }

  final AuthGateway _gateway;
  final String _redirectOrigin;
  StreamSubscription<AuthEvent>? _subscription;

  void _onEvent(AuthEvent event) {
    if (event is AuthSignedIn) state = Authenticated(event.userId);
    if (event is AuthSignedOut) state = const AuthIdle();
  }

  Future<void> sendMagicLink(String email) async {
    state = const AuthSending();
    try {
      await _gateway.sendMagicLink(email, redirectTo: '$_redirectOrigin/auth/callback');
      // The dev-login response signs in immediately via authStateChanges;
      // don't overwrite that Authenticated state with AuthLinkSent.
      if (state is AuthSending) state = AuthLinkSent(email);
    } catch (e) {
      state = AuthError(e.toString());
    }
  }

  /// Back to idle (e.g. "use another email").
  void reset() => state = const AuthIdle();

  /// signOut: the gateway's signed-out event drives the state back to idle.
  Future<void> signOut() => _gateway.signOut();

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
