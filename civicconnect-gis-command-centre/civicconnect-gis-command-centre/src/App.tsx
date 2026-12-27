import { lazy, Suspense, useEffect, useMemo, useState } from 'react';
import type { FormEvent, ReactNode } from 'react';
import {
  AlertCircle,
  AlertTriangle,
  ArrowRight,
  Bell,
  Building2,
  Camera,
  CheckCircle2,
  ChevronDown,
  ClipboardList,
  Clock3,
  Download,
  ExternalLink,
  FileSpreadsheet,
  FileText,
  Filter,
  Gauge,
  Globe2,
  Layers3,
  LogIn,
  LogOut,
  MapPin,
  Menu,
  Navigation,
  Plus,
  Search,
  ShieldCheck,
  Sparkles,
  UserCircle2,
  Users,
  Wrench,
  X,
} from 'lucide-react';
import {
  Area,
  AreaChart,
  Bar,
  BarChart,
  CartesianGrid,
  Cell,
  Pie,
  PieChart,
  ResponsiveContainer,
  Tooltip,
  XAxis,
  YAxis,
} from 'recharts';
import {
  onAuthStateChanged,
  signInWithEmailAndPassword,
  signOut,
  type User,
} from 'firebase/auth';
import {
  addDoc,
  arrayUnion,
  collection,
  doc,
  getDoc,
  onSnapshot,
  query as fsQuery,
  serverTimestamp,
  setDoc,
  updateDoc,
  where,
} from 'firebase/firestore';
import { getDownloadURL, ref, uploadBytes } from 'firebase/storage';
import MapPanel, { type MapPoint } from './MapPanel';
import { auth, db, firebaseConfigured, storage } from './firebase';
import { CountUp, SpotlightCard } from './components/ReactBits';
import {
  detectDuplicateComplaint,
  dispatchStatusNotification,
  runAiTriage,
} from './services/civicBackend';
import { safeCsvCell, sanitizeText, type AppRole } from './utils/security';
import {
  FIELD_WORKERS,
  SEED_ISSUES as seed,
  formatDate,
  mapCategoryToDept,
  mapDeptLabelToCategory,
  mapFirestoreStatus,
  mapUiStatusToFirestore,
  slug,
  type Issue,
  type IssueStatus,
  type Page,
  type Priority,
} from './types/civic';

import AiChatPanel from './components/AiChatPanel';

const LandingPage = lazy(() => import('./pages/LandingPage'));
const LoginPage = lazy(() => import('./pages/LoginPage'));
const TrackPage = lazy(() => import('./pages/TrackPage'));
const AdminCsvPage = lazy(() => import('./pages/AdminCsvPage'));
const ProfilePage = lazy(() => import('./pages/ProfilePage'));
const NotificationsPage = lazy(() => import('./pages/NotificationsPage'));

const chartData = [
  { d: 'Mon', r: 42, s: 28 },
  { d: 'Tue', r: 57, s: 39 },
  { d: 'Wed', r: 45, s: 35 },
  { d: 'Thu', r: 68, s: 46 },
  { d: 'Fri', r: 59, s: 51 },
  { d: 'Sat', r: 47, s: 40 },
  { d: 'Sun', r: 63, s: 55 },
];

function getNavItemsForRole(role: AppRole): [Page, typeof MapPin, string][] {
  if (role === 'citizen') {
    return [
      ['Track Complaint', Search, 'Track by ID'],
      ['Field Reporting', Camera, 'File Complaint'],
      ['Profile', UserCircle2, 'My Profile'],
    ];
  }
  if (role === 'officer') {
    return [
      ['Overview', Gauge, 'Officer Overview'],
      ['Complaints', ClipboardList, 'Assign Workers'],
      ['Track Complaint', Search, 'Track by ID'],
      ['GIS Performance', Globe2, 'GIS Map'],
      ['Profile', UserCircle2, 'Officer Profile'],
    ];
  }
  return [
    ['Overview', Gauge, 'Admin Overview'],
    ['Complaints', FileText, 'All Complaints'],
    ['Admin CSV', FileSpreadsheet, 'Full CSV Reports'],
    ['GIS Performance', Globe2, 'GIS Intelligence'],
    ['Field Reporting', Camera, 'File Complaint'],
    ['Departments', Building2, 'Departments'],
    ['Officers', Users, 'Personnel'],
    ['Track Complaint', Search, 'Track by ID'],
    ['Profile', UserCircle2, 'Admin Profile'],
  ];
}

function loadJsonStorage<T>(key: string, fallback: T): T {
  try {
    const raw = window.localStorage.getItem(key);
    if (!raw) return fallback;
    return JSON.parse(raw) as T;
  } catch {
    return fallback;
  }
}

function getInitialTrackParam(): string {
  try {
    return new URLSearchParams(window.location.search).get('track')?.trim() ?? '';
  } catch {
    return '';
  }
}

