// Account settings data layer: personal staff profile, session and
// self-deletion. The schema only stores display_name + locale on `profiles`;
// email comes from auth.users and the optional phone number lives in the
// caller's auth user metadata so no private schema change is required.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../bootstrap.dart';
import '../demo/demo_mode.dart';
import '../demo/demo_repositories.dart';

class AccountProfile {
  const AccountProfile({this.displayName = '', this.email = '', this.phone = ''});

  final String displayName;
  final String email;
  final String phone;

  AccountProfile copyWith({String? displayName, String? email, String? phone}) => AccountProfile(
    displayName: displayName ?? this.displayName,
    email: email ?? this.email,
    phone: phone ?? this.phone,
  );
}

/// Raised when delete-account refuses because the caller is the sole active
/// owner of a business (HTTP 409, error `last_owner_must_delete_business`).
class LastOwnerMustDeleteBusinessException implements Exception {
  const LastOwnerMustDeleteBusinessException();

  @override
  String toString() => 'LastOwnerMustDeleteBusinessException';
}

abstract class AccountRepository {
  Future<AccountProfile> load();

  Future<void> save({required String displayName, required String phone});

  /// Permanently deletes the caller's personal account. Throws
  /// [LastOwnerMustDeleteBusinessException] when the server refuses a sole
  /// active owner.
  Future<void> deleteAccount();
}

class UnavailableAccountRepository implements AccountRepository {
  const UnavailableAccountRepository();

  @override
  Future<AccountProfile> load() async => const AccountProfile();

  @override
  Future<void> save({required String displayName, required String phone}) async {}

  @override
  Future<void> deleteAccount() async =>
      throw StateError('Account deletion is unavailable without backend config');
}

class SupabaseAccountRepository implements AccountRepository {
  SupabaseAccountRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<AccountProfile> load() async {
    final user = _client.auth.currentUser;
    if (user == null) return const AccountProfile();
    final row = await _client
        .from('profiles')
        .select('display_name')
        .eq('id', user.id)
        .maybeSingle();
    final meta = user.userMetadata;
    return AccountProfile(
      displayName: ((row?['display_name'] ?? '') as String).trim(),
      email: (user.email ?? '').trim(),
      phone: (meta?['phone'] ?? '').toString().trim(),
    );
  }

  @override
  Future<void> save({required String displayName, required String phone}) async {
    final user = _client.auth.currentUser;
    if (user == null) throw StateError('save account while signed out');
    final trimmedName = displayName.trim();
    await _client.from('profiles').update({'display_name': trimmedName}).eq('id', user.id);
    final currentMeta = Map<String, dynamic>.from(user.userMetadata ?? const {});
    await _client.auth.updateUser(UserAttributes(data: {...currentMeta, 'phone': phone.trim()}));
  }

  @override
  Future<void> deleteAccount() async {
    try {
      await _client.functions.invoke('delete-account', body: const <String, dynamic>{});
    } on FunctionException catch (error) {
      if (error.status == 409 &&
          error.details is Map &&
          (error.details as Map)['error'] == 'last_owner_must_delete_business') {
        throw const LastOwnerMustDeleteBusinessException();
      }
      rethrow;
    }
  }
}

final accountRepositoryProvider = Provider<AccountRepository>((ref) {
  final demo = ref.watch(demoSessionProvider);
  if (demo != null) {
    return DemoAccountRepository(demo.store, userId: demo.userId, role: demo.role.name);
  }
  if (!supabaseReady) return const UnavailableAccountRepository();
  return SupabaseAccountRepository(Supabase.instance.client);
});

final accountProfileProvider = FutureProvider.autoDispose<AccountProfile>((ref) {
  return ref.watch(accountRepositoryProvider).load();
});
