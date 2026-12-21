// Profile persistence (TASK-MOB-003 AC1): the owned Rust API enforces tenant
// server enforces owner-only writes (businesses_update policy). The
// interface keeps screens and tests free of transport details.
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../demo/demo_mode.dart';
import '../demo/demo_repositories.dart';
import '../providers/config_provider.dart';
import '../services/rust_api_client.dart';
import 'profile_models.dart';

abstract class ProfileRepository {
  Future<BusinessProfile> load(String businessId);

  /// Persist the structured fields + the settings_json.profile namespace.
  Future<void> save(String businessId, BusinessProfile profile);

  /// create_business RPC (migration 44): draft business + owner membership,
  /// slug generated server-side. Returns the new business id.
  Future<String> createBusiness(String name);
}

class RustProfileRepository implements ProfileRepository {
  RustProfileRepository(this._api);

  final RustApiClient _api;

  @override
  Future<BusinessProfile> load(String businessId) async {
    final data = await _api.get('/businesses/$businessId');
    return BusinessProfile.fromDbRow(_asDbRow(data));
  }

  @override
  Future<void> save(String businessId, BusinessProfile profile) async {
    final patch = profile.toDbPatch(const {});
    // The Rust contract accepts structured JSON, while the legacy row shape
    // model serializes hours_json for a text/json column.
    patch['hours_json'] = jsonDecode(patch['hours_json'] as String);
    await _api.patch('/businesses/$businessId', body: patch);
  }

  @override
  Future<String> createBusiness(String name) async {
    final response = await _api.post('/businesses', body: {'name': name});
    return (response['business_id'] ?? response['id']) as String;
  }

  Map<String, dynamic> _asDbRow(Map<String, dynamic> value) => {
    ...value,
    'hours_json': {'days': value['hours'] ?? const [], 'holiday_note': value['holiday_note'] ?? ''},
    'settings_json': {
      'profile': {
        'services': value['services'] ?? const [],
        'contact': value['contact'] ?? const {},
        'autoreply_text': value['autoreply_text'] ?? '',
        'expected_reply_minutes': value['expected_reply_minutes'] ?? 60,
        'email': value['email'] ?? '',
        'instagram': value['instagram'] ?? '',
        'x_threads': value['x_threads'] ?? '',
        'website_url': value['website_url'] ?? '',
      },
      'chat': {
        'whatsapp_enabled': value['whatsapp_enabled'] ?? false,
        'tel_enabled': value['tel_enabled'] ?? false,
      },
    },
  };
}

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  final demo = ref.watch(demoSessionProvider);
  if (demo != null) return DemoProfileRepository(demo.store);
  final rust = ref.watch(rustApiClientProvider);
  if (rust != null) return RustProfileRepository(rust);
  return const UnavailableProfileRepository();
});

class UnavailableProfileRepository implements ProfileRepository {
  const UnavailableProfileRepository();

  @override
  Future<BusinessProfile> load(String businessId) => throw StateError('Profile API is unavailable');

  @override
  Future<void> save(String businessId, BusinessProfile profile) =>
      throw StateError('Profile API is unavailable');

  @override
  Future<String> createBusiness(String name) => throw StateError('Profile API is unavailable');
}

final profileProvider = FutureProvider.autoDispose.family<BusinessProfile, String>((
  ref,
  businessId,
) {
  return ref.watch(profileRepositoryProvider).load(businessId);
});