function App() {
  const initialTrack = useMemo(() => getInitialTrackParam(), []);
  const savedStaffSession = useMemo(() => loadJsonStorage<boolean>('cc_staff_session_v1', false), []);
  const [view, setView] = useState<'landing' | 'login' | 'dashboard'>(() =>
    initialTrack || savedStaffSession ? 'dashboard' : 'landing',
  );
  const [role, setRole] = useState<AppRole>(() => {
    try {
      const saved = window.localStorage.getItem('cc_portal_role');
      if (saved === 'officer' || saved === 'admin' || saved === 'citizen') return saved;
    } catch {
      // ignore
    }
    return 'citizen';
  });
  const [page, setPage] = useState<Page>(() => {
    if (initialTrack) return 'Track Complaint';
    if (savedStaffSession) {
      const saved = window.localStorage.getItem('cc_portal_role');
      if (saved === 'officer') return 'Complaints';
      if (saved === 'admin') return 'Overview';
    }
    return 'Track Complaint';
  });
  const [mobileNav, setMobileNav] = useState(false);
  const [aiOpen, setAiOpen] = useState(false);
  const [rows, setRows] = useState<Issue[]>(() => {
    const cached = loadJsonStorage<Issue[]>('cc_saved_complaints_v1', []);
    return cached.length > 0 ? cached : seed;
  });
  const [search, setSearch] = useState('');
  const [statusFilter, setStatusFilter] = useState('All');
  const [trackQuery, setTrackQuery] = useState(() => initialTrack);
  const [sidebarTrackInput, setSidebarTrackInput] = useState(() => initialTrack);
  const [readNotifIds, setReadNotifIds] = useState<string[]>(() =>
    loadJsonStorage<string[]>('cc_read_notifs_v1', []),
  );
  const [selected, setSelected] = useState<Issue | null>(null);
  const [loadedImage, setLoadedImage] = useState<{ id: string; url: string } | null>(null);
  const selectedImageUrl = selected && loadedImage?.id === selected.id ? loadedImage.url : null;
  const [loadedResImage, setLoadedResImage] = useState<{ id: string; url: string } | null>(null);
  const selectedResImageUrl = selected && loadedResImage?.id === selected.id ? loadedResImage.url : null;
  const [resNotes, setResNotes] = useState('');
  const [resEvidenceFile, setResEvidenceFile] = useState<File | null>(null);
  const [toast, setToast] = useState('');
  const [form, setForm] = useState({
    category: 'Road / Infrastructure',
    ward: 'Ward 14',
    priority: 'Medium',
    description: '',
    address: '',
  });
  const [photoFile, setPhotoFile] = useState<File | null>(null);
  const [photoPreview, setPhotoPreview] = useState<string | null>(null);
  const [submitted, setSubmitted] = useState(false);
  const [submittingReport, setSubmittingReport] = useState(false);
  const [fieldError, setFieldError] = useState('');
  const [lastFiledId, setLastFiledId] = useState('');
  const [draftPin, setDraftPin] = useState<{ lat: number; lng: number } | null>(null);

  // Profile state shared across all 3 role dashboards (persisted locally + Firestore)
  const [profile, setProfile] = useState(() =>
    loadJsonStorage('cc_saved_profile_v1', {
      name: '',
      ward: 'Ward 14',
      department: 'Roads & Infrastructure',
      badgeId: '',
    }),
  );

  // Firebase Auth & Sync state
  const [user, setUser] = useState<User | null>(null);
  const [staffSession, setStaffSession] = useState<boolean>(() => savedStaffSession);
  const isSignedInSession = Boolean(user) || staffSession;
  const [authReady, setAuthReady] = useState(!firebaseConfigured || !auth);
  const [isLiveSynced, setIsLiveSynced] = useState(false);
  const [showSignIn, setShowSignIn] = useState(false);
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [authBusy, setAuthBusy] = useState(false);
  const [updatingStatus, setUpdatingStatus] = useState(false);

  const navItems = useMemo(() => getNavItemsForRole(role), [role]);

  const notify = (s: string) => {
    setToast(s);
    window.setTimeout(() => setToast(''), 4500);
  };

  // Persist complaints, profile, and read notifications to localStorage automatically
  useEffect(() => {
    try {
      window.localStorage.setItem('cc_saved_complaints_v1', JSON.stringify(rows.slice(0, 100)));
    } catch {
      // ignore storage quota errors
    }
  }, [rows]);

  useEffect(() => {
    try {
      window.localStorage.setItem('cc_saved_profile_v1', JSON.stringify(profile));
    } catch {
      // ignore
    }
  }, [profile]);

  useEffect(() => {
    try {
      window.localStorage.setItem('cc_read_notifs_v1', JSON.stringify(readNotifIds));
    } catch {
      // ignore
    }
  }, [readNotifIds]);

  // Subscribe to Firebase Auth
  useEffect(() => {
    if (!auth) return;
    const unsub = onAuthStateChanged(auth, (u) => {
      setUser(u);
      setAuthReady(true);
      if (u) {
        setView('dashboard');
      } else {
        setIsLiveSynced(false);
      }
    });
    return () => unsub();
  }, []);

  // Load user profile from Firestore when signed in
  useEffect(() => {
    if (!db || !user) return;
    getDoc(doc(db, 'users', user.uid))
      .then((snap) => {
        if (snap.exists()) {
          const d = snap.data();
          setProfile({
            name: String(d.displayName ?? d.name ?? user.displayName ?? ''),
            ward: String(d.ward ?? 'Ward 14'),
            department: String(d.department ?? 'Roads & Infrastructure'),
            badgeId: String(d.badgeId ?? ''),
          });
        }
      })
      .catch(() => { });
  }, [user]);

  // Subscribe to Cloud Firestore complaints
  useEffect(() => {
    if (!db || !user) return;
    const firestore = db;

    const handleSnapshot = (snap: { docs: Array<{ id: string; data: () => Record<string, unknown> }> }) => {
      const mapped: Issue[] = snap.docs.map((d) => {
        const data = d.data();
        const dt = formatDate(data.createdAt);
        const category = String(data.category ?? 'other');
        const isUrgent = Boolean(data.isUrgent);
        const ward =
          String(data.assignedWard ?? '').trim() ||
          String(data.area ?? '').trim() ||
          String(data.streetAddress ?? '').trim() ||
          'Unassigned Ward';

        return {
          id: d.id,
          title: String(data.title ?? 'Civic Complaint'),
          description: String(data.description ?? ''),
          citizen: String(data.citizenName ?? data.citizenUid ?? 'Citizen').slice(0, 28),
          citizenPhone: String(data.citizenPhone ?? data.phoneNumber ?? 'â€”'),
          citizenUid: String(data.citizenUid ?? ''),
          ward,
          department: String(data.assignedDepartment ?? '').trim() || mapCategoryToDept(category),
          category,
          priority: isUrgent ? 'Critical' : category === 'water_supply' || category === 'drainage' ? 'High' : 'Medium',
          status: mapFirestoreStatus(String(data.status ?? 'submitted')),
          assignedWorker: String(data.assignedWorker ?? ''),
          verifiedBy: typeof data.verifiedBy === 'string' ? data.verifiedBy : undefined,
          duplicateOf: typeof data.duplicateOf === 'string' ? data.duplicateOf : undefined,
          duplicateScore: typeof data.duplicateScore === 'number' ? data.duplicateScore : undefined,
          resolutionEvidencePath: typeof data.resolutionEvidencePath === 'string' ? data.resolutionEvidencePath : undefined,
          resolutionNotes: typeof data.resolutionNotes === 'string' ? data.resolutionNotes : undefined,
          citizenConfirmed: Boolean(data.citizenConfirmed),
          citizenFeedback: typeof data.citizenFeedback === 'string' ? data.citizenFeedback : undefined,
          time: dt.label,
          createdAtMs: dt.ms,
          latitude: typeof data.latitude === 'number' ? data.latitude : undefined,
          longitude: typeof data.longitude === 'number' ? data.longitude : undefined,
          imagePath: typeof data.imagePath === 'string' ? data.imagePath : undefined,
        };
      });
      mapped.sort((a, b) => b.createdAtMs - a.createdAtMs);
      setRows(mapped);
      setIsLiveSynced(true);
    };

    const allRef = collection(firestore, 'complaints');
    let fallbackUnsub: (() => void) | null = null;

    const unsub = onSnapshot(
      allRef,
      handleSnapshot,
      (err) => {
        if (err.code === 'permission-denied') {
          const ownQ = fsQuery(collection(firestore, 'complaints'), where('citizenUid', '==', user.uid));
          fallbackUnsub = onSnapshot(
            ownQ,
            (snap) => {
              handleSnapshot(snap);
              notify('Signed in as citizen (showing your own tickets). Assign staff role in users/{uid} for full admin view.');
            },
            (err2) => {
              setIsLiveSynced(false);
              notify(`Firestore error: ${err2.message}`);
            },
          );
        } else {
          setIsLiveSynced(false);
          notify(`Firestore error: ${err.message}`);
        }
      },
    );

    return () => {
      unsub();
      fallbackUnsub?.();
    };
  }, [user]);

  // Resolve evidence & resolution photo URLs from Firebase Storage
  useEffect(() => {
    let activeReq = true;
    const issueId = selected?.id;
    const imagePath = selected?.imagePath;
    if (storage && issueId && imagePath) {
      getDownloadURL(ref(storage, imagePath))
        .then((url) => {
          if (activeReq) setLoadedImage({ id: issueId, url });
        })
        .catch(() => {
          if (activeReq) setLoadedImage(null);
        });
    }
    const resPath = selected?.resolutionEvidencePath;
    if (storage && issueId && resPath) {
      getDownloadURL(ref(storage, resPath))
        .then((url) => {
          if (activeReq) setLoadedResImage({ id: issueId, url });
        })
        .catch(() => {
          if (activeReq) setLoadedResImage(null);
        });
    }
    return () => {
      activeReq = false;
    };
  }, [selected]);

  const filtered = useMemo(
    () =>
      rows.filter(
        (r) =>
          (statusFilter === 'All' || r.status === statusFilter) &&
          `${r.id} ${r.title} ${r.citizen} ${r.ward} ${r.department}`
            .toLowerCase()
            .includes(search.toLowerCase()),
      ),
    [rows, statusFilter, search],
  );

  const mapPoints = useMemo<MapPoint[]>(
    () =>
      rows
        .filter((r) => r.latitude != null && r.longitude != null)
        .map((r) => ({
          id: r.id,
          lat: r.latitude!,
          lng: r.longitude!,
          title: r.title,
          category: r.department,
          priority: r.priority,
          status: r.status,
        })),
    [rows],
  );

  const changeStatus = async (id: string, status: IssueStatus) => {
    const target = rows.find((r) => r.id === id);
    const actor = user?.phoneNumber ?? user?.email ?? (role === 'admin' ? 'Administrator' : 'Municipal Officer');

    // Optimistic UI update — 0ms response latency
    setRows((v) =>
      v.map((r) =>
        r.id === id
          ? { ...r, status, ...(status === 'Verified' ? { verifiedBy: actor } : {}) }
          : r,
      ),
    );
    setSelected((prev) =>
      prev && prev.id === id
        ? { ...prev, status, ...(status === 'Verified' ? { verifiedBy: actor } : {}) }
        : prev,
    );

    if (!db || !user || !isLiveSynced) {
      notify(`Ticket ${id} updated to "${status}".`);
      return;
    }

    const fsStatus = mapUiStatusToFirestore(status);
    try {
      await updateDoc(doc(db, 'complaints', id), {
        status: fsStatus,
        ...(status === 'Verified' ? { verifiedBy: actor, verifiedAt: serverTimestamp() } : {}),
        updatedAt: serverTimestamp(),
        statusHistory: arrayUnion({
          status: fsStatus,
          timestamp: new Date().toISOString(),
          note:
            status === 'Verified'
              ? `Verified by Authority Dashboard (${actor})`
              : `Status updated to ${status} via Authority Dashboard`,
          updatedBy: actor,
        }),
      });
      if (target) {
        void dispatchStatusNotification({
          complaintId: id,
          citizenUid: target.citizenUid,
          title: target.title,
          status,
          message:
            status === 'Verified'
              ? 'Your complaint has been verified by municipal authorities and queued for dispatch.'
              : `Your complaint status has been updated to "${status}".`,
          updatedBy: actor,
        });
      }
      notify(`Ticket ${id} updated to "${status}" & Citizen notified.`);
    } catch (e: unknown) {
      // Roll back optimistic state on error
      if (target) {
        setRows((v) => v.map((r) => (r.id === id ? target : r)));
        setSelected((prev) => (prev && prev.id === id ? target : prev));
      }
      notify(`Firestore update failed: ${e instanceof Error ? e.message : String(e)}`);
    }
  };

  const resolveWithEvidence = async (id: string, notes: string, evidenceFile: File | null) => {
    const target = rows.find((r) => r.id === id);
    const cleanNotes = sanitizeText(notes, 500) || 'Resolved by municipal field team.';
    const actor = user?.phoneNumber ?? user?.email ?? 'Municipal Field Team';

    if (!db || !user || !isLiveSynced) {
      setRows((v) =>
        v.map((r) =>
          r.id === id
            ? { ...r, status: 'Resolved', resolutionNotes: cleanNotes }
            : r,
        ),
      );
      setSelected((prev) =>
        prev && prev.id === id
          ? { ...prev, status: 'Resolved', resolutionNotes: cleanNotes }
          : prev,
      );
      setResNotes('');
      setResEvidenceFile(null);
      notify(`Ticket ${id} marked Resolved with resolution notes.`);
      return;
    }

    setUpdatingStatus(true);
    try {
      let evidencePath: string | undefined;
      if (evidenceFile && storage) {
        const ext = (evidenceFile.name.split('.').pop() || 'jpg').replace(/[^a-zA-Z0-9]/g, '').slice(0, 5) || 'jpg';
        evidencePath = `resolution_evidence/${id}/${Date.now()}.${ext}`;
        await uploadBytes(ref(storage, evidencePath), evidenceFile);
      }

      await updateDoc(doc(db, 'complaints', id), {
        status: 'resolved',
        resolutionNotes: cleanNotes,
        ...(evidencePath ? { resolutionEvidencePath: evidencePath } : {}),
        resolvedAt: serverTimestamp(),
        updatedAt: serverTimestamp(),
        statusHistory: arrayUnion({
          status: 'resolved',
          timestamp: new Date().toISOString(),
          note: evidencePath
            ? `Resolved with photo evidence: ${cleanNotes}`
            : `Resolved by Field Team: ${cleanNotes}`,
          updatedBy: actor,
        }),
      });

      if (target) {
        void dispatchStatusNotification({
          complaintId: id,
          citizenUid: target.citizenUid,
          title: target.title,
          status: 'Resolved',
          message: evidencePath
            ? `Resolved with photo evidence! Open Track Complaint to review & confirm.`
            : `Marked Resolved: ${cleanNotes}. Please review and confirm.`,
          updatedBy: actor,
        });
      }

      setSelected((prev) =>
        prev && prev.id === id
          ? {
            ...prev,
            status: 'Resolved',
            resolutionNotes: cleanNotes,
            ...(evidencePath ? { resolutionEvidencePath: evidencePath } : {}),
          }
          : prev,
      );
      setResNotes('');
      setResEvidenceFile(null);
      notify(`Ticket ${id} resolved with evidence & Citizen notified.`);
    } catch (e: unknown) {
      notify(`Resolution upload failed: ${e instanceof Error ? e.message : String(e)}`);
    } finally {
      setUpdatingStatus(false);
    }
  };

  const confirmResolution = async (id: string, confirmed: boolean, feedback: string) => {
    const target = rows.find((r) => r.id === id);
    const cleanFeedback = sanitizeText(feedback, 300);
    const nextStatus: IssueStatus = confirmed ? 'Confirmed' : 'In Progress';
    const fsStatus = confirmed ? 'closed' : 'in_progress';
    const actor = profile.name.trim() || user?.phoneNumber || 'Citizen';

    setRows((v) =>
      v.map((r) =>
        r.id === id
          ? { ...r, status: nextStatus, citizenConfirmed: confirmed, citizenFeedback: cleanFeedback }
          : r,
      ),
    );

    if (db && user) {
      try {
        await updateDoc(doc(db, 'complaints', id), {
          status: fsStatus,
          citizenConfirmed: confirmed,
          citizenFeedback: cleanFeedback,
          citizenConfirmedAt: serverTimestamp(),
          updatedAt: serverTimestamp(),
          statusHistory: arrayUnion({
            status: fsStatus,
            timestamp: new Date().toISOString(),
            note: confirmed
              ? `Citizen confirmed resolution${cleanFeedback ? `: ${cleanFeedback}` : ''}`
              : `Citizen reopened issue${cleanFeedback ? `: ${cleanFeedback}` : ''}`,
            updatedBy: actor,
          }),
        });
        if (target) {
          void dispatchStatusNotification({
            complaintId: id,
            citizenUid: target.citizenUid,
            title: target.title,
            status: nextStatus,
            message: confirmed
              ? 'Resolution confirmed by citizen. Ticket closed.'
              : 'Citizen requested follow-up; ticket reopened for field team.',
            updatedBy: actor,
          });
        }
      } catch (e: unknown) {
        notify(`Could not sync confirmation: ${e instanceof Error ? e.message : String(e)}`);
        return;
      }
    }

    notify(
      confirmed
        ? `Thank you! Ticket ${id} confirmed as resolved & closed.`
        : `Ticket ${id} reopened and routed back to the field team.`,
    );
  };

  const assignWorker = async (id: string, workerName: string) => {
    const cleanWorker = sanitizeText(workerName, 80);
    if (!cleanWorker) return;
    const target = rows.find((r) => r.id === id);

    // Optimistic UI update — instant response
    setRows((v) =>
      v.map((r) =>
        r.id === id
          ? { ...r, assignedWorker: cleanWorker, status: r.status === 'Pending' || r.status === 'Verified' ? 'Assigned' : r.status }
          : r,
      ),
    );
    setSelected((prev) =>
      prev && prev.id === id
        ? { ...prev, assignedWorker: cleanWorker, status: prev.status === 'Pending' || prev.status === 'Verified' ? 'Assigned' : prev.status }
        : prev,
    );

    if (!db || !user || !isLiveSynced) {
      notify(`Assigned "${cleanWorker}" to ticket ${id}.`);
      return;
    }

    try {
      await updateDoc(doc(db, 'complaints', id), {
        assignedWorker: cleanWorker,
        status: 'assigned',
        updatedAt: serverTimestamp(),
        statusHistory: arrayUnion({
          status: 'assigned',
          timestamp: new Date().toISOString(),
          note: `Assigned to worker: ${cleanWorker}`,
          updatedBy: user.phoneNumber ?? user.email ?? user.uid,
        }),
      });
      if (target) {
        void dispatchStatusNotification({
          complaintId: id,
          citizenUid: target.citizenUid,
          title: target.title,
          status: 'Assigned',
          message: `Assigned to ${cleanWorker}.`,
          updatedBy: user.phoneNumber ?? user.email ?? user.uid,
        });
      }
      notify(`Assigned "${cleanWorker}" to ticket ${id} & Citizen notified.`);
    } catch (e: unknown) {
      if (target) {
        setRows((v) => v.map((r) => (r.id === id ? target : r)));
        setSelected((prev) => (prev && prev.id === id ? target : prev));
      }
      notify(`Worker assignment failed: ${e instanceof Error ? e.message : String(e)}`);
    }
  };

  const exportAdminCsv = () => {
    if (role !== 'admin') {
      notify('Full CSV export is restricted to Administration accounts.');
      return;
    }
    const header = [
      'Tracking ID',
      'User Name',
      'Phone Number',
      'Complaint Title',
      'Department',
      'Ward',
      'Assigned Worker',
      'Priority',
      'Status',
      'Latitude',
      'Longitude',
      'Registered Time',
    ];
    const lines = [
      header.map(safeCsvCell).join(','),
      ...rows.map((r) =>
        [
          r.id,
          r.citizen,
          r.citizenPhone,
          r.title,
          r.department,
          r.ward,
          r.assignedWorker || 'Unassigned',
          r.priority,
          r.status,
          r.latitude ?? '',
          r.longitude ?? '',
          r.time,
        ]
          .map(safeCsvCell)
          .join(','),
      ),
    ];
    const blob = new Blob([lines.join('\n')], { type: 'text/csv;charset=utf-8;' });
    const url = URL.createObjectURL(blob);
    const a = document.createElement('a');
    a.href = url;
    a.download = `civicconnect-admin-full-complaints-${new Date().toISOString().slice(0, 10)}.csv`;
    a.click();
    URL.revokeObjectURL(url);
    notify(`Exported ${rows.length} full complaint record(s) with User Name & Phone Number.`);
  };

  const saveProfile = async (next: { name: string; ward: string; department: string; badgeId: string }) => {
    const clean = {
      name: sanitizeText(next.name, 80),
      ward: sanitizeText(next.ward, 40),
      department: sanitizeText(next.department, 60),
      badgeId: sanitizeText(next.badgeId, 30),
    };
    setProfile(clean);
    if (db && user) {
      try {
        await setDoc(
          doc(db, 'users', user.uid),
          {
            uid: user.uid,
            phoneNumber: user.phoneNumber ?? '',
            displayName: clean.name,
            ward: clean.ward,
            department: clean.department,
            badgeId: clean.badgeId,
            updatedAt: serverTimestamp(),
          },
          { merge: true },
        );
        notify('Profile saved to Cloud Firestore.');
        return;
      } catch (err: unknown) {
        notify(`Profile saved locally (Firestore: ${err instanceof Error ? err.message : String(err)})`);
        return;
      }
    }
    notify('Profile updated.');
  };

  const submitReport = async (e: FormEvent) => {
    e.preventDefault();
    setFieldError('');
    const desc = sanitizeText(form.description, 1000);
    if (desc.length < 15) {
      const msg = `Please enter at least 15 characters describing the issue (${desc.length}/15 entered).`;
      setFieldError(msg);
      notify(msg);
      return;
    }

    const rawTitle = desc.length > 65 ? `${desc.slice(0, 62)}...` : desc;
    const title = rawTitle.length < 5 ? `${rawTitle} issue` : rawTitle;
    const aiTriage = runAiTriage(desc);
    const category = mapDeptLabelToCategory(form.category) || aiTriage.suggestedCategory;
    const dupMatch = detectDuplicateComplaint(
      {
        description: desc,
        category,
        latitude: draftPin?.lat,
        longitude: draftPin?.lng,
        ward: form.ward,
      },
      rows,
    );
    const reporterName = profile.name.trim() || user?.displayName || user?.phoneNumber || 'Citizen User';
    const reporterPhone = user?.phoneNumber ?? '—';

    if (db && user) {
      setSubmittingReport(true);
      try {
        let uploadedImagePath: string | undefined;
        if (photoFile && storage) {
          const safeExt = (photoFile.name.split('.').pop() || 'jpg').replace(/[^a-zA-Z0-9]/g, '').slice(0, 5) || 'jpg';
          uploadedImagePath = `complaint_images/${user.uid}/${Date.now()}.${safeExt}`;
          await uploadBytes(ref(storage, uploadedImagePath), photoFile);
        }

        const payload: Record<string, unknown> = {
          citizenUid: user.uid,
          citizenName: reporterName,
          citizenPhone: reporterPhone,
          status: 'submitted',
          category,
          title,
          description: desc,
          isUrgent: form.priority === 'Critical' || form.priority === 'High' || aiTriage.priority === 'Critical',
          aiPriority: aiTriage.priority,
          aiConfidence: aiTriage.confidencePercent,
          ...(dupMatch ? { duplicateOf: dupMatch.complaintId, duplicateScore: dupMatch.score } : {}),
          locationSource: draftPin ? 'gps' : 'manual',
          streetAddress: sanitizeText(form.address, 200) || form.ward,
          area: form.ward,
          assignedWard: form.ward,
          assignedDepartment: form.category,
          createdAt: serverTimestamp(),
          updatedAt: serverTimestamp(),
          statusHistory: [
            {
              status: 'submitted',
              timestamp: new Date().toISOString(),
              note: dupMatch
                ? `Registered (AI flagged possible duplicate of ${dupMatch.complaintId})`
                : uploadedImagePath
                  ? 'Registered with geotagged photo via Web Portal'
                  : 'Registered via GIS Command Centre',
              updatedBy: user.phoneNumber ?? user.email ?? user.uid,
            },
          ],
        };
        if (draftPin) {
          payload.latitude = draftPin.lat;
          payload.longitude = draftPin.lng;
        }
        if (uploadedImagePath) {
          payload.imagePath = uploadedImagePath;
        }

        const docRef = await addDoc(collection(db, 'complaints'), payload);
        void dispatchStatusNotification({
          complaintId: docRef.id,
          citizenUid: user.uid,
          title,
          status: 'Pending',
          message: dupMatch
            ? `Registered & flagged as similar to ${dupMatch.complaintId}. Routed to ${form.category}.`
            : `Complaint registered & triaged by CivicAI (${aiTriage.priority} priority).`,
          updatedBy: 'CivicConnect Backend',
        });
        setLastFiledId(docRef.id);
        setSubmitted(true);
        setForm({ ...form, description: '', address: '' });
        setDraftPin(null);
        setPhotoFile(null);
        setPhotoPreview(null);
        notify(
          dupMatch
            ? `Complaint ${docRef.id} saved (AI noticed similar active ticket ${dupMatch.complaintId}).`
            : `Complaint ${docRef.id} saved to Cloud Firestore.`,
        );
        return;
      } catch (err: unknown) {
        const errMsg = `Firestore submit failed: ${err instanceof Error ? err.message : String(err)}`;
        setFieldError(errMsg);
        notify(errMsg);
        return;
      } finally {
        setSubmittingReport(false);
      }
    }

    const n: Issue = {
      id: `CC-2026-${String(143 + rows.length - seed.length).padStart(5, '0')}`,
      title,
      description: desc,
      citizen: reporterName,
      citizenPhone: reporterPhone,
      citizenUid: 'preview',
      ward: form.ward,
      department: form.category,
      category,
      priority: form.priority as Priority,
      status: 'Pending',
      assignedWorker: '',
      time: 'Just now',
      createdAtMs: Date.now(),
      latitude: draftPin?.lat ?? 16.5065,
      longitude: draftPin?.lng ?? 80.6485,
    };
    setRows((v) => [n, ...v]);
    setLastFiledId(n.id);
    setSubmitted(true);
    setForm({ ...form, description: '', address: '' });
    setDraftPin(null);
    setPhotoFile(null);
    setPhotoPreview(null);
    notify(`Complaint ${n.id} registered.`);
  };

  const handleSignIn = async (e: FormEvent) => {
    e.preventDefault();
    if (!auth) return;
    setAuthBusy(true);
    try {
      await signInWithEmailAndPassword(auth, email.trim(), password);
      setShowSignIn(false);
      setPassword('');
      notify('Connected to civiccoonect. Streaming live Firestore complaints.');
    } catch (err: unknown) {
      notify(err instanceof Error ? err.message : 'Firebase sign-in failed.');
    } finally {
      setAuthBusy(false);
    }
  };

  const handleSignOut = async () => {
    setStaffSession(false);
    setRole('citizen');
    try {
      window.localStorage.removeItem('cc_portal_role');
      window.localStorage.removeItem('cc_staff_session_v1');
    } catch {
      // ignore
    }
    if (auth && user) {
      await signOut(auth);
    }
    notify('Signed out securely.');
  };

  const selectById = (id: string) => {
    const found = rows.find((r) => r.id === id);
    if (found) setSelected(found);
  };

  if (view === 'landing') {
    return (
      <div key="landing-view" className="page-transition-enter">
        <Suspense fallback={<div className="empty">Loading CivicConnect...</div>}>
          <LandingPage
            onGoLogin={() => setView('login')}
            isSignedIn={Boolean(user)}
            liveCount={rows.length}
          />
        </Suspense>
      </div>
    );
  }

  if (view === 'login') {
    return (
      <div key="login-view" className="page-transition-enter">
        <Suspense fallback={<div className="empty">Loading Secure Portal...</div>}>
          <LoginPage
            onBackLanding={() => setView('landing')}
            onSuccess={(msg, nextRole) => {
              setRole(nextRole);
              setStaffSession(nextRole !== 'citizen');
              try {
                window.localStorage.setItem('cc_portal_role', nextRole);
                window.localStorage.setItem('cc_staff_session_v1', JSON.stringify(nextRole !== 'citizen'));
              } catch {
                // ignore
              }
              if (nextRole === 'citizen') setPage('Track Complaint');
              else if (nextRole === 'officer') setPage('Complaints');
              else setPage('Overview');
              notify(msg);
              setView('dashboard');
            }}
          />
        </Suspense>
      </div>
    );
  }

  return (
    <div className="app">
      <aside className={`sidebar ${mobileNav ? 'show' : ''}`}>
        <div className="brand">
          <div className="brand-symbol">
            <Globe2 size={21} />
          </div>
          <div>
            <b>CIVICCONNECT</b>
            <small>
              {role === 'admin'
                ? 'ADMINISTRATION PORTAL'
                : role === 'officer'
                  ? 'OFFICER DISPATCH PORTAL'
                  : 'CITIZEN PORTAL'}
            </small>
          </div>
          <button className="mobile-close" onClick={() => setMobileNav(false)}>
            <X size={17} />
          </button>
        </div>

        <form
          className="sidebar-track-box"
          onSubmit={(e) => {
            e.preventDefault();
            const q = sidebarTrackInput.trim();
            if (!q) {
              setPage('Track Complaint');
              setMobileNav(false);
              return;
            }
            setTrackQuery(q);
            setPage('Track Complaint');
            setMobileNav(false);
          }}
        >
          <label className="sidebar-track-label">QUICK TRACK BY ID</label>
          <div className="sidebar-track-row">
            <Search size={13} />
            <input
              value={sidebarTrackInput}
              onChange={(e) => setSidebarTrackInput(e.target.value)}
              placeholder="Paste Tracking ID..."
              aria-label="Quick track complaint by ID"
            />
            <button type="submit" title="Track complaint status">
              <ArrowRight size={13} />
            </button>
          </div>
        </form>

        <div className="nav-caption">MAIN MENU</div>
        {navItems.map(([p, Icon, label]) => (
          <button
            key={p}
            className={`nav-item ${page === p ? 'active' : ''}`}
            onClick={() => {
              setPage(p);
              setMobileNav(false);
            }}
          >
            <Icon size={17} />
            <span>{label}</span>
            {p === 'Complaints' && <em>{rows.filter((r) => r.status === 'Pending').length}</em>}
          </button>
        ))}

        <div className="sidebar-foot">
          <div className="help-box">
            <ShieldCheck size={16} />
            <b>{isLiveSynced ? 'Live App Sync Active' : 'Firebase Ready'}</b>
            <p>{user ? user.phoneNumber ?? user.email ?? user.uid : 'Sign in with Phone OTP for live complaints'}</p>
          </div>
          <div className="user-mini">
            <div className="user-avatar">
              {user?.phoneNumber
                ? user.phoneNumber.slice(-2)
                : role === 'admin'
                  ? 'AD'
                  : role === 'officer'
                    ? 'OF'
                    : 'CC'}
            </div>
            <div className="user-meta">
              <b>
                {user?.phoneNumber ??
                  (role === 'admin'
                    ? 'Municipal Admin'
                    : role === 'officer'
                      ? 'Field Officer'
                      : 'Guest Citizen')}
              </b>
              <small>
                {isLiveSynced
                  ? 'Live Firestore'
                  : staffSession
                    ? 'Access Key Verified'
                    : 'civiccoonect'}
              </small>
            </div>
          </div>
          <a
            href={import.meta.env.VITE_APK_DOWNLOAD_URL || '/CivicConnect-App.apk'}
            download="CivicConnect-App.apk"
            className="sidebar-auth-btn"
            style={{ textDecoration: 'none' }}
          >
            <Download size={15} />
            <span>Civic Connect App Download</span>
          </a>
          {isSignedInSession ? (
            <button
              className="sidebar-auth-btn signout"
              onClick={() => {
                handleSignOut();
                setView('landing');
              }}
            >
              <LogOut size={15} />
              <span>Sign out</span>
            </button>
          ) : (
            <button
              className="sidebar-auth-btn signin"
              onClick={() => {
                setMobileNav(false);
                setView('login');
              }}
            >
              <LogIn size={15} />
              <span>Sign in</span>
            </button>
          )}
        </div>
      </aside>

      {mobileNav && <div className="scrim" onClick={() => setMobileNav(false)} />}

      <main className="workspace-main">
        <header className="topbar">
          <div className="top-left">
            <button className="hamburger" onClick={() => setMobileNav(true)}>
              <Menu size={19} />
            </button>
            <div className="breadcrumbs">
              civiccoonect <span>/</span> <b>{page}</b>
            </div>
          </div>
          <div className="top-right">
            <button
              type="button"
              className={`btn-outline ${aiOpen ? 'active' : ''}`}
              onClick={() => setAiOpen((v) => !v)}
              title="Toggle CivicAI Assistant"
            >
              <Sparkles size={14} /> CivicAI
            </button>
            <button
              className={`top-icon ${page === 'Notifications' ? 'active' : ''}`}
              title="View notifications"
              onClick={() => setPage('Notifications')}
            >
              <Bell size={18} />
              {rows.some((r) => !readNotifIds.includes(r.id)) && <i className="notification-dot" />}
            </button>
            <a
              href={import.meta.env.VITE_APK_DOWNLOAD_URL || '/CivicConnect-App.apk'}
              download="CivicConnect-App.apk"
              className="btn-outline"
              style={{ textDecoration: 'none' }}
            >
              <Download size={14} /> Civic Connect App Download
            </a>
            {isSignedInSession ? (
              <button
                className="btn-outline"
                onClick={() => {
                  handleSignOut();
                  setView('landing');
                }}
              >
                <LogOut size={14} /> Sign out
              </button>
            ) : (
              <button className="btn-primary" onClick={() => setView('login')}>
                <LogIn size={14} /> Sign in
              </button>
            )}
          </div>
        </header>

        <div className="content">
          <div className="page-heading">
            <div>
              <div className="eyebrow">CIVIC GOVERNANCE / CIVICCOONECT</div>
              <h1>
                {page === 'Overview'
                  ? role === 'officer'
                    ? 'Officer Operations Dashboard'
                    : 'Administration Command Dashboard'
                  : page === 'Track Complaint'
                    ? 'Track Complaint by ID'
                    : page === 'Notifications'
                      ? 'Notifications Center'
                      : page === 'Admin CSV'
                        ? 'Full Complaint CSV Reports'
                        : page === 'Profile'
                          ? role === 'admin'
                            ? 'Administrator Profile'
                            : role === 'officer'
                              ? 'Field Officer Profile'
                              : 'Citizen Profile'
                          : page === 'GIS Performance'
                            ? 'GIS Performance & Ward Intelligence'
                            : page === 'Field Reporting'
                              ? 'File a Complaint (Geo-Tagged Photo)'
                              : page === 'Complaints' && role === 'officer'
                                ? 'Receive Complaints & Assign Workers'
                                : page}
              </h1>
              <p>
                {page === 'Overview'
                  ? 'Real-time municipal grievances synced directly from the CivicConnect mobile app and Cloud Firestore.'
                  : page === 'Track Complaint'
                    ? 'Enter your mobile E-Ticket Tracking ID to inspect live 4-stage resolution progress and photo evidence.'
                    : page === 'Notifications'
                      ? 'All live municipal complaint alerts, assignments, and resolution updates in one place.'
                      : page === 'Admin CSV'
                        ? 'Export the complete municipal complaint ledger including citizen User Name and Phone Number.'
                        : page === 'Profile'
                          ? 'Manage your account details, portal role credentials, and login rate-limit protection.'
                          : page === 'GIS Performance'
                            ? 'Geospatial distribution of GPS-verified citizen grievances.'
                            : page === 'Field Reporting'
                              ? 'Upload a geo-tagged photo, pin your GPS location, and get an instant Tracking ID receipt.'
                              : page === 'Complaints' && role === 'officer'
                                ? 'Inspect incoming citizen complaints and assign municipal field workers in real time.'
                                : 'Review and manage municipal service requests.'}
              </p>
            </div>
          </div>

          {authReady && !isSignedInSession && (
            <div className="demo-strip" onClick={() => setView('login')} style={{ cursor: 'pointer' }}>
              <AlertCircle size={16} />
              <div>
                <b>FIREBASE CONFIGURED (civiccoonect)</b>
                <span> Click here to sign in with Phone OTP and stream live complaints from the mobile app.</span>
              </div>
            </div>
          )}

          {toast && (
            <div className="toast">
              <CheckCircle2 size={16} />
              {toast}
              <button onClick={() => setToast('')}>
                <X size={14} />
              </button>
            </div>
          )}

          <div key={page} className="dash-page-enter">
            <Suspense fallback={<div className="empty">Loading module...</div>}>
              {page === 'Overview' && role !== 'citizen' && (
                <Overview rows={rows} isLive={isLiveSynced} onSelect={setSelected} onGo={setPage} />
              )}
              {page === 'Track Complaint' && (
                <TrackPage
                  initialQuery={trackQuery}
                  rows={rows}
                  isSignedIn={Boolean(user)}
                  onGoLogin={() => setView('login')}
                  onSelect={setSelected}
                  onConfirmResolution={confirmResolution}
                />
              )}
              {page === 'GIS Performance' && role !== 'citizen' && (
                <GISPage rows={rows} mapPoints={mapPoints} onSelectPoint={selectById} />
              )}
              {page === 'Field Reporting' && (
                <FieldPage
                  form={form}
                  setForm={setForm}
                  submit={submitReport}
                  submitting={submittingReport}
                  errorMsg={fieldError}
                  submitted={submitted}
                  lastFiledId={lastFiledId}
                  draftPin={draftPin}
                  setDraftPin={setDraftPin}
                  photoFile={photoFile}
                  photoPreview={photoPreview}
                  onSelectPhoto={(file) => {
                    setPhotoFile(file);
                    if (file) {
                      const url = URL.createObjectURL(file);
                      setPhotoPreview(url);
                    } else {
                      setPhotoPreview(null);
                    }
                  }}
                  onReset={() => {
                    setSubmitted(false);
                    setLastFiledId('');
                    setFieldError('');
                  }}
                  onTrackTicket={(id) => {
                    setTrackQuery(id);
                    setSidebarTrackInput(id);
                    setPage('Track Complaint');
                  }}
                  onNotify={notify}
                  mapPoints={mapPoints}
                  onSelectPoint={selectById}
                  rows={rows}
                />
              )}
              {page === 'Complaints' && role !== 'citizen' && (
                <ComplaintsPage
                  rows={filtered}
                  search={search}
                  setSearch={setSearch}
                  filter={statusFilter}
                  setFilter={setStatusFilter}
                  onSelect={setSelected}
                  onAssignWorker={assignWorker}
                  canAssign={role === 'officer' || role === 'admin'}
                />
              )}
              {page === 'Admin CSV' && role === 'admin' && (
                <AdminCsvPage rows={rows} onExportCsv={exportAdminCsv} onSelect={setSelected} />
              )}
              {page === 'Departments' && role === 'admin' && <DepartmentsPage rows={rows} />}
              {page === 'Officers' && role === 'admin' && <OfficersPage />}
              {page === 'Profile' && (
                <ProfilePage
                  role={role}
                  user={user}
                  profile={profile}
                  onSave={saveProfile}
                  onSignOut={() => {
                    handleSignOut();
                    setView('landing');
                  }}
                  onGoLogin={() => setView('login')}
                  complaintCount={rows.length}
                />
              )}
              {page === 'Notifications' && (
                <NotificationsPage
                  rows={rows}
                  readIds={readNotifIds}
                  onMarkRead={(id) =>
                    setReadNotifIds((prev) => (prev.includes(id) ? prev : [...prev, id]))
                  }
                  onMarkAllRead={() => setReadNotifIds(rows.map((r) => r.id))}
                  onInspect={(r) => {
                    setReadNotifIds((prev) => (prev.includes(r.id) ? prev : [...prev, r.id]));
                    setSelected(r);
                  }}
                  onTrack={(id) => {
                    setReadNotifIds((prev) => (prev.includes(id) ? prev : [...prev, id]));
                    setTrackQuery(id);
                    setSidebarTrackInput(id);
                    setPage('Track Complaint');
                  }}
                />
              )}
            </Suspense>
          </div>

          <footer className="app-footer">
            <span>Â© 2026 CivicConnect Â· GIS-based Municipal Service Platform</span>
            <span>
              <i /> {isLiveSynced ? 'Connected to civiccoonect' : 'Firebase ready Â· Sign in for live data'}
            </span>
          </footer>
        </div>
      </main>

      <AiChatPanel
        open={aiOpen}
        onClose={() => setAiOpen(false)}
        onToggle={() => setAiOpen((v) => !v)}
        rows={rows}
        onNavigate={(nextPage) => setPage(nextPage)}
      />

      {selected && (
        <div className="drawer-backdrop" onClick={() => setSelected(null)}>
          <aside className="drawer" onClick={(e) => e.stopPropagation()}>
            <div className="drawer-head">
              <div>
                <small>GRIEVANCE DETAILS</small>
                <h2>{selected.id}</h2>
              </div>
              <button className="top-icon" onClick={() => setSelected(null)}>
                <X size={18} />
              </button>
            </div>
            <span className={`status ${slug(selected.status)}`}>{selected.status}</span>
            {selected.duplicateOf && (
              <div
                style={{
                  marginTop: 8,
                  padding: '8px 10px',
                  borderRadius: 8,
                  background: '#fef3c7',
                  color: '#92400e',
                  fontSize: 12,
                  fontWeight: 600,
                }}
              >
                AI Duplicate Alert: Similar to ticket <code>{selected.duplicateOf}</code>
                {selected.duplicateScore ? ` (${Math.round(selected.duplicateScore * 100)}% match)` : ''}
              </div>
            )}
            <h3>{selected.title}</h3>
            {selected.description && <p style={{ fontSize: 13, opacity: 0.85, marginBottom: 10 }}>{selected.description}</p>}
            {selectedImageUrl && (
              <img
                src={selectedImageUrl}
                alt="Complaint evidence"
                style={{ width: '100%', maxHeight: 190, objectFit: 'cover', borderRadius: 10, marginBottom: 12 }}
              />
            )}
            {(selectedResImageUrl || selected.resolutionNotes) && (
              <div
                style={{
                  padding: 10,
                  borderRadius: 10,
                  background: 'rgba(16, 185, 129, 0.08)',
                  border: '1px solid rgba(16, 185, 129, 0.25)',
                  marginBottom: 12,
                }}
              >
                <div style={{ fontSize: 11, fontWeight: 700, color: '#065f46', marginBottom: 4 }}>
                  RESOLUTION EVIDENCE
                </div>
                {selectedResImageUrl && (
                  <img
                    src={selectedResImageUrl}
                    alt="Resolution evidence"
                    style={{ width: '100%', maxHeight: 150, objectFit: 'cover', borderRadius: 8, marginBottom: 6 }}
                  />
                )}
                {selected.resolutionNotes && (
                  <p style={{ fontSize: 12.5, margin: 0 }}>{selected.resolutionNotes}</p>
                )}
              </div>
            )}
            <div className="detail-list">
              {[
                ['Citizen', selected.citizen],
                ...(role !== 'citizen' ? [['Phone Number', selected.citizenPhone]] : []),
                ['Ward / Area', selected.ward],
                ['Department', selected.department],
                ...(selected.verifiedBy ? [['Verified By', selected.verifiedBy]] : []),
                ['Assigned Worker', selected.assignedWorker || 'Unassigned'],
                ['Priority', selected.priority],
                ...(selected.citizenConfirmed ? [['Citizen Confirmation', 'Confirmed Fixed']] : []),
                ['Reported', selected.time],
                ...(selected.latitude != null && selected.longitude != null
                  ? [['GPS', `${selected.latitude.toFixed(5)}, ${selected.longitude.toFixed(5)}`]]
                  : []),
              ].map(([a, b]) => (
                <div className="detail-row" key={a}>
                  <span>{a}</span>
                  <b>{b}</b>
                </div>
              ))}
            </div>
            {selected.latitude != null && selected.longitude != null && (
              <a
                className="btn-outline"
                style={{ width: '100%', justifyContent: 'center', marginBottom: 12, textDecoration: 'none' }}
                href={`https://www.google.com/maps/search/?api=1&query=${selected.latitude},${selected.longitude}`}
                target="_blank"
                rel="noreferrer"
              >
                <ExternalLink size={14} /> Open in Google Maps
              </a>
            )}
            {(role === 'officer' || role === 'admin') && (
              <>
                <h4>1. Verify &amp; Assign Field Team</h4>
                {selected.status === 'Pending' && (
                  <button
                    className="btn-primary full"
                    style={{ marginBottom: 10 }}
                    disabled={updatingStatus}
                    onClick={() => changeStatus(selected.id, 'Verified')}
                  >
                    <ShieldCheck size={15} /> Verify Complaint
                  </button>
                )}
                <div className="drawer-worker-box">
                  <select
                    value={selected.assignedWorker || ''}
                    disabled={updatingStatus}
                    onChange={(e) => {
                      if (e.target.value) assignWorker(selected.id, e.target.value);
                    }}
                  >
                    <option value="">Select worker to assign...</option>
                    {FIELD_WORKERS.map((w) => (
                      <option key={w} value={w}>
                        {w}
                      </option>
                    ))}
                  </select>
                </div>
                <h4>2. Update Workflow Status</h4>
                <div className="status-actions">
                  {(['Pending', 'Verified', 'Assigned', 'In Progress', 'Resolved'] as const).map((s) => (
                    <button
                      className="btn-outline"
                      key={s}
                      disabled={updatingStatus}
                      onClick={() => changeStatus(selected.id, s)}
                    >
                      Set {s}
                    </button>
                  ))}
                </div>
                <h4>3. Resolution Evidence (Photo + Notes)</h4>
                <div style={{ display: 'grid', gap: 8, marginTop: 6 }}>
                  <textarea
                    rows={2}
                    placeholder="Enter field resolution notes (e.g., pothole patched and compacted)..."
                    value={resNotes}
                    onChange={(e) => setResNotes(e.target.value)}
                    style={{ width: '100%', padding: 8, borderRadius: 8, border: '1px solid var(--line)', fontSize: 12.5 }}
                  />
                  <input
                    type="file"
                    accept="image/*"
                    onChange={(e) => setResEvidenceFile(e.target.files?.[0] ?? null)}
                    style={{ fontSize: 12 }}
                  />
                  <button
                    className="btn-primary full"
                    disabled={updatingStatus}
                    onClick={() => resolveWithEvidence(selected.id, resNotes, resEvidenceFile)}
                  >
                    <CheckCircle2 size={15} /> Mark Resolved with Evidence
                  </button>
                </div>
              </>
            )}
          </aside>
        </div>
      )}

      {showSignIn && (
        <div className="drawer-backdrop" onClick={() => setShowSignIn(false)}>
          <aside className="drawer" onClick={(e) => e.stopPropagation()}>
            <div className="drawer-head">
              <div>
                <small>FIREBASE AUTHENTICATION</small>
                <h2>Sign in to civiccoonect</h2>
              </div>
              <button className="top-icon" onClick={() => setShowSignIn(false)}>
                <X size={18} />
              </button>
            </div>
            <p className="drawer-note">
              Authenticate with your CivicConnect Firebase account to stream live mobile app tickets and GPS pins.
            </p>
            <form onSubmit={handleSignIn} className="report-form">
              <label>
                Email
                <input
                  type="email"
                  required
                  placeholder="admin@civicconnect.gov"
                  value={email}
                  onChange={(e) => setEmail(e.target.value)}
                />
              </label>
              <label>
                Password
                <input
                  type="password"
                  required
                  placeholder="Enter password"
                  value={password}
                  onChange={(e) => setPassword(e.target.value)}
                />
              </label>
              <button className="btn-primary full" type="submit" disabled={authBusy}>
                {authBusy ? 'Signing in...' : 'Sign in & Sync Firestore'}
              </button>
            </form>
          </aside>
        </div>
      )}
    </div>
  );
}

