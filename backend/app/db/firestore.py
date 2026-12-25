"""Lazy Firebase Admin / Firestore client initialization."""

import json
from typing import Any

from app.config import get_settings

_firestore_client: Any = None


def get_firestore_client() -> Any:
    """Return a lazily initialized Firestore client."""

    global _firestore_client

    if _firestore_client is not None:
        return _firestore_client

    settings = get_settings()

    import firebase_admin
    from firebase_admin import credentials, firestore

    if not firebase_admin._apps:
        options = (
            {"projectId": settings.firebase_project_id}
            if settings.firebase_project_id
            else None
        )

        if settings.firebase_service_account_json:
            service_account_info = json.loads(
                settings.firebase_service_account_json
            )
            cred = credentials.Certificate(service_account_info)
            firebase_admin.initialize_app(cred, options=options)

        elif settings.google_application_credentials:
            cred = credentials.Certificate(
                settings.google_application_credentials
            )
            firebase_admin.initialize_app(cred, options=options)

        else:
            firebase_admin.initialize_app(options=options)

    _firestore_client = firestore.client()
    return _firestore_client