import { useMemo, useState } from 'react';
import { AlertTriangle, Bell, CheckCircle2, Search } from 'lucide-react';
import { slug, type Issue } from '../types/civic';

export default function NotificationsPage({
  rows,
  readIds,
  onMarkRead,
  onMarkAllRead,
  onInspect,
  onTrack,
}: {
  rows: Issue[];
  readIds: string[];
  onMarkRead: (id: string) => void;
  onMarkAllRead: () => void;
  onInspect: (r: Issue) => void;
  onTrack: (id: string) => void;
}) {
  const [tab, setTab] = useState<'all' | 'unread' | 'urgent' | 'resolved'>('all');

  const unreadCount = rows.filter((r) => !readIds.includes(r.id)).length;

  const list = useMemo(() => {
    return rows.filter((r) => {
      if (tab === 'unread') return !readIds.includes(r.id);
      if (tab === 'urgent') return r.status === 'Pending' || r.priority === 'Critical' || r.priority === 'High';
      if (tab === 'resolved') return r.status === 'Resolved' || r.status === 'Confirmed';
      return true;
    });
  }, [rows, readIds, tab]);

  const headlineFor = (r: Issue) => {
    if (r.status === 'Confirmed') return 'Resolution Confirmed by Citizen';
    if (r.status === 'Resolved') return 'Resolved with Evidence — Please Confirm';
    if (r.status === 'In Progress') return 'Department Field Team Working on Issue';
    if (r.status === 'Assigned') return 'Assigned to Department Field Team';
    if (r.status === 'Verified') return 'Verified by Authority Dashboard';
    if (r.priority === 'Critical') return 'Urgent Complaint Registered';
    return 'New Citizen Complaint Registered';
  };

  return (
    <div className="notif-page">
      <section className="panel notif-toolbar">
        <div className="notif-tabs">
          <button
            type="button"
            className={`notif-tab ${tab === 'all' ? 'active' : ''}`}
            onClick={() => setTab('all')}
          >
            All ({rows.length})
          </button>
          <button
            type="button"
            className={`notif-tab ${tab === 'unread' ? 'active' : ''}`}
            onClick={() => setTab('unread')}
          >
            Unread ({unreadCount})
          </button>
          <button
            type="button"
            className={`notif-tab ${tab === 'urgent' ? 'active' : ''}`}
            onClick={() => setTab('urgent')}
          >
            Pending / Urgent
          </button>
          <button
            type="button"
            className={`notif-tab ${tab === 'resolved' ? 'active' : ''}`}
            onClick={() => setTab('resolved')}
          >
            Resolved
          </button>
        </div>
        {unreadCount > 0 && (
          <button type="button" className="btn-outline" onClick={onMarkAllRead}>
            <CheckCircle2 size={14} /> Mark all as read
          </button>
        )}
      </section>

      {list.length === 0 ? (
        <section className="panel notif-empty">
          <Bell size={28} />
          <h3>No notifications in this view</h3>
          <p>You&apos;re all caught up. New complaints and status updates will appear here automatically.</p>
        </section>
      ) : (
        <div className="notif-list">
          {list.map((r) => {
            const isUnread = !readIds.includes(r.id);
            const isResolved = r.status === 'Resolved';
            const isUrgent = r.priority === 'Critical' && !isResolved;
            return (
              <article key={r.id} className={`panel notif-card ${isUnread ? 'unread' : ''}`}>
                <div className={`notif-icon ${isResolved ? 'ok' : isUrgent ? 'urgent' : 'info'}`}>
                  {isResolved ? (
                    <CheckCircle2 size={18} />
                  ) : isUrgent ? (
                    <AlertTriangle size={18} />
                  ) : (
                    <Bell size={18} />
                  )}
                </div>

                <div className="notif-body">
                  <div className="notif-head-row">
                    <b>{headlineFor(r)}</b>
                    {isUnread && <span className="notif-unread-badge">NEW</span>}
                    <span className={`status ${slug(r.status)}`}>{r.status}</span>
                    <small className="notif-time">{r.time}</small>
                  </div>
                  <p className="notif-title">{r.title}</p>
                  <div className="notif-meta">
                    <span>ID: <code>{r.id}</code></span>
                    <span>{r.department}</span>
                    <span>{r.ward}</span>
                    <span className={`priority ${r.priority.toLowerCase()}`}>
                      <i /> {r.priority}
                    </span>
                  </div>
                </div>

                <div className="notif-actions">
                  <button type="button" className="btn-primary" onClick={() => onTrack(r.id)}>
                    <Search size={13} /> Track
                  </button>
                  <button type="button" className="btn-outline" onClick={() => onInspect(r)}>
                    Details
                  </button>
                  {isUnread && (
                    <button
                      type="button"
                      className="notif-read-link"
                      onClick={() => onMarkRead(r.id)}
                    >
                      Mark read
                    </button>
                  )}
                </div>
              </article>
            );
          })}
        </div>
      )}
    </div>
  );
}