function Metric({
  title,
  value,
  caption,
  icon,
  tone,
  trend,
}: {
  title: string;
  value: string;
  caption: string;
  icon: ReactNode;
  tone: string;
  trend?: string;
}) {
  return (
    <div className="metric-card">
      <div className="metric-upper">
        <span>{title}</span>
        <span className={`metric-icon ${tone}`}>{icon}</span>
      </div>
      <strong>{value}</strong>
      <small>
        {trend && <b>{trend} </b>}
        {caption}
      </small>
    </div>
  );
}

function SectionTitle({ title, sub, action }: { title: string; sub?: string; action?: ReactNode }) {
  return (
    <div className="section-title">
      <div>
        <h2>{title}</h2>
        {sub && <p>{sub}</p>}
      </div>
      {action}
    </div>
  );
}

function Overview({
  rows,
  isLive,
  onSelect,
  onGo,
}: {
  rows: Issue[];
  isLive: boolean;
  onSelect: (r: Issue) => void;
  onGo: (p: Page) => void;
}) {
  const pendingCount = rows.filter((r) => r.status === 'Pending').length;
  const activeCount = rows.filter((r) => r.status === 'Assigned' || r.status === 'In Progress').length;
  const resolvedCount = rows.filter((r) => r.status === 'Resolved').length;
  const gpsCount = rows.filter((r) => r.latitude != null && r.longitude != null).length;
  const rate = rows.length ? Math.round((resolvedCount / rows.length) * 100) : 0;

  const liveWeeklyData = useMemo(() => {
    if (!isLive) return chartData;
    const days = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
    const now = new Date();
    const buckets: Array<{ d: string; key: string; r: number; s: number }> = [];
    for (let i = 6; i >= 0; i--) {
      const dt = new Date(now);
      dt.setDate(now.getDate() - i);
      const key = dt.toISOString().slice(0, 10);
      buckets.push({ d: days[dt.getDay()], key, r: 0, s: 0 });
    }
    rows.forEach((row) => {
      const key = new Date(row.createdAtMs).toISOString().slice(0, 10);
      const bucket = buckets.find((b) => b.key === key);
      if (bucket) {
        bucket.r += 1;
        if (row.status === 'Resolved') bucket.s += 1;
      }
    });
    return buckets.map(({ d, r, s }) => ({ d, r, s }));
  }, [isLive, rows]);

  const ringRadius = 56;
  const ringCircumference = 2 * Math.PI * ringRadius;
  const ringOffset = ringCircumference * (1 - rate / 100);

  const kpis = [
    {
      title: 'Total complaints',
      num: rows.length,
      caption: isLive ? 'Live Firestore records' : 'Sample preview',
      icon: <ClipboardList size={19} />,
      tone: 'blue',
      accent: '#065f46',
    },
    {
      title: 'Under process',
      num: pendingCount + activeCount,
      caption: `${pendingCount} pending Â· ${activeCount} active`,
      icon: <Clock3 size={19} />,
      tone: 'orange',
      accent: '#d97706',
    },
    {
      title: 'Resolved complaints',
      num: resolvedCount,
      caption: `${rate}% resolution rate`,
      icon: <CheckCircle2 size={19} />,
      tone: 'green',
      accent: '#16a34a',
    },
    {
      title: 'GPS-mapped tickets',
      num: gpsCount,
      caption: 'Ready for GIS map view',
      icon: <MapPin size={19} />,
      tone: 'violet',
      accent: '#0d9488',
    },
  ];

  const deptCounts = new Map<string, number>();
  rows.forEach((r) => deptCounts.set(r.department, (deptCounts.get(r.department) ?? 0) + 1));
  const palette = ['#065f46', '#16a34a', '#22c55e', '#0d9488'];
  const deptBars = Array.from(deptCounts.entries())
    .sort((a, b) => b[1] - a[1])
    .slice(0, 4)
    .map(([name, cnt], i) => ({
      name,
      cnt,
      pct: rows.length ? Math.round((cnt / rows.length) * 100) : 0,
      color: palette[i % palette.length],
    }));

  return (
    <>
      {/* 1. Redesigned Spotlight KPI Strip */}
      <div className="metrics-grid ov-kpi-grid">
        {kpis.map((x) => (
          <SpotlightCard key={x.title} className="metric-card ov-kpi-card">
            <div className="ov-kpi-strip" style={{ background: x.accent }} />
            <div className="metric-upper">
              <span>{x.title}</span>
              <span className={`metric-icon ${x.tone}`}>{x.icon}</span>
            </div>
            <strong>
              <CountUp to={x.num} duration={650} />
            </strong>
            <small>{x.caption}</small>
          </SpotlightCard>
        ))}
      </div>

      {/* 2. Activity AreaChart + Crisp SVG Service Performance Ring */}
      <div className="overview-grid">
        <section className="panel trend-panel">
          <SectionTitle
            title="Complaint activity"
            sub="Incoming vs. resolved municipal tickets Â· Last 7 days"
            action={
              <button className="small-select">
                Last 7 days <ChevronDown size={14} />
              </button>
            }
          />
          <div className="chart-legend ov-legend">
            <span>
              <i style={{ background: '#065f46' }} /> Received
            </span>
            <span>
              <i style={{ background: '#22c55e' }} /> Resolved
            </span>
          </div>
          <div className="linechart ov-chart">
            <ResponsiveContainer width="100%" height="100%">
              <AreaChart data={liveWeeklyData} margin={{ left: -16, right: 12, top: 14, bottom: 0 }}>
                <defs>
                  <linearGradient id="ovReceived" x1="0" y1="0" x2="0" y2="1">
                    <stop offset="0%" stopColor="#065f46" stopOpacity={0.28} />
                    <stop offset="100%" stopColor="#065f46" stopOpacity={0.01} />
                  </linearGradient>
                  <linearGradient id="ovResolved" x1="0" y1="0" x2="0" y2="1">
                    <stop offset="0%" stopColor="#22c55e" stopOpacity={0.28} />
                    <stop offset="100%" stopColor="#22c55e" stopOpacity={0.01} />
                  </linearGradient>
                </defs>
                <CartesianGrid strokeDasharray="3 4" vertical={false} stroke="var(--line)" />
                <XAxis dataKey="d" tickLine={false} axisLine={false} tick={{ fontSize: 12, fill: 'var(--muted)' }} />
                <YAxis tickLine={false} axisLine={false} tick={{ fontSize: 11, fill: 'var(--muted)' }} />
                <Tooltip
                  contentStyle={{
                    background: 'var(--panel)',
                    border: '1px solid var(--line)',
                    borderRadius: 12,
                    fontSize: 12.5,
                  }}
                />
                <Area type="monotone" dataKey="r" name="Received" stroke="#065f46" strokeWidth={2.8} fill="url(#ovReceived)" />
                <Area type="monotone" dataKey="s" name="Resolved" stroke="#22c55e" strokeWidth={2.8} fill="url(#ovResolved)" />
              </AreaChart>
            </ResponsiveContainer>
          </div>
        </section>

        <section className="panel response-panel">
          <SectionTitle title="Service performance" sub="Municipal resolution rate" />
          <div className="ov-ring-wrap">
            <svg width="144" height="144" viewBox="0 0 144 144" className="ov-ring-svg">
              <circle
                cx="72"
                cy="72"
                r={ringRadius}
                fill="none"
                stroke="rgba(6, 95, 70, 0.12)"
                strokeWidth="12"
              />
              <circle
                cx="72"
                cy="72"
                r={ringRadius}
                fill="none"
                stroke="url(#ovRingGrad)"
                strokeWidth="12"
                strokeLinecap="round"
                strokeDasharray={ringCircumference}
                strokeDashoffset={ringOffset}
                transform="rotate(-90 72 72)"
                className="ov-ring-progress"
              />
              <defs>
                <linearGradient id="ovRingGrad" x1="0%" y1="0%" x2="100%" y2="0%">
                  <stop offset="0%" stopColor="#22c55e" />
                  <stop offset="100%" stopColor="#065f46" />
                </linearGradient>
              </defs>
            </svg>
            <div className="ov-ring-center">
              <strong>{rate}%</strong>
              <span>Resolved</span>
            </div>
          </div>
          <div className="gauge-foot">
            <span>
              Target <b>90%</b>
            </span>
            <span>
              Current <b>{rate}%</b>
            </span>
          </div>
          <div className="performance-row">
            <span>Pending queue</span>
            <b>{pendingCount}</b>
          </div>
          <div className="performance-row">
            <span>Sync status</span>
            <b className="good">{isLive ? 'Live Firestore' : 'Preview Mode'}</b>
          </div>
        </section>
      </div>

      {/* 3. Recent Complaints + Crisp Department Breakdown */}
      <div className="overview-bottom">
        <section className="panel table-panel">
          <SectionTitle
            title="Recent complaints"
            sub={isLive ? 'Latest live grievances from mobile app' : 'Sample grievances Â· click any row to inspect'}
            action={
              <button className="text-action" onClick={() => onGo('Complaints')}>
                View all â†’
              </button>
            }
          />
          <IssueTable rows={rows.slice(0, 5)} onSelect={onSelect} />
        </section>

        <section className="panel category-panel">
          <SectionTitle title="Complaint category" sub="Share by municipal department" />
          <div className="ov-cat-list">
            {deptBars.map((d) => (
              <div className="ov-cat-item" key={d.name}>
                <div className="ov-cat-head">
                  <span>{d.name}</span>
                  <b>
                    {d.cnt} ticket{d.cnt === 1 ? '' : 's'} Â· {d.pct}%
                  </b>
                </div>
                <div className="bar">
                  <i style={{ width: `${d.pct}%`, background: d.color }} />
                </div>
              </div>
            ))}
          </div>
        </section>
      </div>
    </>
  );
}

