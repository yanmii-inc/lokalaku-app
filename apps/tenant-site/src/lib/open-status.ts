/**
 * "Buka sekarang / Tutup" — computed client-side from structured hours in the
 * business's timezone (PRD §8.3; decision D-13). No server round-trip.
 */
import type { OpeningHour } from '../data/business.ts';

/** Current wall-clock time in the business timezone, as {day, minutes}. */
export function nowInZone(tz: string, at = new Date()): { day: number; minutes: number } {
  const fmt = new Intl.DateTimeFormat('en-GB', {
    timeZone: tz,
    weekday: 'short',
    hour: '2-digit',
    minute: '2-digit',
    hour12: false,
  });
  const parts = Object.fromEntries(fmt.formatToParts(at).map((p) => [p.type, p.value]));
  const days = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
  const day = days.indexOf(parts.weekday ?? 'Sun');
  const minutes = Number(parts.hour) * 60 + Number(parts.minute);
  return { day, minutes };
}

function toMinutes(hhmm: string): number {
  const [h, m] = hhmm.split(':').map(Number);
  return h * 60 + (m ?? 0);
}

export interface OpenStatus {
  open: boolean;
  label: string; // "Buka sekarang" | "Tutup"
  detail?: string; // e.g. "Buka 08.00" | holiday note
}

/**
 * Pure and injectable (`at`) so tests cover midnight crossings, holiday notes,
 * and timezone correctness without mocking the clock globally.
 */
export function computeOpenStatus(
  hours: OpeningHour[],
  timezone: string,
  holidayNote?: string,
  at = new Date(),
): OpenStatus {
  if (holidayNote) return { open: false, label: 'Tutup', detail: holidayNote };
  const { day, minutes } = nowInZone(timezone, at);
  const today = hours.find((h) => h.day === day);
  if (today) {
    const open = toMinutes(today.open);
    const close = toMinutes(today.close);
    if (minutes >= open && minutes < close) {
      return { open: true, label: 'Buka sekarang', detail: `Sampai ${today.close.replace(':', '.')}` };
    }
    if (minutes < open) {
      return { open: false, label: 'Tutup', detail: `Buka ${today.open.replace(':', '.')}` };
    }
  }
  // closed now — find next opening day (within 7 days)
  for (let i = 1; i <= 7; i++) {
    const d = (day + i) % 7;
    const next = hours.find((h) => h.day === d);
    if (next) {
      const when = i === 1 ? 'besok' : 'hari berikutnya';
      return { open: false, label: 'Tutup', detail: `Buka ${when} ${next.open.replace(':', '.')}` };
    }
  }
  return { open: false, label: 'Tutup' };
}
