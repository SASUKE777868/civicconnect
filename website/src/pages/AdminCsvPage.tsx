import { Download } from 'lucide-react';
import { slug, type Issue } from '../types/civic';

export default function AdminCsvPage({
  rows,
  onExportCsv,
  onSelect,
}: {
  rows: Issue[];
  onExportCsv: () => void;
  onSelect: (r: Issue) => void;
}) {
  return (
    <div className="admin-csv-page">
      <section className="panel admin-csv-banner">
        <div>
          <div className="track-receipt-eyebrow">ADMINISTRATION FULL ACCESS LEDGER</div>
          <h2>Complete Complaints CSV Export (with User Name &amp; Phone Number)</h2>
          <p>
            Includes Tracking ID, Citizen User Name, Phone Number, Department, Ward, Assigned Worker,
            Priority, Status, GPS Coordinates, and Timestamp. Protected against CSV formula injection.
          </p>
        </div>
        <button type="button" className="btn-primary admin-csv-btn" onClick={onExportCsv}>
          <Download size={16} /> Download Full CSV ({rows.length} rows)
        </button>
      </section>

      <section className="panel full-table">
        <div className="section-title">
          <div>
            <h2>Live Complaint Ledger Preview</h2>
            <p>Showing all fields included in the Administration CSV download</p>
          </div>
        </div>
        <div className="table-scroll">
          <table className="issue-table">
            <thead>
              <tr>
                <th>TRACKING ID</th>
                <th>USER NAME</th>
                <th>PHONE NUMBER</th>
                <th>COMPLAINT</th>
                <th>WARD / DEPT</th>
                <th>ASSIGNED WORKER</th>
                <th>STATUS</th>
                <th>TIME</th>
              </tr>
            </thead>
            <tbody>
              {rows.map((r) => (
                <tr key={r.id} onClick={() => onSelect(r)}>
                  <td><b>{r.id}</b></td>
                  <td><b>{r.citizen}</b></td>
                  <td><code>{r.citizenPhone}</code></td>
                  <td><small>{r.title}</small></td>
                  <td>{r.ward} · {r.department}</td>
                  <td>{r.assignedWorker || 'Unassigned'}</td>
                  <td><span className={`status ${slug(r.status)}`}>{r.status}</span></td>
                  <td>{r.time}</td>
                </tr>
              ))}
            </tbody>
          </table>
          {rows.length === 0 && <div className="empty">No complaint records available.</div>}
        </div>
      </section>
    </div>
  );
}
