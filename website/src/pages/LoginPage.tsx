import { useEffect, useRef, useState } from 'react';
import type { FormEvent } from 'react';
import {
  ArrowLeft,
  ArrowRight,
  Building2,
  CheckCircle2,
  Edit3,
  KeyRound,
  Lock,
  Phone,
  RefreshCw,
  ShieldAlert,
  ShieldCheck,
  UserCheck,
  Users,
} from 'lucide-react';
import {
  RecaptchaVerifier,
  signInWithPhoneNumber,
  type ConfirmationResult,
} from 'firebase/auth';
import { doc, serverTimestamp, setDoc } from 'firebase/firestore';
import { auth, db } from '../firebase';
import {
  AuroraBackground,
  BlurText,
  CodeSlots,
  SpotlightCard,
} from '../components/ReactBits';
import {
  UiverseGlassButton,
  UiverseGlowButton,
} from '../components/Uiverse';
import {
  formatLockoutTime,
  getRateLimitStatus,
  recordAuthFailure,
  recordAuthSuccess,
  verifyPortalAccessCode,
  type AppRole,
} from '../utils/security';

function formatIndianPhone(raw: string): string | null {
  const digits = raw.replace(/\D/g, '');
  let core = digits;
  if (core.startsWith('91') && core.length === 12) {
    core = core.slice(2);
  } else if (core.startsWith('0') && core.length === 11) {
    core = core.slice(1);
  }
  if (/^([6-9]\d{9}|1111111111)$/.test(core)) {
    return `+91${core}`;
  }
  return null;
}

const ROLE_META: Record<
  AppRole,
  {
    label: string;
    heading: string;
    sub: string;
    accessLabel?: string;
    accessPlaceholder?: string;
  }
> = {
  citizen: {
    label: 'Citizen',
    heading: 'Citizen Portal Sign In',
    sub: 'Track your complaint by ID, file geotagged photo reports, and manage your profile.',
  },
  officer: {
    label: 'Officer',
    heading: 'Field Officer Sign In',
    sub: 'Receive municipal complaints, assign field workers, and update resolution progress.',
    accessLabel: 'Officer Access Key',
    accessPlaceholder: 'Enter Officer Access Key',
  },
  admin: {
    label: 'Admin',
    heading: 'Administration Sign In',
    sub: 'Full governance control, department analytics, and full CSV complaint exports.',
    accessLabel: 'Administrator Access Key',
    accessPlaceholder: 'Enter Admin Access Key',
  },
};

