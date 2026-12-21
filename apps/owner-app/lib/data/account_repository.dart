// Account settings data layer: personal staff profile, session and
// self-deletion through the owned API.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../demo/demo_mode.dart';
import '../demo/demo_repositories.dart';
import '../providers/config_provider.dart';
import '../services/http_api_client.dart';
import '../services/rust_api_client.dart';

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

class RustAccountRepository implements AccountRepository {
  RustAccountRepository(this._api);

  final RustApiClient _api;

  @override
  Future<AccountProfile> load() async {
    final row = await _api.get('/account');
    return AccountProfile(
      displayName: (row['display_name'] ?? '').toString().trim(),
      email: (row['email'] ?? '').toString().trim(),
      phone: (row['phone'] ?? '').toString().trim(),
    );
  }

  @override
  Future<void> save({required String displayName, required String phone}) async {
    await _api.patch('/account', body: {'display_name': displayName.trim(), 'phone': phone.trim()});
  }

  @override
  Future<void> deleteAccount() async {
    try {
      await _api.delete('/account');
    } on ApiException catch (error) {
      if (error.statusCode == 409 && error.message.contains('last_owner_must_delete_business')) {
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
  final api = ref.watch(rustApiClientProvider);
  return api == null ? const UnavailableAccountRepository() : RustAccountRepository(api);
});

final accountProfileProvider = FutureProvider.autoDispose<AccountProfile>((ref) {
  return ref.watch(accountRepositoryProvider).load();
});
