"""Environment-based application configuration."""

from functools import lru_cache

from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    app_name: str = "vazhiguard-backend"
    app_version: str = "0.1.0"
    environment: str = "development"
    cors_origins: str = "http://localhost:5173"

    firebase_project_id: str | None = None
    firebase_service_account_json: str | None = None
    google_application_credentials: str | None = None
    firestore_emulator_host: str | None = None

    model_config = SettingsConfigDict(
        env_file=".env",
        env_file_encoding="utf-8",
        extra="ignore",
    )

    @property
    def cors_origin_list(self) -> list[str]:
        return [
            origin.strip()
            for origin in self.cors_origins.split(",")
            if origin.strip()
        ]

    @property
    def firestore_configured(self) -> bool:
        return bool(
            self.firebase_service_account_json
            or self.google_application_credentials
            or self.firestore_emulator_host
            or self.firebase_project_id
        )


@lru_cache
def get_settings() -> Settings:
    return Settings()
