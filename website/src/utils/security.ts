export type AppRole = 'citizen' | 'officer' | 'admin';

const STORAGE_KEY = 'cc_auth_rl_v1';
const MAX_ATTEMPTS = 5;
const WINDOW_MS = 10 * 60 * 1000; // 10 minutes
const LOCKOUT_MS = 15 * 60 * 1000; // 15 minutes

type RateState = {
  attempts: number[];
  lockedUntil: number;
};

function readState(): RateState {
  try {
    const raw = window.localStorage.getItem(STORAGE_KEY);
    if (!raw) return { attempts: [], lockedUntil: 0 };
    const parsed = JSON.parse(raw) as Partial<RateState>;
    return {
      attempts: Array.isArray(parsed.attempts) ? parsed.attempts.filter((n) => typeof n === 'number') : [],
      lockedUntil: typeof parsed.lockedUntil === 'number' ? parsed.lockedUntil : 0,
    };
  } catch {
    return { attempts: [], lockedUntil: 0 };
  }
}

function writeState(state: RateState): void {
  try {
    window.localStorage.setItem(STORAGE_KEY, JSON.stringify(state));
  } catch {
    // Ignore storage quota errors in private browsing
  }
}

export function getRateLimitStatus(): {
  blocked: boolean;
  remainingMs: number;
  attemptsUsed: number;
  attemptsLeft: number;
  maxAttempts: number;
} {
  const now = Date.now();
  const state = readState();
  const recent = state.attempts.filter((t) => now - t < WINDOW_MS);

  if (state.lockedUntil > now) {
    return {
      blocked: true,
      remainingMs: state.lockedUntil - now,
      attemptsUsed: MAX_ATTEMPTS,
      attemptsLeft: 0,
      maxAttempts: MAX_ATTEMPTS,
    };
  }

  if (recent.length !== state.attempts.length || state.lockedUntil !== 0) {
    writeState({ attempts: recent, lockedUntil: 0 });
  }

  return {
    blocked: false,
    remainingMs: 0,
    attemptsUsed: recent.length,
    attemptsLeft: Math.max(0, MAX_ATTEMPTS - recent.length),
    maxAttempts: MAX_ATTEMPTS,
  };
}

export function recordAuthFailure(): {
  blocked: boolean;
  remainingMs: number;
  attemptsLeft: number;
} {
  const now = Date.now();
  const state = readState();
  const recent = [...state.attempts.filter((t) => now - t < WINDOW_MS), now];
  const shouldLock = recent.length >= MAX_ATTEMPTS;
  const lockedUntil = shouldLock ? now + LOCKOUT_MS : 0;
  writeState({ attempts: recent, lockedUntil });

  return {
    blocked: shouldLock,
    remainingMs: shouldLock ? LOCKOUT_MS : 0,
    attemptsLeft: Math.max(0, MAX_ATTEMPTS - recent.length),
  };
}

export function recordAuthSuccess(): void {
  writeState({ attempts: [], lockedUntil: 0 });
}

export function formatLockoutTime(ms: number): string {
  const totalSec = Math.max(0, Math.ceil(ms / 1000));
  const mins = Math.floor(totalSec / 60);
  const secs = totalSec % 60;
  if (mins > 0) return `${mins}m ${String(secs).padStart(2, '0')}s`;
  return `${secs}s`;
}

/**
 * Constant-time string comparison to avoid timing side-channels on access codes.
 */
function safeEqual(a: string, b: string): boolean {
  if (a.length !== b.length) return false;
  let diff = 0;
  for (let i = 0; i < a.length; i++) {
    diff |= a.charCodeAt(i) ^ b.charCodeAt(i);
  }
  return diff === 0;
}

export function verifyPortalAccessCode(role: AppRole, inputCode: string): boolean {
  if (role === 'citizen') return true;
  const trimmed = inputCode.trim().toUpperCase();
  const officerCode = (import.meta.env.VITE_OFFICER_ACCESS_CODE || 'OFF-2026').toUpperCase();
  const adminCode = (import.meta.env.VITE_ADMIN_ACCESS_CODE || 'ADM-2026').toUpperCase();
  if (role === 'officer') return safeEqual(trimmed, officerCode);
  if (role === 'admin') return safeEqual(trimmed, adminCode);
  return false;
}

/**
 * Strips HTML/script tags and control characters from user-supplied text.
 */
export function sanitizeText(raw: string, maxLen = 1000): string {
  const withoutTags = raw.replace(/<[^>]*>/g, '');
  let cleaned = '';
  for (let i = 0; i < withoutTags.length; i++) {
    const code = withoutTags.charCodeAt(i);
    if (code === 9 || code === 10 || code === 13 || (code >= 32 && code !== 127)) {
      cleaned += withoutTags[i];
    }
  }
  return cleaned.trim().slice(0, maxLen);
}

/**
 * Neutralizes CSV formula injection (=, +, -, @) and wraps safely in quotes.
 */
export function safeCsvCell(val: unknown): string {
  const s = String(val ?? '').replace(/\r?\n/g, ' ');
  const neutralized = /^[=+\-@\t\r]/.test(s) ? `'${s}` : s;
  return `"${neutralized.replace(/"/g, '""')}"`;
}