export default function LoginPage({
  onBackLanding,
  onSuccess,
}: {
  onBackLanding: () => void;
  onSuccess: (msg: string, role: AppRole) => void;
}) {
  const [role, setRole] = useState<AppRole>('citizen');
  const [accessKey, setAccessKey] = useState('');
  const [step, setStep] = useState<'phone' | 'otp'>('phone');
  const [phoneInput, setPhoneInput] = useState(() => {
    try {
      return window.localStorage.getItem('cc_saved_phone_v1') ?? '';
    } catch {
      return '';
    }
  });
  const [formattedPhone, setFormattedPhone] = useState('');
  const [otp, setOtp] = useState('');
  const [otpStatus, setOtpStatus] = useState<'idle' | 'error' | 'success'>('idle');
  const [busy, setBusy] = useState(false);
  const [cooldown, setCooldown] = useState(0);
  const [feedback, setFeedback] = useState<{ type: 'error' | 'info'; text: string } | null>(null);
  const [rateInfo, setRateInfo] = useState(() => getRateLimitStatus());

  const confirmationRef = useRef<ConfirmationResult | null>(null);
  const recaptchaRef = useRef<RecaptchaVerifier | null>(null);
  const recaptchaHostRef = useRef<HTMLDivElement | null>(null);
  const verifyingRef = useRef(false);

  useEffect(() => {
    if (cooldown <= 0) return;
    const t = window.setInterval(() => {
      setCooldown((c) => (c <= 1 ? 0 : c - 1));
    }, 1000);
    return () => window.clearInterval(t);
  }, [cooldown]);

  useEffect(() => {
    const t = window.setInterval(() => {
      setRateInfo(getRateLimitStatus());
    }, 1000);
    return () => window.clearInterval(t);
  }, []);

  useEffect(() => {
    return () => {
      try {
        recaptchaRef.current?.clear();
      } catch {
        // ignore cleanup errors
      }
      recaptchaRef.current = null;
    };
  }, []);

  const mapPhoneAuthError = (err: unknown): string => {
    const code = (err as { code?: string })?.code ?? '';
    const suffix = code ? ` [${code}]` : '';
    switch (code) {
      case 'auth/unauthorized-domain':
        return `This domain (${window.location.hostname}) is not authorized in Firebase Console → Authentication → Settings → Authorized domains.${suffix}`;
      case 'auth/operation-not-allowed':
        return `Phone sign-in is disabled in Firebase Console. Enable Phone under Authentication → Sign-in method.${suffix}`;
      case 'auth/billing-not-enabled':
        return `Firebase real SMS requires the Blaze plan, or add a test phone number in Firebase Console → Authentication → Sign-in method → Phone.${suffix}`;
      case 'auth/invalid-phone-number':
        return `Invalid phone number format. Enter a 10-digit Indian mobile number.${suffix}`;
      case 'auth/too-many-requests':
        return `Too many OTP requests from this device/number. Wait a few minutes or use a Firebase test phone number.${suffix}`;
      case 'auth/captcha-check-failed':
      case 'auth/invalid-app-credential':
        return `reCAPTCHA verification failed. Ensure ${window.location.hostname} is added in Firebase Authorized domains and try again.${suffix}`;
      case 'auth/invalid-verification-code':
        return `Incorrect 6-digit OTP code. Please check the SMS and try again.${suffix}`;
      case 'auth/code-expired':
        return `This OTP has expired. Tap Resend OTP to receive a fresh code.${suffix}`;
      default:
        return `${err instanceof Error ? err.message : 'Failed to send SMS OTP.'}${suffix}`;
    }
  };

  const createFreshRecaptcha = async () => {
    if (!auth || !recaptchaHostRef.current) return null;
    try {
      recaptchaRef.current?.clear();
    } catch {
      // ignore previous verifier clear errors
    }
    recaptchaRef.current = null;
    recaptchaHostRef.current.innerHTML = '';

    const container = document.createElement('div');
    recaptchaHostRef.current.appendChild(container);

    auth.useDeviceLanguage();
    const verifier = new RecaptchaVerifier(auth, container, {
      size: 'invisible',
      'expired-callback': () => {
        try {
          verifier.clear();
        } catch {
          // ignore
        }
        if (recaptchaRef.current === verifier) {
          recaptchaRef.current = null;
        }
      },
    });
    await verifier.render();
    recaptchaRef.current = verifier;
    return verifier;
  };

  const handleStaffAccessLogin = (e: FormEvent) => {
    e.preventDefault();
    setFeedback(null);

    const limit = getRateLimitStatus();
    setRateInfo(limit);
    if (limit.blocked) {
      setFeedback({
        type: 'error',
        text: `Too many failed login attempts. Try again in ${formatLockoutTime(limit.remainingMs)}.`,
      });
      return;
    }

    if (!verifyPortalAccessCode(role, accessKey)) {
      const fail = recordAuthFailure();
      setRateInfo(getRateLimitStatus());
      setFeedback({
        type: 'error',
        text: fail.blocked
          ? `Invalid ${ROLE_META[role].label} Access Key. Login locked for ${formatLockoutTime(fail.remainingMs)}.`
          : `Invalid ${ROLE_META[role].label} Access Key (${fail.attemptsLeft} attempt(s) remaining before lockout).`,
      });
      return;
    }

    recordAuthSuccess();
    setRateInfo(getRateLimitStatus());
    onSuccess(`Signed in to ${ROLE_META[role].label} Portal with verified Access Key.`, role);
  };

  const handleSendOtp = async (e?: FormEvent) => {
    e?.preventDefault();
    setFeedback(null);

    const limit = getRateLimitStatus();
    setRateInfo(limit);
    if (limit.blocked) {
      setFeedback({
        type: 'error',
        text: `Too many failed login attempts. Try again in ${formatLockoutTime(limit.remainingMs)}.`,
      });
      return;
    }

    if (!auth) {
      setFeedback({ type: 'error', text: 'Firebase Auth is not initialized.' });
      return;
    }

    const formatted = formatIndianPhone(phoneInput);
    if (!formatted) {
      setFeedback({
        type: 'error',
        text: 'Enter a valid 10-digit Indian mobile number starting with 6, 7, 8, or 9.',
      });
      return;
    }

    setBusy(true);
    try {
      const verifier = await createFreshRecaptcha();
      if (!verifier) throw new Error('Could not initialize reCAPTCHA verifier.');
      const confirmation = await signInWithPhoneNumber(auth, formatted, verifier);
      confirmationRef.current = confirmation;
      setFormattedPhone(formatted);
      setOtp('');
      setOtpStatus('idle');
      setStep('otp');
      setCooldown(30);
      setFeedback({ type: 'info', text: `6-digit SMS OTP sent to ${formatted}.` });
    } catch (err: unknown) {
      try {
        recaptchaRef.current?.clear();
      } catch {
        // ignore
      }
      recaptchaRef.current = null;
      setFeedback({ type: 'error', text: mapPhoneAuthError(err) });
    } finally {
      verifyingRef.current = false;
      setBusy(false);
    }
  };

  const handleVerifyOtp = async (e?: FormEvent, codeOverride?: string) => {
    e?.preventDefault();
    if (busy || verifyingRef.current) return;
    setFeedback(null);

    const limit = getRateLimitStatus();
    setRateInfo(limit);
    if (limit.blocked) {
      setOtpStatus('error');
      setFeedback({
        type: 'error',
        text: `Account login temporarily locked for ${formatLockoutTime(limit.remainingMs)}.`,
      });
      return;
    }

    const code = (codeOverride ?? otp).trim();
    if (code.length !== 6) {
      setOtpStatus('error');
      setFeedback({ type: 'error', text: 'Please enter the complete 6-digit SMS OTP.' });
      return;
    }
    if (!confirmationRef.current) {
      setOtpStatus('error');
      setFeedback({ type: 'error', text: 'OTP session expired. Please request a new code.' });
      return;
    }

    verifyingRef.current = true;
    setBusy(true);
    try {
      const confirmation = confirmationRef.current;
      const cred = await Promise.race([
        confirmation.confirm(code),
        new Promise<never>((_, reject) =>
          window.setTimeout(() => reject(new Error('Verification timed out. Please try again.')), 15000),
        ),
      ]);
      recordAuthSuccess();
      setRateInfo(getRateLimitStatus());
      setOtpStatus('success');
      try {
        window.localStorage.setItem('cc_saved_phone_v1', phoneInput);
      } catch {
        // ignore
      }

      // Sync user doc in background (non-blocking) so dashboard opens instantly
      if (db && cred.user) {
        void setDoc(
          doc(db, 'users', cred.user.uid),
          {
            uid: cred.user.uid,
            phoneNumber: cred.user.phoneNumber ?? formattedPhone,
            updatedAt: serverTimestamp(),
          },
          { merge: true },
        ).catch(() => {});
      }

      onSuccess(
        `Signed in to ${ROLE_META[role].label} Portal (${cred.user.phoneNumber ?? formattedPhone}).`,
        role,
      );
    } catch (err: unknown) {
      setOtpStatus('error');
      const fail = recordAuthFailure();
      setRateInfo(getRateLimitStatus());
      const base = mapPhoneAuthError(err);
      setFeedback({
        type: 'error',
        text: fail.blocked
          ? `${base} Too many failed attempts — locked for ${formatLockoutTime(fail.remainingMs)}.`
          : `${base} (${fail.attemptsLeft} attempt(s) left)`,
      });
    } finally {
      verifyingRef.current = false;
      setBusy(false);
    }
  };

  const meta = ROLE_META[role];

  return (
    <div className="login-shell">
      <AuroraBackground className="login-aurora">
        <div className="login-topbar">
          <UiverseGlassButton onClick={onBackLanding}>
            <ArrowLeft size={15} /> Back to Landing
          </UiverseGlassButton>
        </div>

        <div className="login-grid">
          {/* Left Security & Role Overview */}
          <div className="login-brand-panel">
            <img src="/civicconnect-logo.png" alt="CivicConnect" className="login-logo-lg" />
            <h1>
              <BlurText text="Role-Based Secure Portal" />
            </h1>
            <p>
              Select your portal — <b>Citizen</b>, <b>Officer</b>, or <b>Administration</b> — and
              verify with real-time Firebase SMS OTP protected by brute-force rate limiting.
            </p>
            <div className="login-highlights">
              <div>
                <Users size={16} /> Citizen Portal: Track ID, Geotagged Photo & Profile
              </div>
              <div>
                <UserCheck size={16} /> Officer Portal: Receive Complaints & Assign Workers
              </div>
              <div>
                <Building2 size={16} /> Administration: Full Control & Complete CSV Reports
              </div>
              <div>
                <Lock size={16} /> Security: 5-Attempt Rate Limiter + 15-Min Auto-Lockout
              </div>
            </div>
          </div>

          {/* Right Auth Card */}
          <SpotlightCard className="login-card">
            <div className="role-selector-tabs" role="tablist" aria-label="Select portal role">
              {(['citizen', 'officer', 'admin'] as AppRole[]).map((r) => (
                <button
                  key={r}
                  type="button"
                  role="tab"
                  aria-selected={role === r}
                  className={`role-tab ${role === r ? 'active' : ''}`}
                  onClick={() => {
                    setRole(r);
                    setStep('phone');
                    setOtp('');
                    setOtpStatus('idle');
                    setFeedback(null);
                  }}
                >
                  {r === 'citizen' ? (
                    <Users size={14} />
                  ) : r === 'officer' ? (
                    <UserCheck size={14} />
                  ) : (
                    <ShieldCheck size={14} />
                  )}
                  <span>{ROLE_META[r].label}</span>
                </button>
              ))}
            </div>

            {role === 'citizen' && (
              <div className="phone-step-pill">
                <span className={step === 'phone' ? 'active' : 'done'}>1. Mobile Number</span>
                <span className={step === 'otp' ? 'active' : ''}>2. Verify OTP</span>
              </div>
            )}

            <h2>{meta.heading}</h2>
            <p className="login-sub">
              {role !== 'citizen'
                ? meta.sub
                : step === 'phone'
                  ? meta.sub
                  : `Enter the 6-digit SMS code sent to ${formattedPhone}.`}
            </p>

            {rateInfo.blocked ? (
              <div className="rate-limit-banner blocked">
                <ShieldAlert size={16} />
                <div>
                  <b>Login Temporarily Locked</b>
                  <span>
                    Too many failed attempts. Retry in {formatLockoutTime(rateInfo.remainingMs)}.
                  </span>
                </div>
              </div>
            ) : rateInfo.attemptsUsed > 0 ? (
              <div className="rate-limit-banner warn">
                <Lock size={15} />
                <span>
                  Security Guard: {rateInfo.attemptsLeft} of {rateInfo.maxAttempts} login attempt(s)
                  remaining before 15-minute lockout.
                </span>
              </div>
            ) : null}

            {feedback && (
              <div className={`login-feedback ${feedback.type}`}>
                {feedback.type === 'info' ? <CheckCircle2 size={15} /> : <ShieldCheck size={15} />}
                <span>{feedback.text}</span>
              </div>
            )}

            {role !== 'citizen' ? (
              <form className="login-form" onSubmit={handleStaffAccessLogin}>
                <label>
                  {meta.accessLabel}
                  <div className="login-input-wrap">
                    <KeyRound size={16} />
                    <input
                      type="password"
                      required
                      autoComplete="off"
                      value={accessKey}
                      onChange={(e) => setAccessKey(e.target.value)}
                      placeholder={meta.accessPlaceholder}
                      disabled={rateInfo.blocked}
                    />
                  </div>
                </label>

                <UiverseGlowButton
                  type="submit"
                  className="full-width"
                  disabled={rateInfo.blocked}
                >
                  Open {meta.label} Dashboard <ArrowRight size={16} />
                </UiverseGlowButton>
              </form>
            ) : step === 'phone' ? (
              <form className="login-form" onSubmit={handleSendOtp}>
                <label>
                  Mobile Number (+91 India)
                  <div className="login-input-wrap">
                    <Phone size={16} />
                    <span className="country-prefix">+91</span>
                    <input
                      type="tel"
                      inputMode="numeric"
                      maxLength={10}
                      required
                      value={phoneInput}
                      onChange={(e) => setPhoneInput(e.target.value.replace(/\D/g, '').slice(0, 10))}
                      placeholder="9876543210"
                      disabled={busy || rateInfo.blocked}
                    />
                  </div>
                </label>

                <p className="login-note" style={{ fontSize: 12, opacity: 0.85, marginTop: -4 }}>
                  SMS Policy (Phone Sign-In Only): Standard carrier SMS rates may apply. Your mobile number is used strictly for 6-digit OTP verification.
                </p>

                <UiverseGlowButton
                  type="submit"
                  className="full-width"
                  disabled={busy || rateInfo.blocked}
                >
                  {busy ? 'Sending SMS OTP...' : 'Send OTP · Citizen Portal'}{' '}
                  <ArrowRight size={16} />
                </UiverseGlowButton>
              </form>
            ) : (
              <form className="login-form" onSubmit={handleVerifyOtp}>
                <label>
                  6-Digit SMS Verification Code
                  <CodeSlots
                    length={6}
                    value={otp}
                    status={otpStatus}
                    onChange={(v) => {
                      setOtp(v);
                      setOtpStatus('idle');
                      if (v.length === 6) {
                        void handleVerifyOtp(undefined, v);
                      }
                    }}
                  />
                </label>

                <UiverseGlowButton
                  type="submit"
                  className="full-width"
                  disabled={busy || rateInfo.blocked}
                >
                  {busy ? 'Verifying OTP...' : `Verify & Open ${meta.label} Dashboard`}{' '}
                  <ArrowRight size={16} />
                </UiverseGlowButton>

                <p className="login-note" style={{ fontSize: 12, opacity: 0.85, marginTop: 6 }}>
                  Tip: If the SMS does not appear in your inbox, check Messages → Spam &amp; blocked and mark it &ldquo;Not spam&rdquo;.
                </p>

                <div className="otp-actions-row">
                  <button
                    type="button"
                    className="otp-link-btn"
                    onClick={() => {
                      setStep('phone');
                      setOtp('');
                      setOtpStatus('idle');
                      setFeedback(null);
                    }}
                  >
                    <Edit3 size={14} /> Change number
                  </button>
                  <button
                    type="button"
                    className="otp-link-btn"
                    disabled={cooldown > 0 || busy || rateInfo.blocked}
                    onClick={() => handleSendOtp()}
                  >
                    <RefreshCw size={14} />{' '}
                    {cooldown > 0 ? `Resend in ${cooldown}s` : 'Resend OTP'}
                  </button>
                </div>
              </form>
            )}

            <div ref={recaptchaHostRef} />
          </SpotlightCard>
        </div>
      </AuroraBackground>
    </div>
  );
}
