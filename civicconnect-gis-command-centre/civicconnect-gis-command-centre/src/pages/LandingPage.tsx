import {
  ArrowRight,
  Bot,
  CheckCircle2,
  ClipboardCheck,
  Download,
  Globe2,
  Languages,
  MapPin,
  Navigation,
  ShieldCheck,
} from 'lucide-react';
import {
  AuroraBackground,
  BlurText,
  CountUp,
  SpotlightCard,
} from '../components/ReactBits';
import {
  UiverseGlowButton,
} from '../components/Uiverse';

export default function LandingPage({
  onGoLogin,
  isSignedIn,
  liveCount,
}: {
  onGoLogin: () => void;
  isSignedIn: boolean;
  liveCount: number;
}) {
  const features = [
    {
      icon: <ClipboardCheck size={22} />,
      title: '3-Step Mobile Reporting',
      desc: 'Citizens capture geotagged photos, pick from 7 civic categories, and submit in under 60 seconds.',
    },
    {
      icon: <Bot size={22} />,
      title: 'Gemini + Edge ML AI Checker',
      desc: 'Multimodal Gemini 1.5 Flash Vision with automatic offline Random Forest & XGBoost fallback.',
    },
    {
      icon: <Globe2 size={22} />,
      title: 'Live GIS Command Map',
      desc: 'Real-time Leaflet/OpenStreetMap grievance pins synced straight from Cloud Firestore.',
    },
    {
      icon: <CheckCircle2 size={22} />,
      title: '4-Stage Live Tracking',
      desc: 'Transparent progression: Registered → Assigned to Municipality → In Progress → Resolved.',
    },
    {
      icon: <Navigation size={22} />,
      title: 'Google Maps Directions',
      desc: 'Navigation-grade GPS locking with Drive, Walk, Cycle, and Transit routing to verified offices.',
    },
    {
      icon: <Languages size={22} />,
      title: '8 Regional Languages',
      desc: 'Inclusive citizen experience powered by AppTranslations with instant runtime switching.',
    },
  ];

  const stages = [
    { step: '01', title: 'Complaint Registered', desc: 'Photo evidence, GPS coordinates & idempotent ticket ID captured.' },
    { step: '02', title: 'Assigned to Municipality', desc: 'AI Checker routes ticket to the responsible ward & department wing.' },
    { step: '03', title: 'In Progress', desc: 'Field teams inspect the location and update live Firestore status.' },
    { step: '04', title: 'Resolved & Verified', desc: 'Closure timestamp & resolution history synced back to the citizen app.' },
  ];

  const apkUrl = import.meta.env.VITE_APK_DOWNLOAD_URL || '/CivicConnect-App.apk';

  return (
    <div className="landing-shell">
      {/* Sticky Liquid Glass Navbar */}
      <header className="landing-nav">
        <div className="landing-nav-inner">
          <div className="landing-brand">
            <img src="/civicconnect-logo.png" alt="CivicConnect" className="landing-logo" />
            <div>
              <strong>CivicConnect</strong>
              <span>GIS COMMAND CENTRE</span>
            </div>
          </div>

          <nav className="landing-links">
            <a href="#features">Capabilities</a>
            <a href="#workflow">4-Stage Pipeline</a>
            <a href="#architecture">Firebase Sync</a>
          </nav>

          <div className="landing-nav-actions">
            <a href={apkUrl} download="CivicConnect-App.apk" className="uv-glass-btn" style={{ textDecoration: 'none' }}>
              <Download size={15} /> Civic Connect App Download
            </a>
            <UiverseGlowButton onClick={onGoLogin}>
              {isSignedIn ? 'Open Account' : 'Sign In'} <ArrowRight size={16} />
            </UiverseGlowButton>
          </div>
        </div>
      </header>

      {/* Hero Section with React Bits Aurora + BlurText */}
      <AuroraBackground className="landing-hero">
        <div className="landing-hero-inner">
          <div className="landing-hero-copy">
            <h1 className="landing-h1">
              <BlurText text="Smart Civic Governance," />
              <br />
              <span className="landing-h1-accent">
                <BlurText text="Powered by Live GIS & AI." delayStep={80} />
              </span>
            </h1>

            <p className="landing-lead anim-fade-up anim-delay-2">
              Unify citizen grievance reports from the CivicConnect mobile app with real-time
              Cloud Firestore dispatch, Gemini Vision triage, and interactive municipal GIS mapping.
            </p>

            <div className="landing-cta-row anim-fade-up anim-delay-3">
              <UiverseGlowButton onClick={onGoLogin}>
                <ShieldCheck size={17} /> Sign In to Portal <ArrowRight size={17} />
              </UiverseGlowButton>
              <a
                href={apkUrl}
                download="CivicConnect-App.apk"
                className="uv-glass-btn"
                style={{ textDecoration: 'none' }}
              >
                <Download size={16} /> Civic Connect App Download
              </a>
            </div>

            <div className="landing-metrics anim-fade-up anim-delay-4">
              <div className="landing-metric">
                <strong>
                  <CountUp to={Math.max(liveCount, 142)} suffix="+" />
                </strong>
                <span>Tracked Tickets</span>
              </div>
              <div className="landing-metric">
                <strong>
                  <CountUp to={7} />
                </strong>
                <span>Civic Domains</span>
              </div>
              <div className="landing-metric">
                <strong>
                  <CountUp to={8} />
                </strong>
                <span>Indian Languages</span>
              </div>
              <div className="landing-metric">
                <strong>
                  <CountUp to={99} suffix="%" />
                </strong>
                <span>Idempotent Sync</span>
              </div>
            </div>
          </div>

          {/* Interactive Eco-Green Liquid Glass Preview Card */}
          <SpotlightCard className="landing-preview-card anim-slide-right anim-float-slow">
            <div className="preview-top">
              <div className="preview-dots">
                <i />
                <i />
                <i />
              </div>
              <span>civiccoonect · LIVE TELEMETRY</span>
            </div>
            <div className="preview-hero-bar">
              <img src="/ai-orb.png" alt="Civic AI Orb" className="preview-orb" />
              <div>
                <b>Civic AI Triage Engine</b>
                <small>Gemini 1.5 Flash + Edge RF/XGBoost Active</small>
              </div>
              <span className="preview-chip">96% Match</span>
            </div>
            <div className="preview-list">
              {[
                { id: 'CC-2026-00142', title: 'Road cavitation near Main Junction', tag: 'URGENT', tone: 'red' },
                { id: 'CC-2026-00141', title: 'Stormwater drain overflow · Ward 08', tag: 'ASSIGNED', tone: 'amber' },
                { id: 'CC-2026-00139', title: 'Solid waste collection completed', tag: 'RESOLVED', tone: 'green' },
              ].map((item) => (
                <div className="preview-item" key={item.id}>
                  <div>
                    <small>{item.id}</small>
                    <b>{item.title}</b>
                  </div>
                  <span className={`preview-tag ${item.tone}`}>{item.tag}</span>
                </div>
              ))}
            </div>
            <div className="preview-foot">
              <span>
                <MapPin size={14} /> Leaflet OpenStreetMap GIS + Google Maps Directions
              </span>
            </div>
          </SpotlightCard>
        </div>
      </AuroraBackground>

      {/* Capabilities Grid (React Bits SpotlightCards) */}
      <section id="features" className="landing-section">
        <div className="landing-section-head">
          <span className="landing-eyebrow">PLATFORM CAPABILITIES</span>
          <h2>Built for Citizens & Municipal Command Teams</h2>
          <p>Every module shares a single real-time Firebase backend with the CivicConnect Android app.</p>
        </div>
        <div className="landing-feature-grid">
          {features.map((f, idx) => (
            <SpotlightCard
              key={f.title}
              className={`landing-feature-card anim-fade-up anim-delay-${(idx % 6) + 1}`}
            >
              <div className="landing-feature-icon">{f.icon}</div>
              <h3>{f.title}</h3>
              <p>{f.desc}</p>
            </SpotlightCard>
          ))}
        </div>
      </section>

      {/* 4-Stage Pipeline */}
      <section id="workflow" className="landing-section landing-section-alt">
        <div className="landing-section-head">
          <span className="landing-eyebrow">END-TO-END TRANSPARENCY</span>
          <h2>4-Stage Resolution Lifecycle</h2>
          <p>Status updates made in the GIS Command Centre sync instantly to the citizen&apos;s mobile timeline.</p>
        </div>
        <div className="landing-stages-grid">
          {stages.map((st) => (
            <SpotlightCard key={st.step} className="landing-stage-card">
              <span className="stage-num">{st.step}</span>
              <h3>{st.title}</h3>
              <p>{st.desc}</p>
            </SpotlightCard>
          ))}
        </div>
      </section>

      {/* CTA Banner */}
      <section id="architecture" className="landing-cta-section">
        <SpotlightCard className="landing-cta-box">
          <div>
            <span className="landing-eyebrow">READY FOR OPERATIONS</span>
            <h2>Start Managing Live Municipal Grievances</h2>
            <p>Sign in with your Firebase credentials or explore the GIS Command Centre right away.</p>
          </div>
          <div className="landing-cta-row">
            <UiverseGlowButton onClick={onGoLogin}>
              Sign In to Command Centre <ArrowRight size={16} />
            </UiverseGlowButton>
          </div>
        </SpotlightCard>
      </section>

      <footer className="landing-footer">
        <span>© 2026 CivicConnect · Eco-Green Municipal Governance Platform</span>
        <span>Project: civiccoonect · Flutter App + GIS Web Command Centre</span>
      </footer>
    </div>
  );
}
