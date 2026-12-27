import { useState } from 'react';
import type { User } from 'firebase/auth';
import {
  FileText,
  Lock,
  LogIn,
  LogOut,
  MapPin,
  Phone,
  ShieldCheck,
  UserCheck,
} from 'lucide-react';
import type { AppRole } from '../utils/security';
import type { UserProfile } from '../types/civic';

export default function ProfilePage({
  role,
  user,
  profile,
  onSave,
  onSignOut,
  onGoLogin,
  complaintCount,
}: {
  role: AppRole;
  user: User | null;
  profile: UserProfile;
  onSave: (p: UserProfile) => void;
  onSignOut: () => void;
  onGoLogin: () => void;
  complaintCount: number;
}) {
  const [draft, setDraft] = useState(profile);

  const roleTitle =
    role === 'admin'
      ? 'Municipal Administrator (Full Access)'
      : role === 'officer'
        ? 'Municipal Field Officer (Dispatch & Worker Assignment)'
        : 'Verified Citizen Account';

  return (
    <div className="profile-grid">
      <section className="panel profile-summary-card">
        <div className="profile-avatar-lg">
          {(draft.name || user?.phoneNumber || 'CC').slice(0, 2).toUpperCase()}
        </div>
        <h2>
          {draft.name ||
            (role === 'admin' ? 'Administrator' : role === 'officer' ? 'Field Officer' : 'Citizen User')}
        </h2>
        <span className="profile-role-pill">
          <UserCheck size={13} /> {roleTitle}
        </span>

        <div className="profile-info-list">
          <div>
            <Phone size={15} />
            <span>Phone Number</span>
            <b>{user?.phoneNumber ?? 'Not signed in'}</b>
          </div>
          <div>
            <MapPin size={15} />
            <span>Assigned Ward</span>
            <b>{draft.ward}</b>
          </div>
          <div>
            <FileText size={15} />
            <span>Synced Tickets</span>
            <b>{complaintCount}</b>
          </div>
          <div>
            <Lock size={15} />
            <span>Security Protection</span>
            <b>Rate Limiting Active (5 attempts / 15m lock)</b>
          </div>
        </div>

        <div className="profile-auth-actions">
          {user ? (
            <button type="button" className="btn-outline full" onClick={onSignOut}>
              <LogOut size={15} /> Sign Out Securely
            </button>
          ) : (
            <button type="button" className="btn-primary full" onClick={onGoLogin}>
              <LogIn size={15} /> Sign In with Phone OTP
            </button>
          )}
        </div>
      </section>

      <section className="panel profile-edit-card">
        <div className="section-title">
          <div>
            <h2>Account &amp; Portal Details</h2>
            <p>Your name and phone number are attached to filed complaints and official receipts</p>
          </div>
        </div>
        <form
          className="report-form"
          onSubmit={(e) => {
            e.preventDefault();
            onSave(draft);
          }}
        >
          <label>
            Full Name
            <input
              placeholder="Enter your full name"
              value={draft.name}
              onChange={(e) => setDraft({ ...draft, name: e.target.value })}
            />
          </label>
          <label>
            Verified Phone Number
            <input value={user?.phoneNumber ?? 'Sign in via Phone OTP'} disabled />
          </label>
          <label>
            Primary Ward
            <select value={draft.ward} onChange={(e) => setDraft({ ...draft, ward: e.target.value })}>
              {Array.from({ length: 20 }, (_, i) => (
                <option key={i}>Ward {String(i + 1).padStart(2, '0')}</option>
              ))}
            </select>
          </label>
          {role !== 'citizen' && (
            <>
              <label>
                Department
                <select
                  value={draft.department}
                  onChange={(e) => setDraft({ ...draft, department: e.target.value })}
                >
                  <option>Roads &amp; Infrastructure</option>
                  <option>Sanitation</option>
                  <option>Water Supply</option>
                  <option>Electrical</option>
                  <option>Drainage</option>
                  <option>Central Administration</option>
                </select>
              </label>
              <label>
                Official Badge / Employee ID
                <input
                  placeholder="e.g. MUNI-OFF-104"
                  value={draft.badgeId}
                  onChange={(e) => setDraft({ ...draft, badgeId: e.target.value })}
                />
              </label>
            </>
          )}
          <button type="submit" className="btn-primary">
            <ShieldCheck size={15} /> Save Profile Details
          </button>
        </form>
      </section>
    </div>
  );
}
