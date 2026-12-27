import { useEffect, useRef, useState } from 'react';
import type { MouseEvent, ReactNode } from 'react';

/**
 * React Bits inspired AuroraBackground — smooth animated Eco-Green mesh gradient.
 */
export function AuroraBackground({
  children,
  className = '',
}: {
  children: ReactNode;
  className?: string;
}) {
  return (
    <div className={`rb-aurora-wrap ${className}`}>
      <div className="rb-aurora-layer rb-aurora-1" aria-hidden="true" />
      <div className="rb-aurora-layer rb-aurora-2" aria-hidden="true" />
      <div className="rb-aurora-layer rb-aurora-3" aria-hidden="true" />
      <div className="rb-aurora-content">{children}</div>
    </div>
  );
}

/**
 * React Bits inspired BlurText — staggered blur-to-sharp entrance per word.
 */
export function BlurText({
  text,
  className = '',
  delayStep = 65,
}: {
  text: string;
  className?: string;
  delayStep?: number;
}) {
  const words = text.split(' ');
  return (
    <span className={`rb-blur-text ${className}`}>
      {words.map((word, idx) => (
        <span
          key={`${word}-${idx}`}
          className="rb-blur-word"
          style={{ animationDelay: `${idx * delayStep}ms` }}
        >
          {word}
          {idx < words.length - 1 ? '\u00A0' : ''}
        </span>
      ))}
    </span>
  );
}

/**
 * React Bits inspired SpotlightCard — tracks mouse cursor for a soft emerald radial glow.
 */
export function SpotlightCard({
  children,
  className = '',
  spotlightColor = 'rgba(34, 197, 94, 0.22)',
  onClick,
}: {
  children: ReactNode;
  className?: string;
  spotlightColor?: string;
  onClick?: () => void;
}) {
  const cardRef = useRef<HTMLDivElement>(null);

  const handleMouseMove = (e: MouseEvent<HTMLDivElement>) => {
    const el = cardRef.current;
    if (!el) return;
    const rect = el.getBoundingClientRect();
    el.style.setProperty('--spot-x', `${e.clientX - rect.left}px`);
    el.style.setProperty('--spot-y', `${e.clientY - rect.top}px`);
    el.style.setProperty('--spot-color', spotlightColor);
  };

  return (
    <div
      ref={cardRef}
      onMouseMove={handleMouseMove}
      onClick={onClick}
      className={`rb-spotlight-card ${className}`}
    >
      {children}
    </div>
  );
}

/**
 * React Bits inspired CountUp — smooth animated numeric counter.
 */
export function CountUp({
  to,
  suffix = '',
  duration = 900,
}: {
  to: number;
  suffix?: string;
  duration?: number;
}) {
  const [val, setVal] = useState(0);

  useEffect(() => {
    let raf = 0;
    const start = performance.now();
    const tick = (now: number) => {
      const p = Math.min(1, (now - start) / duration);
      const eased = 1 - Math.pow(1 - p, 3);
      setVal(Math.round(to * eased));
      if (p < 1) raf = requestAnimationFrame(tick);
    };
    raf = requestAnimationFrame(tick);
    return () => cancelAnimationFrame(raf);
  }, [to, duration]);

  return (
    <span>
      {val.toLocaleString()}
      {suffix}
    </span>
  );
}

/**
 * React Bits inspired ShinyText — metallic shimmer label for hero badges.
 */
export function ShinyText({ text, className = '' }: { text: string; className?: string }) {
  return <span className={`rb-shiny-text ${className}`}>{text}</span>;
}

/**
 * React Bits inspired CodeSlots — tactile 6-digit access code / OTP slots.
 */
export function CodeSlots({
  length = 6,
  value,
  onChange,
  status = 'idle',
}: {
  length?: number;
  value: string;
  onChange: (code: string) => void;
  status?: 'idle' | 'error' | 'success';
}) {
  const inputRef = useRef<HTMLInputElement>(null);
  const [focused, setFocused] = useState(false);
  const digits = value.replace(/\D/g, '').slice(0, length);
  const activeIdx = Math.min(digits.length, length - 1);

  return (
    <div
      className={`rb-code-slots ${status}`}
      onClick={() => inputRef.current?.focus()}
    >
      <input
        ref={inputRef}
        type="text"
        inputMode="numeric"
        maxLength={length}
        value={digits}
        onFocus={() => setFocused(true)}
        onBlur={() => setFocused(false)}
        onChange={(e) => onChange(e.target.value.replace(/\D/g, '').slice(0, length))}
        className="rb-code-hidden"
        aria-label="Municipal access code"
      />
      {Array.from({ length }, (_, i) => {
        const ch = digits[i] ?? '';
        const isActive = focused && i === activeIdx;
        return (
          <div
            key={i}
            className={`rb-code-cell ${ch ? 'filled' : ''} ${isActive ? 'active' : ''}`}
          >
            {ch ? (
              <span className="rb-code-digit">{ch}</span>
            ) : isActive ? (
              <span className="rb-code-caret" />
            ) : null}
          </div>
        );
      })}
    </div>
  );
}
