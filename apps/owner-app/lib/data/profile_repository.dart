// Profile persistence (TASK-MOB-003 AC1): PostgREST under RLS — the
// server enforces owner-only writes (businesses_update policy). The
// interface keeps screens and tests free of supabase_flutter.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../demo/demo_mode.dart';
import '../demo/demo_repositories.dart';
import 'profile_models.dart';

abstract class ProfileRepository {
  Future<BusinessProfile> load(String businessId);

  /// Persist the structured fields + the settings_json.profile namespace.
  Future<void> save(String businessId, BusinessProfile profile);

  /// create_business RPC (migration 44): draft business + owner membership,
  /// slug generated server-side. Returns the new business id.
  Future<String> createBusiness(String name);
}

class SupabaseProfileRepository implements ProfileRepository {
  SupabaseProfileRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<BusinessProfile> load(String businessId) async {
    final row = await _client.from('businesses').select().eq('id', businessId).single();
    return BusinessProfile.fromDbRow(Map<String, dynamic>.from(row as Map));
  }

  @override
  Future<void> save(String businessId, BusinessProfile profile) async {
    // Read-modify-write on settings_json so sibling namespaces (push)
    // survive; last write wins is acceptable for the single-editor MVP.
    final row = await _client
        .from('businesses')
        .select('settings_json')
        .eq('id', businessId)
        .single();
    final currentSettings = Map<String, dynamic>.from((row['settings_json'] ?? const {}) as Map);
    await _client
        .from('businesses')
        .update(profile.toDbPatch(currentSettings))
        .eq('id', businessId);
  }

  @override
  Future<String> createBusiness(String name) async {
    final row = await _client.rpc('create_business', params: {'p_name': name});
    return (row as Map)['id'] as String;
  }
}

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  final demo = ref.watch(demoSessionProvider);
  if (demo != null) return DemoProfileRepository(demo.store);
  return SupabaseProfileRepository(Supabase.instance.client);
});

final profileProvider = FutureProvider.autoDispose.family<BusinessProfile, String>((
  ref,
  businessId,
) {
  return ref.watch(profileRepositoryProvider).load(businessId);
});
