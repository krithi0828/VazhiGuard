const API_BASE = 'http://localhost:8000/api';

export async function fetchIncidents() {
  const response = await fetch(`${API_BASE}/incidents`);

  if (!response.ok) {
    throw new Error('Failed to fetch incidents');
  }

  return response.json();
}

export async function updateIncidentStatus(
  incidentId: string,
  status: string,
) {
  const response = await fetch(
    `${API_BASE}/incidents/${incidentId}/status`,
    {
      method: 'PATCH',
      headers: {
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({ status }),
    },
  );

  if (!response.ok) {
    throw new Error('Failed to update incident status');
  }

  return response.json();
}