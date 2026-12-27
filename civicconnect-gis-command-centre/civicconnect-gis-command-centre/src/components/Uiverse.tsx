import type { ButtonHTMLAttributes, ReactNode } from 'react';
import { Moon, Sun } from 'lucide-react';

/**
 * Uiverse.io inspired tactile emerald glow button with animated sheen sweep.
 */
export function UiverseGlowButton({
  children,
  className = '',
  ...props
}: ButtonHTMLAttributes<HTMLButtonElement> & { children: ReactNode }) {
  return (
    <button {...props} className={`uv-glow-btn ${className}`}>
      <span className="uv-glow-shine" aria-hidden="true" />
      <span className="uv-glow-inner">{children}</span>
    </button>
  );
}

/**
 * Uiverse.io + Apple Liquid Glass frosted secondary button.
 */
export function UiverseGlassButton({
  children,
  className = '',
  ...props
}: ButtonHTMLAttributes<HTMLButtonElement> & { children: ReactNode }) {
  return (
    <button {...props} className={`uv-glass-btn ${className}`}>
      {children}
    </button>
  );
}

/**
 * Uiverse.io inspired live sonar-pulse status badge.
 */
export function UiversePulseBadge({
  label,
  active = true,
}: {
  label: string;
  active?: boolean;
}) {
  return (
    <span className={`uv-pulse-badge ${active ? 'live' : 'standby'}`}>
      <span className="uv-sonar">
        <i />
      </span>
      {label}
    </span>
  );
}

/**
 * Uiverse.io inspired tactile Sun/Moon pill switch.
 */
export function UiverseThemeSwitch({
  dark,
  onToggle,
}: {
  dark: boolean;
  onToggle: () => void;
}) {
  return (
    <button
      type="button"
      onClick={onToggle}
      className={`uv-theme-switch ${dark ? 'is-dark' : ''}`}
      title="Toggle Light / Dark theme"
      aria-label="Toggle theme"
    >
      <span className="uv-theme-knob">
        {dark ? <Moon size={13} /> : <Sun size={13} />}
      </span>
    </button>
  );
}
