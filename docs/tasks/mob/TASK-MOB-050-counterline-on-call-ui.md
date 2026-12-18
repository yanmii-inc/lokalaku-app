---
id: TASK-MOB-050
title: "Implement Counterline full-screen On-Call UI"
milestone: M003
prd_ref: "REQ-MOB-021"
app: owner-app
status: done
priority: high
complexity: M
github_issue: null
dependencies:
  - TASK-MOB-044
  - TASK-MOB-021
assigned_to: null
---

# TASK-MOB-050: Implement Counterline full-screen On-Call UI

> **Milestone:** M003 — Live Voice Calls (Behind Feature Flag + Device Gate)  
> **PRD Reference:** [REQ-MOB-021](../../PRD.md)  
> **Design Doc:** [on_call_full_screen_mobile](../../design/demo-ui/mockup/on_call_full_screen_mobile/code.html)

---

## Objective

Implement the full-screen Counterline On-Call experience in `apps/owner-app/` matching `on_call_full_screen_mobile` for incoming and active live voice calls.

---

## Context

Live voice calls are scoped to M003 (`TASK-MOB-021`, behind feature flag and device gate). The `on_call_full_screen_mobile` mockup defines the Counterline visual treatment for an active/incoming call: full-bleed warm surface, visitor avatar with verified badge, Fraunces visitor heading, `Source Code Pro` tabular call timer (`02:14`), audio controls (mute, speaker, open chat), and full-pill `Accept Call` / `End Call` buttons.

> **Dependency note:** `TASK-MOB-021` is not implemented yet. This task ships the On-Call UI, a local UI-side call-state controller (`VoiceCallController`) as the contract for that work, and the gate widgets (`VoiceCallGate` / `voiceCallsEnabledProvider`). Production wiring to real call-state/WebRTC actions and gated production entry points are still pending `TASK-MOB-021`. The only current entry point is the opt-in demo preview (`More` tab → On-Call demo).

---

## Acceptance Criteria

- [ ] AC1: Full-screen On-Call UI renders visitor avatar, verified/unverified badge, Fraunces visitor name, and `Source Code Pro` tabular call duration/status (`02:14`).
- [ ] AC2 (UI layer): Call controls (mute, speaker, switch to chat, full-pill `Accept Call` / `End Call`) wire to the local `VoiceCallController` contract and support demo-mode preview.
- [ ] AC2 (production remainder — blocked on `TASK-MOB-021`): Wire call controls to real `TASK-MOB-021` call-state/WebRTC actions and add gated production entry points behind `VoiceCallGate` / `voiceCallsEnabledProvider`.
- [ ] AC3: Motion respects `MediaQuery.disableAnimations` (`prefers-reduced-motion`) and meets touch-target and contrast requirements in both light and dark themes.
- [ ] AC4: Widget tests verify incoming-call, active-call (timer/mute/end), and call-failed/ended error states.

---

## Technical Notes

- Follow patterns in: `docs/design/demo-ui/mockup/on_call_full_screen_mobile/code.html` and `counterline_design_system.md`.
- Do NOT: expose M003 voice-call entry points when the voice-call feature flag or device gate is disabled.
- Related files: `apps/owner-app/lib/screens/`, `apps/owner-app/lib/design_system/`, `apps/owner-app/test/`.
- Run after completing: `cd apps/owner-app && flutter test` and `cd apps/owner-app && flutter analyze`.

---

## Out of Scope

- Not responsible for: WebRTC signaling, lock-screen Telecom/ConnectionService plumbing, or multi-ring backend claim (`TASK-MOB-021`).
- Deferred to `TASK-MOB-021`: production call wiring, the runtime device-gate check (`voiceCallDeviceGateProvider` is false by default), and all gated production entry points. No production screen opens `OnCallScreen` without that work.

---

## Definition of Done

- [ ] Code written and self-reviewed
- [ ] Tests added or updated — happy path + at least one error path
- [ ] Test command passes (see docs/PROJECT-MAP.md for the affected area)
- [ ] Lint/format command passes
- [ ] `TASK-INDEX.md` status updated to `done`
- [ ] GitHub issue closed _(if one was created)_