function GISPage({
  rows,
  mapPoints,
  onSelectPoint,
}: {
  rows: Issue[];
  mapPoints: MapPoint[];
  onSelectPoint: (id: string) => void;
}) {
  const openCount = rows.filter((r) => r.status !== 'Resolved').length;
  const resolvedCount = rows.filter((r) => r.status === 'Resolved').length;

  const catCounts = new Map<string, number>();
  rows.forEach((r) => catCounts.set(r.department, (catCounts.get(r.department) ?? 0) + 1));
  const pieColors = ['#1b70bb', '#24a47a', '#e4a43d', '#8a72ba'];
  const pieData = Array.from(catCounts.entries())
    .slice(0, 4)
    .map(([n, v]) => ({ n, v }));

  const wardCounts = new Map<string, number>();
  rows.forEach((r) => wardCounts.set(r.ward, (wardCounts.get(r.ward) ?? 0) + 1));
  const wardBars = Array.from(wardCounts.entries())
    .slice(0, 6)
    .map(([name, value]) => ({ name, value }));

  return (
    <>
      <div className="metrics-grid compact-metrics">
        <Metric title="Total mapped grievances" value={String(mapPoints.length)} caption="With GPS coordinates" icon={<MapPin size={17} />} tone="blue" />
        <Metric title="Open issues" value={String(openCount)} caption="Require review or assignment" icon={<AlertTriangle size={17} />} tone="orange" />
        <Metric title="Resolved cases" value={String(resolvedCount)} caption="Verified and closed" icon={<CheckCircle2 size={17} />} tone="green" />
        <Metric title="Total records" value={String(rows.length)} caption="Synced tickets" icon={<Layers3 size={17} />} tone="violet" />
      </div>
      <div className="gis-layout">
        <section className="panel map-panel">
          <SectionTitle title="Municipal grievance map" sub="Click any marker to inspect ticket details" />
          <div className="map-legend">
            <span><i style={{ background: '#df514a' }} /> Critical</span>
            <span><i style={{ background: '#ee9a35' }} /> High</span>
            <span><i style={{ background: '#4288ca' }} /> Medium</span>
            <span><i style={{ background: '#36a579' }} /> Low / Resolved</span>
          </div>
          <MapPanel large points={mapPoints} onSelectPoint={onSelectPoint} />
        </section>
        <aside className="gis-side">
          <section className="panel">
            <SectionTitle title="Grievance distribution" sub="By department" />
            <div className="pie-area">
              <ResponsiveContainer width="100%" height="100%">
                <PieChart>
                  <Pie data={pieData} dataKey="v" nameKey="n" innerRadius={43} outerRadius={62} paddingAngle={3}>
                    {pieData.map((_, i) => (
                      <Cell key={i} fill={pieColors[i % pieColors.length]} />
                    ))}
                  </Pie>
                  <Tooltip />
                </PieChart>
              </ResponsiveContainer>
            </div>
          </section>
          <section className="panel">
            <SectionTitle title="Ward / Area volume" sub="Reports by area" />
            <div className="ward-bars">
              {wardBars.map((x, i) => (
                <div key={x.name}>
                  <span>{x.name}</span>
                  <div className="bar">
                    <i style={{ width: `${Math.min(100, x.value * 20)}%`, background: i % 2 ? '#23a77a' : '#287bc2' }} />
                  </div>
                  <b>{x.value}</b>
                </div>
              ))}
            </div>
          </section>
        </aside>
      </div>
      <section className="panel department-chart">
        <SectionTitle title="Department volume" sub="Complaints per department" />
        <div className="dept-chart">
          <ResponsiveContainer width="100%" height="100%">
            <BarChart data={pieData.map((x) => ({ name: x.n, value: x.v }))} margin={{ left: -20, right: 10, top: 5, bottom: 0 }}>
              <CartesianGrid strokeDasharray="3 4" vertical={false} stroke="var(--line)" />
              <XAxis dataKey="name" tickLine={false} axisLine={false} tick={{ fontSize: 10, fill: 'var(--muted)' }} />
              <YAxis tickLine={false} axisLine={false} tick={{ fontSize: 9, fill: 'var(--muted)' }} />
              <Tooltip />
              <Bar dataKey="value" name="Tickets" fill="#e2a338" radius={[4, 4, 0, 0]} />
            </BarChart>
          </ResponsiveContainer>
        </div>
      </section>
    </>
  );
}

