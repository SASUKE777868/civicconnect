import { beforeEach, describe, expect, it } from 'vitest';
import {
  formatLockoutTime,
  getRateLimitStatus,
  recordAuthFailure,
  recordAuthSuccess,
  safeCsvCell,
  sanitizeText,
  verifyPortalAccessCode,
} from './security';

const store = new Map<string, string>();
const mockWindow = {
  localStorage: {
    getItem: (k: string) => store.get(k) ?? null,
    setItem: (k: string, v: string) => {
      store.set(k, v);
    },
    removeItem: (k: string) => {
      store.delete(k);
    },
    clear: () => store.clear(),
  },
};

Object.defineProperty(globalThis, 'window', {
  value: mockWindow,
  writable: true,
});

describe('Security & Login Rate Limiter', () => {
  beforeEach(() => {
    store.clear();
  });

  it('allows up to 4 failed attempts and locks on the 5th failure', () => {
    expect(getRateLimitStatus().blocked).toBe(false);
    expect(getRateLimitStatus().attemptsLeft).toBe(5);

    for (let i = 1; i <= 4; i++) {
      const res = recordAuthFailure();
      expect(res.blocked).toBe(false);
      expect(res.attemptsLeft).toBe(5 - i);
    }

    const fifth = recordAuthFailure();
    expect(fifth.blocked).toBe(true);
    expect(fifth.attemptsLeft).toBe(0);
    expect(fifth.remainingMs).toBeGreaterThan(0);

    const status = getRateLimitStatus();
    expect(status.blocked).toBe(true);
    expect(status.attemptsLeft).toBe(0);
  });

  it('resets attempts and lockout after a verified login', () => {
    recordAuthFailure();
    recordAuthFailure();
    expect(getRateLimitStatus().attemptsUsed).toBe(2);

    recordAuthSuccess();
    const status = getRateLimitStatus();
    expect(status.blocked).toBe(false);
    expect(status.attemptsUsed).toBe(0);
    expect(status.attemptsLeft).toBe(5);
  });

  it('formats lockout countdown clearly', () => {
    expect(formatLockoutTime(90_000)).toBe('1m 30s');
    expect(formatLockoutTime(15_000)).toBe('15s');
  });

  it('verifies portal access codes in constant time', () => {
    expect(verifyPortalAccessCode('citizen', '')).toBe(true);
    expect(verifyPortalAccessCode('officer', 'OFF-2026')).toBe(true);
    expect(verifyPortalAccessCode('officer', 'off-2026')).toBe(true);
    expect(verifyPortalAccessCode('officer', 'WRONG')).toBe(false);
    expect(verifyPortalAccessCode('admin', 'ADM-2026')).toBe(true);
    expect(verifyPortalAccessCode('admin', 'OFF-2026')).toBe(false);
  });

  it('sanitizes HTML tags and control characters from text inputs', () => {
    expect(sanitizeText('<script>alert(1)</script>Pothole near gate')).toBe('alert(1)Pothole near gate');
    expect(sanitizeText('  Clean text  ')).toBe('Clean text');
    expect(sanitizeText('a'.repeat(50), 10)).toHaveLength(10);
  });

  it('neutralizes CSV formula injection payloads', () => {
    expect(safeCsvCell('=CMD("calc")')).toBe('"\'=CMD(""calc"")"');
    expect(safeCsvCell('+1234')).toBe('"\'+1234"');
    expect(safeCsvCell('-1+1')).toBe('"\'-1+1"');
    expect(safeCsvCell('@SUM(A1:A5)')).toBe('"\'@SUM(A1:A5)"');
    expect(safeCsvCell('Normal Citizen')).toBe('"Normal Citizen"');
  });
});
