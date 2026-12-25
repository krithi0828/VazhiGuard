import { useEffect, useState } from 'react';
import {
  fetchIncidents,
  updateIncidentStatus,
} from '../services/incidentService';

type Incident = {
  incident_id: string;
  status: string;
  reporter_role: string;
  location: {
    latitude: number | null;
    longitude: number | null;
  };
  description: string;
  created_at: string;
};

export function DashboardPage() {
  const [incidents, setIncidents] = useState<Incident[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');
  const [connected, setConnected] = useState(false);

  async function loadIncidents() {
    try {
      const data = await fetchIncidents();
      setIncidents(data.incidents);
      setConnected(true);
      setError('');
    } catch {
      setConnected(false);
      setError('Backend connection failed. Check whether VazhiGuard API is running.');
    } finally {
      setLoading(false);
    }
  }

  async function handleStatusChange(
    incidentId: string,
    status: string,
  ) {
    try {
      await updateIncidentStatus(incidentId, status);
      await loadIncidents();
    } catch {
      setError('Failed to update incident status.');
    }
  }

  useEffect(() => {
    loadIncidents();

    const timer = setInterval(loadIncidents, 10000);

    return () => clearInterval(timer);
  }, []);

  const activeCount = incidents.filter(
    (incident) =>
      incident.status !== 'resolved' &&
      incident.status !== 'false_alarm',
  ).length;

  return (
    <main className="app-shell">
      <header className="topbar">
        <div>
          <h1 className="brand">VazhiGuard Control Room</h1>
          <p className="subtitle">
            Road-safety emergency response dashboard
          </p>
        </div>

        <span className={`badge ${connected ? 'online' : 'offline'}`}>
          {connected ? 'Backend Connected' : 'Backend Offline'}
        </span>
      </header>

      <section className="grid">
        <article className="card">
          <p className="card-label">Active Incidents</p>
          <p className="card-value">{activeCount}</p>
        </article>

        <article className="card">
          <p className="card-label">Total SOS Reports</p>
          <p className="card-value">{incidents.length}</p>
        </article>

        <article className="card">
          <p className="card-label">Backend API</p>
          <p className="card-value">
            {connected ? 'Online' : 'Offline'}
          </p>
        </article>
      </section>

      <section className="placeholder-panel">
        <div className="incident-header">
          <h2>Emergency Incident Feed</h2>
          <button onClick={loadIncidents}>Refresh</button>
        </div>

        {loading && <p>Loading incidents...</p>}
        {error && <p className="error-message">{error}</p>}

        {!loading && !error && incidents.length === 0 && (
          <p>No SOS incidents reported.</p>
        )}

        <div className="incident-list">
          {incidents.map((incident) => (
            <article className="incident-card" key={incident.incident_id}>
              <div className="incident-header">
                <h3>Emergency SOS</h3>
                <span className={`status ${incident.status}`}>
                  {incident.status.toUpperCase()}
                </span>
              </div>

              <p><strong>ID:</strong> {incident.incident_id}</p>
              <p><strong>Reporter:</strong> {incident.reporter_role}</p>
              <p><strong>Description:</strong> {incident.description}</p>

              <p>
                <strong>GPS:</strong>{' '}
                {incident.location.latitude != null &&
                incident.location.longitude != null
                  ? `${incident.location.latitude}, ${incident.location.longitude}`
                  : 'Unavailable'}
              </p>

              <p>
                <strong>Time:</strong>{' '}
                {new Date(incident.created_at).toLocaleString()}
              </p>

              <label>
                Status:{' '}
                <select
                  value={incident.status}
                  onChange={(event) =>
                    handleStatusChange(
                      incident.incident_id,
                      event.target.value,
                    )
                  }
                >
                  {[
                    'reported',
                    'verified',
                    'assigned',
                    'responding',
                    'resolved',
                    'false_alarm',
                  ].map((status) => (
                    <option key={status} value={status}>
                      {status.toUpperCase()}
                    </option>
                  ))}
                </select>
              </label>
            </article>
          ))}
        </div>
      </section>
    </main>
  );
}

export default DashboardPage;