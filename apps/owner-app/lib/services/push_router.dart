// FCM data-message routing seam (TASK-MOB-013 AC3, PRD §6.8).
//
// The app has no firebase_messaging wiring yet (the token source is the
// OPS-004 stub in notification_repository.dart), so there is no live
// data-message listener to extend. This module is that future listener's
// routing table, kept pure: AppPush.fromData classifies a data payload and
// the realtime/UI layer reacts — a callback push invalidates the callback
// list (callbackPushBusProvider) the same way the postgres_changes channel
// invalidates the inbox. Chat pushes stay unrouted here on purpose: the
// inbox already gets them from the `business:{id}` realtime channel.
//
// Payload shapes (migration 53 push_queue rows): every callback push
// carries `callback_id`; the queued row's business/user context may ride
// along as `business_id`.
sealed class AppPush {
  const AppPush();

  /// Queue push types the app routes. Chat alerts (chat_realert,
  /// chat_escalation, daily_digest…) arrive through realtime instead, so
  /// they parse to null here.
  static const _callbackTypes = {
    'callback_new_message': CallbackPushKind.newMessage,
    'callback_realert': CallbackPushKind.realert,
    'callback_escalation': CallbackPushKind.escalation,
    // A teammate marked the callback handled (or opened the chat): the
    // local list must drop its alert state.
    'alert_dismiss': CallbackPushKind.alertDismiss,
  };

  static AppPush? fromData(Map<Object?, Object?> data) {
    final type = data['type'];
    final kind = _callbackTypes[type];
    if (kind == null) return null;
    final callbackId = data['callback_id'];
    if (callbackId is! String || callbackId.isEmpty) return null;
    final businessId = data['business_id'];
    return CallbackPush(
      kind: kind,
      callbackId: callbackId,
      businessId: businessId is String ? businessId : null,
    );
  }
}

enum CallbackPushKind { newMessage, realert, escalation, alertDismiss }

class CallbackPush extends AppPush {
  const CallbackPush({
    required this.kind,
    required this.callbackId,
    this.businessId,
  });

  final CallbackPushKind kind;
  final String callbackId;

  /// Null when the payload omits it: the push then refreshes every open
  /// callback list (single-business devices in practice).
  final String? businessId;

  @override
  bool operator ==(Object other) =>
      other is CallbackPush &&
      other.kind == kind &&
      other.callbackId == callbackId &&
      other.businessId == businessId;

  @override
  int get hashCode => Object.hash(kind, callbackId, businessId);
}
