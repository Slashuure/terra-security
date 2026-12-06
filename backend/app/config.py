from functools import lru_cache

from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    app_name: str = "Terra Security API"
    version: str = "1.1.0"
    environment: str = "development"

    database_url: str = (
        "postgresql+psycopg://terra:terra@localhost:5432/terra_security"
    )
    jwt_secret: str = "dev-only-change-me-before-deploying"
    jwt_algorithm: str = "HS256"
    access_token_minutes: int = 480
    cors_origins: str = "http://localhost:3000,http://localhost:8080"

    # One-time administrator bootstrap. Set SETUP_TOKEN to a long random value
    # in the server environment; POST /api/v1/auth/setup then creates the first
    # Admin. With no token configured, setup is disabled entirely.
    setup_token: str = ""

    # Session cookie issued on login. HttpOnly, so page scripts cannot read it.
    session_cookie_name: str = "terra_session"
    session_cookie_secure: bool = False
    # "lax" is right for a same-site console. A frontend on another site needs
    # "none", which browsers only accept together with Secure (HTTPS).
    session_cookie_samesite: str = "lax"

    # Firebase Cloud Messaging (server-side only). The service-account JSON
    # contains a private key: never ship it to the Flutter client.
    fcm_project_id: str = ""
    fcm_service_account_file: str = ""

    # Firebase project shared by the web console, the Android app and this API.
    # One project, one Firestore database, one Storage bucket - no separate
    # backend for the phone app.
    firebase_project_id: str = ""
    firebase_credentials_file: str = ""
    # Raw service-account JSON for hosts that cannot mount a file. Never commit
    # the value; set it in the server environment only.
    firebase_credentials_json: str = ""
    firebase_storage_bucket: str = ""

    # External AI detection ingestion. Empty means the ingest route answers
    # 503 instead of accepting unauthenticated detections.
    ai_ingest_token: str = ""
    ai_min_confidence: float = 0.55

    auto_create_tables: bool = True
    yolo_model_path: str = "yolov8n.pt"
    yolo_confidence: float = 0.45

    model_config = SettingsConfigDict(
        env_file=".env",
        env_file_encoding="utf-8",
        extra="ignore",
    )

    @property
    def cors_list(self) -> list[str]:
        return [item.strip() for item in self.cors_origins.split(",") if item.strip()]

    @property
    def is_production(self) -> bool:
        return self.environment.lower() == "production"

    @property
    def cookie_secure(self) -> bool:
        return self.session_cookie_secure or self.is_production


@lru_cache
def get_settings() -> Settings:
    return Settings()


settings = get_settings()
