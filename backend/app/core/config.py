from functools import lru_cache

from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    model_config = SettingsConfigDict(env_file=".env", env_file_encoding="utf-8", extra="ignore")

    app_name: str = "Portfolio API"
    app_env: str = "development"
    secret_key: str = "dev-secret-change-me"
    database_url: str = "sqlite+aiosqlite:///./portfolio.db"
    cors_origins: str = "http://localhost:3000"
    admin_email: str = "admin@example.com"
    admin_password: str = "changeme"
    telegram_bot_token: str = ""
    telegram_chat_id: str = ""

    @property
    def is_production(self) -> bool:
        return self.app_env.lower() == "production"

    def check_production_secrets(self) -> None:
        """Refuse to start in production with the defaults published in this repo."""
        if not self.is_production:
            return
        problems = []
        if self.secret_key in {"dev-secret-change-me", "change-me-in-production"} or len(self.secret_key) < 32:
            problems.append("SECRET_KEY")
        if self.admin_password == "changeme":
            problems.append("ADMIN_PASSWORD")
        if problems:
            raise RuntimeError(
                f"Set a real {' and '.join(problems)} in backend/.env before running with APP_ENV=production"
            )

    @property
    def cors_origins_list(self) -> list[str]:
        return [origin.strip() for origin in self.cors_origins.split(",") if origin.strip()]


@lru_cache
def get_settings() -> Settings:
    return Settings()
