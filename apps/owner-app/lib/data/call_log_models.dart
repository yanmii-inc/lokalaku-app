// Call-log domain models for the Counterline Calls screen (TASK-MOB-051).
// Rows map defensively from the `calls` table (`requested_at`, `answered_at`,
// `ended_at`, `outcome`) joined with the visitor row, and demo fixtures reuse
// the same shape.
import 'package:flutter/foundation.dart';

enum CallDirection { incoming, outgoing }

enum CallAvatarTone { flat, orange, pink, pine }

enum CallHistoryKind { missedIncoming, incoming, outgoing, chat }

DateTime? _ts(Object? v) => v == null ? null : DateTime.parse(v as String).toUtc();

Map<String, dynamic> _strMap(Object? v) =>
    v == null ? const {} : Map<String, dynamic>.from(v as Map);

/// One event in the selected call's history card: the call itself plus any
/// linked chat follow-up. Times are display-local wall-clock values.
class CallHistoryEvent {
  const CallHistoryEvent({required this.id, required this.kind, required this.at, this.subtitle});

  final String id;
  final CallHistoryKind kind;
  final DateTime at;

  /// Optional secondary line; chat follow-ups carry their content here.
  final String? subtitle;
}

/// One row in the calls log. [startedAt] is the ring/start wall-clock time used
/// by the UI (production mapping converts UTC timestamps to local time).
class CallLogEntry {
  const CallLogEntry({
    required this.id,
    required this.visitorId,
    required this.name,
    required this.direction,
    required this.missed,
    required this.verified,
    required this.startedAt,
    this.duration = Duration.zero,
    this.avatarTone = CallAvatarTone.pine,
    this.topic,
    this.distanceLabel,
    this.counterNoteTag,
    this.counterNote,
    this.history = const [],
  });

  final String id;
  final String? visitorId;
  final String name;
  final CallDirection direction;
  final bool missed;
  final bool verified;
  final DateTime startedAt;
  final Duration duration;

  /// Avatar tone; `flat` renders the verified/unverified badge without a
  /// filled avatar, matching the Figma list rows.
  final CallAvatarTone avatarTone;

  final String? topic;
  final String? distanceLabel;
  final String? counterNoteTag;
  final String? counterNote;
  final List<CallHistoryEvent> history;

  /// Default history when the row has no linked follow-up events.
  List<CallHistoryEvent> get effectiveHistory {
    if (history.isNotEmpty) return history;
    final kind = missed
        ? CallHistoryKind.missedIncoming
        : direction == CallDirection.incoming
        ? CallHistoryKind.incoming
        : CallHistoryKind.outgoing;
    return [CallHistoryEvent(id: '$id-history', kind: kind, at: startedAt)];
  }

  /// Maps a `calls` row joined with `visitor:visitors(id, name, contact)`.
  factory CallLogEntry.fromDbRow(Map<String, dynamic> row) {
    final visitor = _strMap(row['visitor']);
    final requested = _ts(row['requested_at']) ?? DateTime.now().toUtc();
    final answered = _ts(row['answered_at']);
    final ended = _ts(row['ended_at']);
    final outcome = (row['outcome'] as String?) ?? '';
    final missed =
        outcome == 'missed' ||
        outcome == 'declined' ||
        outcome == 'failed' ||
        outcome == 'cancelled' ||
        (outcome.isEmpty && answered == null && ended != null);
    final duration = answered != null && ended != null && ended.isAfter(answered)
        ? ended.difference(answered)
        : Duration.zero;
    final name = ((visitor['name'] ?? '') as String).trim();
    final contact = ((visitor['contact'] ?? '') as String).trim();
    final localStart = requested.toLocal();
    return CallLogEntry(
      id: row['id'] as String,
      visitorId: row['visitor_id'] as String?,
      name: name,
      direction: CallDirection.incoming,
      missed: missed,
      verified: contact.isNotEmpty,
      startedAt: localStart,
      duration: duration,
      avatarTone: _toneFor(name),
      topic: null,
      distanceLabel: null,
      history: [
        CallHistoryEvent(
          id: '${row['id']}-call',
          kind: missed ? CallHistoryKind.missedIncoming : CallHistoryKind.incoming,
          at: localStart,
        ),
      ],
    );
  }

  static CallAvatarTone _toneFor(String name) {
    const tones = [CallAvatarTone.pine, CallAvatarTone.orange, CallAvatarTone.pink];
    final key = name.trim().isEmpty ? 'visitor' : name.trim();
    final hash = key.codeUnits.fold<int>(0, (sum, c) => sum + c);
    return tones[hash % tones.length];
  }
}

@visibleForTesting
CallAvatarTone callAvatarToneForHash(String name) => CallLogEntry._toneFor(name);
