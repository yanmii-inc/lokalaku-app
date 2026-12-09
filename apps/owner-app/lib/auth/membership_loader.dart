// Membership bootstrap (TASK-MOB-002 AC2): after sign-in, load the active
// memberships; the first one is active for M001 (team = owner). An empty
// list routes the user to business setup.
class BusinessMembership {
  const BusinessMembership({required this.businessId, required this.role});
  final String businessId;
  final String role;
}

/// The first membership is active in M001; M002 adds switching.
typedef ActiveMembership = BusinessMembership;

sealed class MembershipUi {
  const MembershipUi();
}

class MembershipsLoading extends MembershipUi {
  const MembershipsLoading();
}

/// No membership (or the load failed): the user lands on business setup,
/// the safe default that never dead-ends.
class MembershipsNone extends MembershipUi {
  const MembershipsNone();
}

class MembershipsReady extends MembershipUi {
  const MembershipsReady(this.items);
  final List<BusinessMembership> items;

  /// First membership is active in M001 (team = owner).
  BusinessMembership get active => items.first;
}

/// Loads the caller's active memberships (interface for tests/fakes).
typedef MembershipLoader = Future<List<BusinessMembership>> Function(
    String userId);
