import { describe, expect, it } from 'vitest';
import { computeOpenStatus, nowInZone } from '../src/lib/open-status.ts';
import type { OpeningHour } from '../src/data/business.ts';

const hours: OpeningHour[] = [
  { day: 1, open: '08:00', close: '17:00' }, // Mon
  { day: 2, open: '08:00', close: '17:00' },
  { day: 3, open: '08:00', close: '17:00' },
  { day: 4, open: '08:00', close: '17:00' },
  { day: 5, open: '08:00', close: '17:00' },
  { day: 6, open: '08:00', close: '15:00' }, // Sat shorter
];

describe('nowInZone', () => {
  it('converts UTC to Asia/Jakarta (UTC+7)', () => {
    // 2026-09-28T02:00Z = 09:00 Monday WIB
    const at = new Date('2026-09-28T02:00:00Z');
    const r = nowInZone('Asia/Jakarta', at);
    expect(r.day).toBe(1);
    expect(r.minutes).toBe(9 * 60);
  });
});

describe('computeOpenStatus', () => {
  const mondayOpen = new Date('2026-09-28T02:00:00Z'); // Mon 09:00 WIB
  const mondayEarly = new Date('2026-09-28T00:30:00Z'); // Mon 07:30 WIB
  const mondayLate = new Date('2026-09-28T11:30:00Z'); // Mon 18:30 WIB
  const sunday = new Date('2026-09-27T02:00:00Z'); // Sun (closed day) 09:00 WIB

  it('open during hours', () => {
    const s = computeOpenStatus(hours, 'Asia/Jakarta', undefined, mondayOpen);
    expect(s.open).toBe(true);
    expect(s.label).toBe('Buka sekarang');
    expect(s.detail).toBe('Sampai 17.00');
  });

  it('before opening shows opening time', () => {
    const s = computeOpenStatus(hours, 'Asia/Jakarta', undefined, mondayEarly);
    expect(s.open).toBe(false);
    expect(s.detail).toBe('Buka 08.00');
  });

  it('after close points to next opening day', () => {
    const s = computeOpenStatus(hours, 'Asia/Jakarta', undefined, mondayLate);
    expect(s.open).toBe(false);
    expect(s.detail).toBe('Buka besok 08.00');
  });

  it('closed day (Sunday) finds next open day', () => {
    const s = computeOpenStatus(hours, 'Asia/Jakarta', undefined, sunday);
    expect(s.open).toBe(false);
    expect(s.detail).toBe('Buka besok 08.00');
  });

  it('holiday note wins and marks closed', () => {
    const s = computeOpenStatus(hours, 'Asia/Jakarta', 'Tutup sementara (libur nasional).', mondayOpen);
    expect(s.open).toBe(false);
    expect(s.detail).toBe('Tutup sementara (libur nasional).');
  });

  it('empty hours always closed', () => {
    const s = computeOpenStatus([], 'Asia/Jakarta', undefined, mondayOpen);
    expect(s.open).toBe(false);
    expect(s.label).toBe('Tutup');
  });
});