function FieldPage({
  form,
  setForm,
  submit,
  submitting,
  errorMsg,
  submitted,
  lastFiledId,
  draftPin,
  setDraftPin,
  photoFile,
  photoPreview,
  onSelectPhoto,
  onReset,
  onTrackTicket,
  onNotify,
  mapPoints,
  onSelectPoint,
  rows,
}: {
  form: { category: string; ward: string; priority: string; description: string; address: string };
  setForm: (v: { category: string; ward: string; priority: string; description: string; address: string }) => void;
  submit: (e: FormEvent) => void;
  submitting: boolean;
  errorMsg: string;
  submitted: boolean;
  lastFiledId: string;
  draftPin: { lat: number; lng: number } | null;
  setDraftPin: (p: { lat: number; lng: number } | null) => void;
  photoFile: File | null;
  photoPreview: string | null;
  onSelectPhoto: (f: File | null) => void;
  onReset: () => void;
  onTrackTicket: (id: string) => void;
  onNotify: (msg: string) => void;
  mapPoints: MapPoint[];
  onSelectPoint: (id: string) => void;
  rows: Issue[];
}) {
  const [locating, setLocating] = useState(false);

  const detectGps = () => {
    if (!navigator.geolocation) {
      onNotify('Geolocation is not supported in this browser. Click directly on the map to drop a pin.');
      return;
    }
    setLocating(true);
    navigator.geolocation.getCurrentPosition(
      (pos) => {
        const lat = Number(pos.coords.latitude.toFixed(6));
        const lng = Number(pos.coords.longitude.toFixed(6));
        setDraftPin({ lat, lng });
        if (!form.address.trim()) {
          setForm({ ...form, address: `GPS (${lat.toFixed(4)}, ${lng.toFixed(4)})` });
        }
        setLocating(false);
        onNotify(`GPS location locked: ${lat.toFixed(4)}, ${lng.toFixed(4)}`);
      },
      (err) => {
        setLocating(false);
        onNotify(`Could not lock GPS (${err.message}). Click anywhere on the map to pin the location.`);
      },
      { enableHighAccuracy: true, timeout: 10000 },
    );
  };

  return (
    <>
      <div className="field-kpis">
        <div className="field-kpi orange-kpi">
          <div>
            <small>Open complaints</small>
            <b>{rows.filter((r) => r.status !== 'Resolved').length}</b>
          </div>
          <Wrench size={23} />
        </div>
        <div className="field-kpi red-kpi">
          <div>
            <small>Urgent attention</small>
            <b>{rows.filter((r) => r.priority === 'Critical').length}</b>
          </div>
          <AlertTriangle size={23} />
        </div>
        <div className="field-kpi green-kpi">
          <div>
            <small>Resolved</small>
            <b>{rows.filter((r) => r.status === 'Resolved').length}</b>
          </div>
          <CheckCircle2 size={23} />
        </div>
      </div>
      <div className="field-layout">
        <section className="panel field-map-panel">
          <SectionTitle
            title="Field issue locations"
            sub="Click any marker to inspect, or click anywhere on the map to pin a new field report"
            action={
              <button
                type="button"
                className="small-select"
                onClick={() => {
                  setDraftPin(null);
                  onNotify(`Showing ${mapPoints.length} live GPS pin(s) on map.`);
                }}
              >
                <Navigation size={13} /> Live pins ({mapPoints.length})
              </button>
            }
          />
          <MapPanel
            large
            points={mapPoints}
            onSelectPoint={onSelectPoint}
            draftPin={draftPin}
            onMapClick={(lat, lng) => {
              setDraftPin({ lat, lng });
              if (!form.address.trim() || form.address.startsWith('GPS (')) {
                setForm({ ...form, address: `GPS (${lat.toFixed(4)}, ${lng.toFixed(4)})` });
              }
              onNotify(`Pinned location on map: ${lat.toFixed(4)}, ${lng.toFixed(4)}`);
            }}
          />
          <div className="map-footnote">
            <span><i className="map-dot red-dot" /> Critical issue</span>
            <span><i className="map-dot amber-dot" /> High / Medium</span>
            <span><i className="map-dot green-dot" /> Low / Resolved</span>
          </div>
        </section>
        <section className="panel report-panel">
          <SectionTitle title="Register a field report" sub="Writes directly to Cloud Firestore when signed in" />

          {submitted && lastFiledId && (
            <div className="field-receipt">
              <div className="field-receipt-head">
                <CheckCircle2 size={18} />
                <b>Field Report Registered!</b>
              </div>
              <p>Tracking ID: <code>{lastFiledId}</code></p>
              <div className="field-receipt-btns">
                <button
                  type="button"
                  className="btn-primary"
                  onClick={() => onTrackTicket(lastFiledId)}
                >
                  <Search size={14} /> Track Status by ID
                </button>
                <button
                  type="button"
                  className="btn-outline"
                  onClick={() => {
                    navigator.clipboard?.writeText(lastFiledId);
                    onNotify(`Tracking ID ${lastFiledId} copied to clipboard.`);
                  }}
                >
                  Copy ID
                </button>
                <button type="button" className="btn-outline" onClick={onReset}>
                  New report
                </button>
              </div>
            </div>
          )}

          {errorMsg && (
            <div className="field-error">
              <AlertCircle size={15} />
              <span>{errorMsg}</span>
            </div>
          )}

          <form onSubmit={submit} className="report-form">
            <label>
              Issue category
              <select value={form.category} onChange={(e) => setForm({ ...form, category: e.target.value })}>
                <option>Road / Infrastructure</option>
                <option>Sanitation</option>
                <option>Water Supply</option>
                <option>Electrical</option>
                <option>Drainage</option>
                <option>Public Facility</option>
              </select>
            </label>
            <label>
              Municipal ward
              <select value={form.ward} onChange={(e) => setForm({ ...form, ward: e.target.value })}>
                {Array.from({ length: 20 }, (_, i) => (
                  <option key={i}>Ward {String(i + 1).padStart(2, '0')}</option>
                ))}
              </select>
            </label>
            <label>
              Priority
              <select value={form.priority} onChange={(e) => setForm({ ...form, priority: e.target.value })}>
                <option>Low</option>
                <option>Medium</option>
                <option>High</option>
                <option>Critical</option>
              </select>
            </label>
            <label>
              Location / address
              <div className="field-gps-row">
                <input
                  placeholder="Enter location or click map"
                  value={form.address}
                  onChange={(e) => setForm({ ...form, address: e.target.value })}
                />
                <button
                  type="button"
                  className="btn-outline field-gps-btn"
                  onClick={detectGps}
                  disabled={locating}
                  title="Detect current GPS coordinates"
                >
                  <MapPin size={14} /> {locating ? '...' : 'GPS'}
                </button>
              </div>
              {draftPin && (
                <span className="field-pin-tag">
                  Pinned: {draftPin.lat.toFixed(4)}, {draftPin.lng.toFixed(4)}
                </span>
              )}
            </label>
            <label>
              Geo-Tagged Evidence Photo
              <div className="geo-photo-box">
                <input
                  type="file"
                  accept="image/*"
                  capture="environment"
                  onChange={(e) => {
                    const f = e.target.files?.[0] ?? null;
                    if (f && f.size > 8 * 1024 * 1024) {
                      onNotify('Photo must be under 8 MB.');
                      return;
                    }
                    onSelectPhoto(f);
                    if (f && !draftPin) detectGps();
                  }}
                />
                {photoPreview ? (
                  <div className="geo-photo-preview">
                    <img src={photoPreview} alt="Geotagged preview" />
                    <div className="geo-photo-meta">
                      <span>
                        <Camera size={13} /> {photoFile?.name ?? 'Photo attached'}
                      </span>
                      <button
                        type="button"
                        className="notif-read-link"
                        onClick={() => onSelectPhoto(null)}
                      >
                        Remove
                      </button>
                    </div>
                  </div>
                ) : (
                  <small className="geo-photo-hint">
                    Capture or upload a photo â€” GPS coordinates lock automatically when attached.
                  </small>
                )}
              </div>
            </label>
            <label>
              <div className="field-label-row">
                <span>Issue description (min 15 chars)</span>
                <span className={form.description.trim().length >= 15 ? 'char-ok' : 'char-warn'}>
                  {form.description.trim().length}/15+
                </span>
              </div>
              <textarea
                rows={4}
                maxLength={1000}
                placeholder="Describe the civic issue observed in detail (at least 15 characters)..."
                value={form.description}
                onChange={(e) => setForm({ ...form, description: e.target.value })}
              />
            </label>
            <button className="btn-primary full" type="submit" disabled={submitting}>
              <Plus size={15} /> {submitting ? 'Submitting report...' : 'Submit field report'}
            </button>
          </form>
        </section>
      </div>
    </>
  );
}

