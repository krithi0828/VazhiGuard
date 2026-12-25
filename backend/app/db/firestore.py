"""Lazy Firebase Admin / Firestore client initialization.

No connection is opened during app startup so the skeleton and /api/health
run cleanly without requiring live Firebase credentials yet.
"""

from typing import Any

from app.config import get_settings

_firestore_client: Any = None


def get_firestore_client() -> Any:
    """Return a lazily initialized Firestore client.

    Raises RuntimeError if Firebase credentials or emulator env vars are absent.
    """
    global _firestore_client
    if _firestore_client is not None:
        return _firestore_client

    settings = get_settings()
    if not settings.firestore_configured:
        raise RuntimeError(
            "Firestore is not configured. Set GOOGLE_APPLICATION_CREDENTIALS "
            "or FIRESTORE_EMULATOR_HOST in backend/.env."
        )

    import firebase_admin
    from firebase_admin import credentials, firestore

    if not firebase_admin._apps:
        options = (
            {"projectId": settings.firebase_project_id}
            if settings.firebase_project_id
            else None
        )
        if settings.google_application_credentials:
            cred = credentials.Certificate(
                settings.google_application_credentials
            )
            firebase_admin.initialize_app(cred, options=options)
        else:
            firebase_admin.initialize_app(options=options)

    _firestore_client = firestore.client()
    return _firestore_client
