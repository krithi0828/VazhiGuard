/**
 * Shared TypeScript types for VazhiGuard.
 * Mirrors shared/constants/app_constants.json and shared/types/schemas.py.
 */

export type IncidentStatus =
  | 'reported'
  | 'acknowledged'
  | 'dispatched'
  | 'resolved'
  | 'cancelled';

export type IncidentSeverity = 'low' | 'medium' | 'high' | 'critical';

export type ReporterRole = 'rider' | 'bystander' | 'system';

export type ResponderType =
  | 'ambulance'
  | 'police'
  | 'fire'
  | 'roadside_assistance';

export interface GeoPoint {
  latitude: number;
  longitude: number;
}

export interface Incident {
  id: string;
  title: string;
  description: string;
  status: IncidentStatus;
  severity: IncidentSeverity;
  reporterRole: ReporterRole;
  location: GeoPoint;
  addressLabel: string;
  assignedResponderId: string | null;
  createdAt: string;
  updatedAt: string;
}

export interface Responder {
  id: string;
  name: string;
  type: ResponderType;
  available: boolean;
  location: GeoPoint;
  contactNumber: string;
}

export interface HealthResponse {
  status: 'ok' | 'degraded';
  service: string;
  version: string;
  firestore_configured: boolean;
}