function IssueTable({ rows, onSelect }: { rows: Issue[]; onSelect: (r: Issue) => void }) {
  return (
    <div className="table-scroll">
      <table className="issue-table">
        <thead>
          <tr>
            <th>TRACKING ID / SUBJECT</th>
            <th>WARD</th>
            <th>PRIORITY</th>
            <th>STATUS</th>
            <th>TIME</th>
          </tr>
        </thead>
        <tbody>
          {rows.map((r) => (
            <tr key={r.id} onClick={() => onSelect(r)}>
              <td>
                <b>{r.id}</b>
                <small>{r.title}</small>
              </td>
              <td>{r.ward}</td>
              <td>
                <span className={`priority ${r.priority.toLowerCase()}`}>
                  <i />
                  {r.priority}
                </span>
              </td>
              <td>
                <span className={`status ${slug(r.status)}`}>{r.status}</span>
              </td>
              <td>{r.time}</td>
            </tr>
          ))}
        </tbody>
      </table>
      {rows.length === 0 && <div className="empty">No matching complaints found.</div>}
    </div>
  );
}

function ComplaintsPage({
  rows,
  search,
  setSearch,
  filter,
  setFilter,
  onSelect,
  onAssignWorker,
  canAssign,
}: {
  rows: Issue[];
  search: string;
  setSearch: (s: string) => void;
  filter: string;
  setFilter: (s: string) => void;
  onSelect: (r: Issue) => void;
  onAssignWorker: (id: string, worker: string) => void;
  canAssign: boolean;
}) {
  const [quickTicketId, setQuickTicketId] = useState('');
  const [quickWorker, setQuickWorker] = useState(FIELD_WORKERS[0]);
  const [customWorker, setCustomWorker] = useState('');

  const effectiveTicketId = quickTicketId || rows[0]?.id || '';

  return (
    <div className="assign-page-stack">
      {canAssign && rows.length > 0 && (
        <section className="panel worker-dispatch-bar">
          <div className="worker-dispatch-head">
            <div>
              <div className="track-receipt-eyebrow">OFFICER WORKER DISPATCH</div>
              <h3>Assign a Field Worker to Any Complaint</h3>
            </div>
          </div>
          <form
            className="worker-dispatch-form"
            onSubmit={(e) => {
              e.preventDefault();
              const chosenWorker = customWorker.trim() || quickWorker;
              if (effectiveTicketId && chosenWorker) {
                onAssignWorker(effectiveTicketId, chosenWorker);
                setCustomWorker('');
              }
            }}
          >
            <label>
              Select Complaint
              <select
                value={effectiveTicketId}
                onChange={(e) => setQuickTicketId(e.target.value)}
              >
                {rows.map((r) => (
                  <option key={r.id} value={r.id}>
                    {r.id} — {r.title.slice(0, 42)} ({r.status})
                  </option>
                ))}
              </select>
            </label>
            <label>
              Select Field Worker
              <select value={quickWorker} onChange={(e) => setQuickWorker(e.target.value)}>
                {FIELD_WORKERS.map((w) => (
                  <option key={w} value={w}>
                    {w}
                  </option>
                ))}
              </select>
            </label>
            <label>
              Or Custom Worker Name
              <input
                placeholder="Optional: type worker name..."
                value={customWorker}
                onChange={(e) => setCustomWorker(e.target.value)}
              />
            </label>
            <button type="submit" className="btn-primary worker-dispatch-btn">
              <Wrench size={15} /> Assign Worker
            </button>
          </form>
        </section>
      )}

      <section className="panel full-table">
        <SectionTitle
          title={canAssign ? 'Incoming Complaints & Worker Assignment' : 'Grievance register'}
          sub={
            canAssign
              ? 'Assign field workers directly from any row below or click a complaint to update status'
              : 'Search, filter and inspect citizen reports'
          }
        />
        <div className="table-controls">
          <div className="search-input">
            <Search size={15} />
            <input
              value={search}
              onChange={(e) => setSearch(e.target.value)}
              placeholder="Search tracking ID, issue or ward..."
            />
          </div>
          <select value={filter} onChange={(e) => setFilter(e.target.value)}>
            <option>All</option>
            <option>Pending</option>
            <option>Assigned</option>
            <option>In Progress</option>
            <option>Resolved</option>
          </select>
          <button
            className="btn-outline"
            onClick={() => {
              setSearch('');
              setFilter('All');
            }}
          >
            <Filter size={14} /> Reset
          </button>
        </div>
        <div className="table-scroll">
          <table className="issue-table">
            <thead>
              <tr>
                <th>TRACKING ID / SUBJECT</th>
                {canAssign && <th>ASSIGN WORKER</th>}
                <th>STATUS</th>
                <th>WARD</th>
                <th>CITIZEN</th>
                <th>PRIORITY</th>
                <th>TIME</th>
              </tr>
            </thead>
            <tbody>
              {rows.map((r) => (
                <tr key={r.id} onClick={() => onSelect(r)}>
                  <td>
                    <b>{r.id}</b>
                    <small>{r.title}</small>
                  </td>
                  {canAssign && (
                    <td onClick={(e) => e.stopPropagation()}>
                      <select
                        className="worker-inline-select"
                        value={r.assignedWorker || ''}
                        onChange={(e) => {
                          if (e.target.value) onAssignWorker(r.id, e.target.value);
                        }}
                      >
                        <option value="">+ Assign worker...</option>
                        {FIELD_WORKERS.map((w) => (
                          <option key={w} value={w}>
                            {w}
                          </option>
                        ))}
                        {r.assignedWorker && !FIELD_WORKERS.includes(r.assignedWorker) && (
                          <option value={r.assignedWorker}>{r.assignedWorker}</option>
                        )}
                      </select>
                    </td>
                  )}
                  <td>
                    <span className={`status ${slug(r.status)}`}>{r.status}</span>
                  </td>
                  <td>{r.ward}</td>
                  <td>
                    <b>{r.citizen}</b>
                    <small>{r.citizenPhone}</small>
                  </td>
                  <td>
                    <span className={`priority ${r.priority.toLowerCase()}`}>
                      <i />
                      {r.priority}
                    </span>
                  </td>
                  <td>{r.time}</td>
                </tr>
              ))}
            </tbody>
          </table>
          {rows.length === 0 && <div className="empty">No matching complaints found.</div>}
        </div>
      </section>
    </div>
  );
}

