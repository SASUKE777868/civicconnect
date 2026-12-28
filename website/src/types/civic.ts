import type { Timestamp } from 'firebase/firestore';

export type Page =
  | 'Overview'
  | 'Track Complaint'
  | 'GIS Performance'
  | 'Field Reporting'
  | 'Complaints'
  | 'Admin CSV'
  | 'Departments'
  | 'Officers'
  | 'Notifications'
  | 'Profile';

export type IssueStatus =
  | 'Pending'
  | 'Verified'
  | 'Assigned'
  | 'In Progress'
  | 'Resolved'
  | 'Confirmed';
export type Priority = 'Critical' | 'High' | 'Medium' | 'Low';

export type Issue = {
  id: string;
  title: string;
  description: string;
  citizen: string;
  citizenPhone: string;
  citizenUid: string;
  ward: string;
  department: string;
  category: string;
  priority: Priority;
  status: IssueStatus;
  assignedWorker?: string;
  verifiedBy?: string;
  duplicateOf?: string;
  duplicateScore?: number;
  resolutionEvidencePath?: string;
  resolutionNotes?: string;
  citizenConfirmed?: boolean;
  citizenFeedback?: string;
  time: string;
  createdAtMs: number;
  latitude?: number;
  longitude?: number;
  imagePath?: string;
};

export type UserProfile = {
  name: string;
  ward: string;
  department: string;
  badgeId: string;
};

export const FIELD_WORKERS: readonly string[] = [
  'Ramesh Kumar (Roads)',
  'S. Lalitha (Sanitation)',
  'Mohammed Arif (Electrical)',
  'Kiran Rao (Water Supply)',
  'Anitha Devi (Drainage)',
];

export const SEED_ISSUES: Issue[] = [
  {
    id: 'CC-2026-00142',
    title: 'Road damage near main junction',
    description: 'Deep pothole near main junction causing traffic slowdown.',
    citizen: 'Ravi Shankar',
    citizenPhone: '+919876543210',
    citizenUid: 'preview',
    ward: 'Ward 14',
    department: 'Roads & Infrastructure',
    category: 'road_pothole',
    priority: 'Critical',
    status: 'Pending',
    assignedWorker: '',
    time: '09:42 AM',
    createdAtMs: Date.now() - 3600000,
    latitude: 16.5065,
    longitude: 80.6485,
  },
  {
    id: 'CC-2026-00141',
    title: 'Overflowing public drainage',
    description: 'Stormwater drain blocked and overflowing onto street.',
    citizen: 'Lakshmi Narayana',
    citizenPhone: '+919848012345',
    citizenUid: 'preview',
    ward: 'Ward 08',
    department: 'Sanitation',
    category: 'drainage',
    priority: 'High',
    status: 'Assigned',
    assignedWorker: 'S. Lalitha (Sanitation)',
    time: '09:18 AM',
    createdAtMs: Date.now() - 7200000,
    latitude: 16.512,
    longitude: 80.636,
  },
];

export function slug(status: string): string {
  return status.toLowerCase().replace(/ /g, '-');
}

export function mapCategoryToDept(cat?: string): string {
  switch ((cat ?? '').toLowerCase()) {
    case 'road_pothole':
      return 'Roads & Infrastructure';
    case 'garbage':
      return 'Sanitation';
    case 'water_supply':
      return 'Water Supply';
    case 'drainage':
      return 'Drainage';
    case 'street_light':
      return 'Electrical';
    case 'traffic':
      return 'Traffic Engineering';
    default:
      return 'Municipal General';
  }
}

export function mapDeptLabelToCategory(label: string): string {
  switch (label) {
    case 'Road / Infrastructure':
      return 'road_pothole';
    case 'Sanitation':
      return 'garbage';
    case 'Water Supply':
      return 'water_supply';
    case 'Electrical':
      return 'street_light';
    case 'Drainage':
      return 'drainage';
    default:
      return 'other';
  }
}

export function mapFirestoreStatus(raw?: string): IssueStatus {
  switch ((raw ?? '').toLowerCase()) {
    case 'verified':
    case 'under_review':
      return 'Verified';
    case 'assigned':
      return 'Assigned';
    case 'in_progress':
      return 'In Progress';
    case 'resolved':
      return 'Resolved';
    case 'closed':
    case 'confirmed':
      return 'Confirmed';
    default:
      return 'Pending';
  }
}

export function mapUiStatusToFirestore(status: IssueStatus): string {
  switch (status) {
    case 'Pending':
      return 'submitted';
    case 'Verified':
      return 'under_review';
    case 'Assigned':
      return 'assigned';
    case 'In Progress':
      return 'in_progress';
    case 'Resolved':
      return 'resolved';
    case 'Confirmed':
      return 'closed';
  }
}

export function formatDate(val: unknown): { label: string; ms: number } {
  if (val && typeof val === 'object' && 'toDate' in val && typeof (val as Timestamp).toDate === 'function') {
    const d = (val as Timestamp).toDate();
    return {
      label: d.toLocaleString(undefined, { month: 'short', day: 'numeric', hour: '2-digit', minute: '2-digit' }),
      ms: d.getTime(),
    };
  }
  if (typeof val === 'string') {
    const d = new Date(val);
    if (!Number.isNaN(d.getTime())) {
      return {
        label: d.toLocaleString(undefined, { month: 'short', day: 'numeric', hour: '2-digit', minute: '2-digit' }),
        ms: d.getTime(),
      };
    }
  }
  return { label: 'Just now', ms: Date.now() };
}
