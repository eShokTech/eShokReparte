from functools import lru_cache

from pydantic import Field, model_validator
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    model_config = SettingsConfigDict(
        env_file=".env",
        env_file_encoding="utf-8",
        case_sensitive=False,
        extra="ignore",
    )

    app_name: str = "eShokReparte API"
    app_env: str = "development"
    api_v1_prefix: str = "/api/v1"
    database_url: str = "postgresql+psycopg://eshok:change-me@localhost:5432/eshok_reparte"
    jwt_secret_key: str = Field(default="unsafe-development-secret-change-before-deploy")
    access_token_minutes: int = 15
    refresh_token_days: int = 30
    cors_origins: list[str] = Field(default_factory=list)
    platform_admin_user_ids: list[str] = Field(default_factory=list)
    courier_document_storage_path: str = './private/courier-documents'
    courier_document_max_bytes: int = 8388608
    demo_mode_enabled: bool = False

    @model_validator(mode="after")
    def validate_production_secrets(self) -> Settings:
        if self.demo_mode_enabled:
            if self.app_env.lower() != "demo":
                raise ValueError("DEMO_MODE_ENABLED requires APP_ENV=demo")
            if "/eshok_reparte_demo" not in self.database_url:
                raise ValueError("Demo mode requires a separate eshok_reparte_demo database")
        if self.app_env.lower() == "demo" and not self.demo_mode_enabled:
            raise ValueError("APP_ENV=demo requires DEMO_MODE_ENABLED=true")
        if self.app_env.lower() in {"production", "prod"}:
            if len(self.jwt_secret_key) < 32 or self.jwt_secret_key.startswith("unsafe-"):
                raise ValueError("A strong JWT_SECRET_KEY is required in production")
        return self


@lru_cache
def get_settings() -> Settings:
    return Settings()


settings = get_settings()
