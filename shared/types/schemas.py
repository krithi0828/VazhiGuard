"""Shared zero-dependency Python type definitions for VazhiGuard.

Mirrors shared/constants/app_constants.json and shared/types/index.ts.
"""

from enum import Enum
from typing import Literal, Optional, TypedDict


class IncidentStatus(str, Enum):
    REPORTED = "reported"
    ACKNOWLEDGED = "acknowledged"
    DISPATCHED = "dispatched"
    RESOLVED = "resolved"
    CANCELLED = "cancelled"


class IncidentSeverity(str, Enum):
    LOW = "low"
    MEDIUM = "medium"
    HIGH = "high"
    CRITICAL = "critical"


class ReporterRole(str, Enum):
    RIDER = "rider"
    BYSTANDER = "bystander"
    SYSTEM = "system"


class ResponderType(str, Enum):
    AMBULANCE = "ambulance"
    POLICE = "police"
    FIRE = "fire"
    ROADSIDE_ASSISTANCE = "roadside_assistance"


class GeoPoint(TypedDict):
    latitude: float
    longitude: float


class Incident(TypedDict):
    id: str
    title: str
    description: str
    status: str
    severity: str
    reporterRole: str
    location: GeoPoint
    addressLabel: str
    assignedResponderId: Optional[str]
    createdAt: str
    updatedAt: str


class Responder(TypedDict):
    id: str
    name: str
    type: str
    available: bool
    location: GeoPoint
    contactNumber: str


class HealthResponse(TypedDict):
    status: Literal["ok", "degraded"]
    service: str
    version: str
    firestore_configured: bool
