import { useCallback, useEffect, useState } from 'react';
import {
  AlertCircle,
  CheckCircle2,
  ExternalLink,
  FileText,
  LogIn,
  Search,
  ShieldCheck,
  X,
} from 'lucide-react';
import { doc, getDoc } from 'firebase/firestore';
import { getDownloadURL, ref } from 'firebase/storage';
import { db, storage } from '../firebase';
import {
  formatDate,
  mapCategoryToDept,
  mapFirestoreStatus,
  slug,
  type Issue,
} from '../types/civic';

export default function TrackPage({
  initialQuery,
  rows,
  isSignedIn,
  onGoLogin,
  onSelect,
  onConfirmResolution,
}: {
  initialQuery: string;
  rows: Issue[];
  isSignedIn: boolean;
  onGoLogin: () => void;
  onSelect: (r: Issue) => void;
  onConfirmResolution?: (id: string, confirmed: boolean, feedback: string) => Promise<void> | void;
}) {
  const [input, setInput] = useState(initialQuery);
  const [loading, setLoading] = useState(false);
  const [result, setResult] = useState<Issue | null>(null);
  const [loadedPhoto, setLoadedPhoto] = useState<{ id: string; url: string } | null>(null);
  const photoUrl = result && loadedPhoto?.id === result.id ? loadedPhoto.url : null;
  const [loadedResPhoto, setLoadedResPhoto] = useState<{ id: string; url: string } | null>(null);
  const resPhotoUrl = result && loadedResPhoto?.id === result.id ? loadedResPhoto.url : null;
  const [confirmFeedback, setConfirmFeedback] = useState('');
  const [confirmBusy, setConfirmBusy] = useState(false);
  const [errorMsg, setErrorMsg] = useState('');
  const [needsSignIn, setNeedsSignIn] = useState(false);
  const [searchedId, setSearchedId] = useState('');

  const runLookup = useCallback(
    async (raw: string) => {
      const clean = raw.trim();
      if (!clean) return;
      setSearchedId(clean);
      setErrorMsg('');
      setNeedsSignIn(false);
      setLoadedPhoto(null);
      setLoading(true);

      const upper = clean.toUpperCase();
      const shortPrefix = upper.startsWith('MUNI-KA-TKT-') ? upper.replace('MUNI-KA-TKT-', '') : '';

      const localMatch = rows.find((r) => {
        const rid = r.id.toUpperCase();
        return rid === upper || (shortPrefix.length >= 4 && rid.startsWith(shortPrefix));
      });

      if (localMatch) {
        setResult(localMatch);
        setLoading(false);
        return;
      }

      if (db) {
        try {
          const snap = await getDoc(doc(db, 'complaints', clean));
          if (snap.exists()) {
            const data = snap.data();
            const dt = formatDate(data.createdAt);
            const category = String(data.category ?? 'other');
            const isUrgent = Boolean(data.isUrgent);
            const ward =
              String(data.assignedWard ?? '').trim() ||
              String(data.area ?? '').trim() ||
              String(data.streetAddress ?? '').trim() ||
              'Unassigned Ward';

            setResult({
              id: snap.id,
              title: String(data.title ?? 'Civic Complaint'),
              description: String(data.description ?? ''),
              citizen: String(data.citizenName ?? data.citizenUid ?? 'Citizen').slice(0, 28),
              citizenPhone: String(data.citizenPhone ?? data.phoneNumber ?? '—'),
              citizenUid: String(data.citizenUid ?? ''),
              ward,
              department: String(data.assignedDepartment ?? '').trim() || mapCategoryToDept(category),
              category,
              priority: isUrgent ? 'Critical' : category === 'water_supply' || category === 'drainage' ? 'High' : 'Medium',
              status: mapFirestoreStatus(String(data.status ?? 'submitted')),
              assignedWorker: String(data.assignedWorker ?? ''),
              verifiedBy: typeof data.verifiedBy === 'string' ? data.verifiedBy : undefined,
              duplicateOf: typeof data.duplicateOf === 'string' ? data.duplicateOf : undefined,
              resolutionEvidencePath:
                typeof data.resolutionEvidencePath === 'string' ? data.resolutionEvidencePath : undefined,
              resolutionNotes: typeof data.resolutionNotes === 'string' ? data.resolutionNotes : undefined,
              citizenConfirmed: Boolean(data.citizenConfirmed),
              citizenFeedback: typeof data.citizenFeedback === 'string' ? data.citizenFeedback : undefined,
              time: dt.label,
              createdAtMs: dt.ms,
              latitude: typeof data.latitude === 'number' ? data.latitude : undefined,
              longitude: typeof data.longitude === 'number' ? data.longitude : undefined,
              imagePath: typeof data.imagePath === 'string' ? data.imagePath : undefined,
            });
            setLoading(false);
            return;
          }
          setResult(null);
          setErrorMsg(
            `No complaint found with Tracking ID "${clean}". Double-check the ID from your CivicConnect receipt.`,
          );
        } catch (err: unknown) {
          const msg = err instanceof Error ? err.message : String(err);
          setResult(null);
          if (msg.toLowerCase().includes('permission') || !isSignedIn) {
            setNeedsSignIn(true);
            setErrorMsg('Sign in with your Phone Number (OTP) to fetch live Firestore status for this Tracking ID.');
          } else {
            setErrorMsg(`Unable to look up complaint: ${msg}`);
          }
        } finally {
          setLoading(false);
        }
        return;
      }

      setResult(null);
      setErrorMsg(`No complaint found with Tracking ID "${clean}".`);
      setLoading(false);
    },
    [rows, isSignedIn],
  );

  useEffect(() => {
    const q = initialQuery.trim();
    if (!q) return;
    let cancelled = false;
    Promise.resolve().then(() => {
      if (cancelled) return;
      setInput(q);
      void runLookup(q);
    });
    return () => {
      cancelled = true;
    };
  }, [initialQuery, runLookup]);

  useEffect(() => {
    let active = true;
    const rid = result?.id;
    const imgPath = result?.imagePath;
    if (storage && rid && imgPath) {
      getDownloadURL(ref(storage, imgPath))
        .then((url) => {
          if (active) setLoadedPhoto({ id: rid, url });
        })
        .catch(() => {
          if (active) setLoadedPhoto(null);
        });
    }
    const resPath = result?.resolutionEvidencePath;
    if (storage && rid && resPath) {
      getDownloadURL(ref(storage, resPath))
        .then((url) => {
          if (active) setLoadedResPhoto({ id: rid, url });
        })
        .catch(() => {
          if (active) setLoadedResPhoto(null);
        });
    }
    return () => {
      active = false;
    };
  }, [result]);

  const stageIndex =
    result?.status === 'Confirmed'
      ? 5
      : result?.status === 'Resolved'
        ? 4
        : result?.status === 'In Progress'
          ? 3
          : result?.status === 'Assigned'
            ? 2
            : result?.status === 'Verified'
              ? 1
              : 0;

  const stages = [
    { label: 'Registered & AI Triaged', desc: 'Logged in Firestore; CivicAI classified category & priority' },
    { label: 'Verified by Authority', desc: 'Reviewed & validated on the Authority Dashboard' },
    { label: 'Assigned to Department', desc: 'Dispatched to responsible municipal department / field worker' },
    { label: 'Field Work In Progress', desc: 'Department field team actively resolving the issue' },
    { label: 'Resolved (+ Evidence)', desc: 'Issue fixed with field resolution notes / photo evidence' },
    { label: 'Citizen Confirmed', desc: 'Citizen reviewed evidence and confirmed resolution' },
  ];

  const formattedCode = result ? `MUNI-KA-TKT-${result.id.slice(0, 8).toUpperCase()}` : '';

  return (
    <div className="track-page">
      <section className="panel track-search-panel">
        <div className="track-search-head">
          <div>
            <h2>Track Your Civic Complaint</h2>
            <p>
              Paste the Tracking ID from your CivicConnect mobile app receipt (e.g. Firestore ID or{' '}
              <code>MUNI-KA-TKT-...</code>) to check live status.
            </p>
          </div>
        </div>
        <form
          className="track-search-form"
          onSubmit={(e) => {
            e.preventDefault();
            void runLookup(input);
          }}
        >
          <div className="track-input-wrap">
            <Search size={17} />
            <input
              value={input}
              onChange={(e) => setInput(e.target.value)}
              placeholder="Enter Tracking ID (e.g. CC-2026-00142 or Firestore Ticket ID)"
            />
            {input && (
              <button
                type="button"
                className="track-clear-btn"
                onClick={() => {
                  setInput('');
                  setResult(null);
                  setErrorMsg('');
                  setNeedsSignIn(false);
                }}
              >
                <X size={14} />
              </button>
            )}
          </div>
          <button type="submit" className="btn-primary track-submit-btn" disabled={loading || !input.trim()}>
            <Search size={15} /> {loading ? 'Searching...' : 'Track Status'}
          </button>
        </form>

        {rows.length > 0 && (
          <div className="track-recent-row">
            <span>Quick lookup:</span>
            {rows.slice(0, 4).map((r) => (
              <button
                key={r.id}
                type="button"
                className="track-chip"
                onClick={() => {
                  setInput(r.id);
                  void runLookup(r.id);
                }}
              >
                {r.id}
              </button>
            ))}
          </div>
        )}
      </section>

      {errorMsg && (
        <section className="panel track-alert-card">
          <AlertCircle size={20} />
          <div className="track-alert-body">
            <b>{needsSignIn ? 'Phone OTP Sign-In Required' : 'Ticket Not Found'}</b>
            <p>{errorMsg}</p>
            {needsSignIn && (
              <button className="btn-primary" style={{ marginTop: 10 }} onClick={onGoLogin}>
                <LogIn size={14} /> Sign in with Phone OTP
              </button>
            )}
          </div>
        </section>
      )}

      {result && (
        <section className="panel track-receipt-card">
          <div className="track-receipt-top">
            <div>
              <div className="track-receipt-eyebrow">OFFICIAL MUNICIPAL GRIEVANCE RECEIPT</div>
              <h3>{result.title}</h3>
              <div className="track-id-badges">
                <span className="track-id-pill">{formattedCode}</span>
                <span className="track-id-raw">Web ID: {result.id}</span>
              </div>
            </div>
            <div className="track-status-col">
              <span className={`status ${slug(result.status)}`}>{result.status}</span>
              <span className={`priority ${result.priority.toLowerCase()}`}>
                <i /> {result.priority} Priority
              </span>
            </div>
          </div>

          <div className="track-stepper">
            {stages.map((st, idx) => {
              const done = idx <= stageIndex;
              const current = idx === stageIndex;
              return (
                <div key={st.label} className={`track-step ${done ? 'done' : ''} ${current ? 'current' : ''}`}>
                  <div className="track-step-dot">
                    {done ? <CheckCircle2 size={16} /> : <span>{idx + 1}</span>}
                  </div>
                  <div className="track-step-text">
                    <b>{st.label}</b>
                    <small>{st.desc}</small>
                  </div>
                </div>
              );
            })}
          </div>

          <div className="track-details-grid">
            <div className="track-detail-item">
              <span>Department</span>
              <b>{result.department}</b>
            </div>
            <div className="track-detail-item">
              <span>Ward / Location</span>
              <b>{result.ward}</b>
            </div>
            <div className="track-detail-item">
              <span>Registered On</span>
              <b>{result.time}</b>
            </div>
            <div className="track-detail-item">
              <span>Citizen</span>
              <b>{result.citizen}</b>
            </div>
          </div>

          {result.description && (
            <div className="track-desc-box">
              <span>Description</span>
              <p>{result.description}</p>
            </div>
          )}

          {photoUrl && (
            <div className="track-photo-box">
              <span>Submitted Evidence Photo</span>
              <img src={photoUrl} alt="Complaint evidence" />
            </div>
          )}

          {(resPhotoUrl || result.resolutionNotes) && (
            <div
              className="track-desc-box"
              style={{
                background: 'rgba(16, 185, 129, 0.08)',
                border: '1px solid rgba(16, 185, 129, 0.25)',
              }}
            >
              <span style={{ color: '#065f46' }}>Department Resolution Evidence</span>
              {resPhotoUrl && (
                <img
                  src={resPhotoUrl}
                  alt="Resolution evidence"
                  style={{ width: '100%', maxHeight: 220, objectFit: 'cover', borderRadius: 10, margin: '8px 0' }}
                />
              )}
              {result.resolutionNotes && <p>{result.resolutionNotes}</p>}
            </div>
          )}

          {result.status === 'Resolved' && onConfirmResolution && (
            <div
              className="track-desc-box"
              style={{
                background: '#f5efe6',
                border: '1px solid rgba(139, 94, 60, 0.25)',
              }}
            >
              <span>Citizen Confirmation (Final Step)</span>
              <p style={{ marginBottom: 8 }}>
                The municipal field team marked this issue as <b>Resolved</b>. Please confirm whether the issue is fixed.
              </p>
              <input
                value={confirmFeedback}
                onChange={(e) => setConfirmFeedback(e.target.value)}
                placeholder="Optional feedback (e.g., Road patched cleanly, thank you!)"
                style={{
                  width: '100%',
                  padding: '8px 10px',
                  borderRadius: 8,
                  border: '1px solid var(--line)',
                  marginBottom: 10,
                  fontSize: 13,
                }}
              />
              <div style={{ display: 'flex', gap: 10, flexWrap: 'wrap' }}>
                <button
                  type="button"
                  className="btn-primary"
                  disabled={confirmBusy}
                  onClick={async () => {
                    setConfirmBusy(true);
                    await onConfirmResolution(result.id, true, confirmFeedback);
                    setResult({
                      ...result,
                      status: 'Confirmed',
                      citizenConfirmed: true,
                      citizenFeedback: confirmFeedback,
                    });
                    setConfirmFeedback('');
                    setConfirmBusy(false);
                  }}
                >
                  <CheckCircle2 size={14} /> Confirm Fixed &amp; Close
                </button>
                <button
                  type="button"
                  className="btn-outline"
                  disabled={confirmBusy}
                  onClick={async () => {
                    setConfirmBusy(true);
                    await onConfirmResolution(result.id, false, confirmFeedback);
                    setResult({
                      ...result,
                      status: 'In Progress',
                      citizenConfirmed: false,
                      citizenFeedback: confirmFeedback,
                    });
                    setConfirmFeedback('');
                    setConfirmBusy(false);
                  }}
                >
                  Reopen Issue
                </button>
              </div>
            </div>
          )}

          {result.status === 'Confirmed' && (
            <div
              className="track-desc-box"
              style={{
                background: 'rgba(16, 185, 129, 0.1)',
                border: '1px solid rgba(16, 185, 129, 0.3)',
              }}
            >
              <span style={{ color: '#065f46' }}>Resolution Confirmed by Citizen</span>
              <p>
                {result.citizenFeedback
                  ? `Citizen Feedback: "${result.citizenFeedback}"`
                  : 'This grievance has been confirmed resolved and closed.'}
              </p>
            </div>
          )}

          <div className="track-receipt-actions">
            {result.latitude != null && result.longitude != null && (
              <a
                className="btn-outline"
                href={`https://www.google.com/maps/search/?api=1&query=${result.latitude},${result.longitude}`}
                target="_blank"
                rel="noreferrer"
              >
                <ExternalLink size={14} /> View Location on Google Maps
              </a>
            )}
            <button className="btn-primary" onClick={() => onSelect(result)}>
              <FileText size={14} /> Open Full Grievance Drawer
            </button>
          </div>
        </section>
      )}

      {!result && !errorMsg && !loading && !searchedId && (
        <section className="panel track-empty-guide">
          <ShieldCheck size={28} />
          <h3>How to Track a Complaint Raised in the App</h3>
          <p>
            After submitting a complaint in the CivicConnect Android app, you receive an official{' '}
            <b>Municipal E-Ticket Receipt</b> with your unique Tracking ID. Copy that ID or tap{' '}
            <b>&ldquo;Track Live Status on Web Portal&rdquo;</b> to view real-time municipal updates here.
          </p>
        </section>
      )}
    </div>
  );
}
