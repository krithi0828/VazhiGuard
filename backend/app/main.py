"""FastAPI application entry point for VazhiGuard."""
from app.api.incidents import router as incidents_router
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.api.health import router as health_router
from app.config import get_settings


def create_app() -> FastAPI:
    settings = get_settings()

    application = FastAPI(
        title="VazhiGuard API",
        version=settings.app_version,
        description="Road-safety emergency response backend service (skeleton).",
    )

    application.add_middleware(
        CORSMiddleware,
        allow_origins=settings.cors_origin_list,
        allow_credentials=True,
        allow_methods=["*"],
        allow_headers=["*"],
    )

    application.include_router(health_router, prefix="/api")
    application.include_router(incidents_router, prefix="/api")
    return application


app = create_app()