function DepartmentsPage({ rows }: { rows: Issue[] }) {
  const depts = ['Roads & Infrastructure', 'Sanitation', 'Water Supply', 'Electrical'];
  return (
    <div className="simple-grid">
      {depts.map((n) => {
        const list = rows.filter((r) => r.department === n);
        const resolved = list.filter((r) => r.status === 'Resolved').length;
        const pct = list.length ? `${Math.round((resolved / list.length) * 100)}%` : '0%';
        return (
          <section className="panel department-card" key={n}>
            <div className="dept-icon">
              <Building2 size={18} />
            </div>
            <h3>{n}</h3>
            <strong>{pct}</strong>
            <small>Resolution performance</small>
            <p>{list.length} total case(s)</p>
            <div className="bar">
              <i style={{ width: pct }} />
            </div>
          </section>
        );
      })}
    </div>
  );
}

function OfficersPage() {
  return (
    <section className="panel">
      <SectionTitle title="Field personnel" sub="Municipal workforce availability and task allocation" />
      <div className="officer-grid">
        {[
          ['RK', 'Ramesh Kumar', 'Roads & Infrastructure', 'On field'],
          ['SL', 'S. Lalitha', 'Sanitation', 'Available'],
          ['MA', 'Mohammed Arif', 'Electrical', 'On field'],
          ['KR', 'Kiran Rao', 'Water Supply', 'Available'],
        ].map(([i, n, d, s]) => (
          <div className="officer" key={n}>
            <div className="officer-avatar">{i}</div>
            <div>
              <b>{n}</b>
              <small>{d}</small>
              <span className={s === 'Available' ? 'available' : 'onfield'}>
                <i /> {s}
              </span>
            </div>
          </div>
        ))}
      </div>
    </section>
  );
}

export default App;
