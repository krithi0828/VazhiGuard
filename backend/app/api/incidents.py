from datetime import datetime, timezone
from uuid import uuid4
from typing import Literal

from fastapi import APIRouter, HTTPException
from pydantic import BaseModel

from app.DB.firestore import get_firestore_client

router = APIRouter()


class SOSRequest(BaseModel):
    latitude: float | None = None
    longitude: float | None = None
    message: str = "Manual SOS emergency"
    reporter_role: str = "rider"


class StatusUpdate(BaseModel):
    status: Literal[
        "reported",
        "verified",
        "assigned",
        "responding",
        "resolved",
        "false_alarm",
    ]


@router.post("/incidents/sos")
def create_sos(request: SOSRequest):
    incident_id = str(uuid4())
    created_at = datetime.now(timezone.utc).isoformat()

    incident = {
        "incident_id": incident_id,
        "status": "reported",
        "reporter_role": request.reporter_role,
        "location": {
            "latitude": request.latitude,
            "longitude": request.longitude,
        },
        "description": request.message,
        "created_at": created_at,
    }

    try:
        db = get_firestore_client()
        db.collection("incidents").document(incident_id).set(incident)

        return {
            "success": True,
            **incident,
            "message": "SOS saved successfully",
        }

    except Exception as e:
        raise HTTPException(
            status_code=503,
            detail=f"Unable to save SOS incident: {str(e)}",
        )


@router.get("/incidents")
def get_incidents():
    try:
        db = get_firestore_client()
        docs = db.collection("incidents").stream()

        incidents = [doc.to_dict() for doc in docs]

        incidents.sort(
            key=lambda x: x.get("created_at", ""),
            reverse=True,
        )

        return {
            "success": True,
            "total": len(incidents),
            "incidents": incidents,
        }

    except Exception as e:
        raise HTTPException(
            status_code=503,
            detail=f"Unable to retrieve incidents: {str(e)}",
        )


@router.patch("/incidents/{incident_id}/status")
def update_incident_status(
    incident_id: str,
    request: StatusUpdate,
):
    try:
        db = get_firestore_client()
        doc_ref = db.collection("incidents").document(incident_id)

        if not doc_ref.get().exists:
            raise HTTPException(
                status_code=404,
                detail="Incident not found",
            )

        doc_ref.update({
            "status": request.status,
            "updated_at": datetime.now(timezone.utc).isoformat(),
        })

        return {
            "success": True,
            "incident_id": incident_id,
            "status": request.status,
            "message": "Incident status updated",
        }

    except HTTPException:
        raise

    except Exception as e:
        raise HTTPException(
            status_code=503,
            detail=f"Unable to update incident: {str(e)}",
        )
