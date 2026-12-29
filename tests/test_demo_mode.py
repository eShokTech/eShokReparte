import pytest

from backend.app.core.config import Settings


def test_demo_mode_requires_demo_environment_and_database() -> None:
    settings = Settings(
        app_env="demo",
        demo_mode_enabled=True,
        database_url="postgresql+psycopg://demo:secret@localhost:5432/eshok_reparte_demo",
    )
    assert settings.demo_mode_enabled


def test_demo_mode_rejects_production_environment() -> None:
    with pytest.raises(ValueError, match="APP_ENV=demo"):
        Settings(
            app_env="production",
            demo_mode_enabled=True,
            database_url="postgresql+psycopg://demo:secret@localhost:5432/eshok_reparte_demo",
        )


def test_demo_environment_requires_explicit_opt_in() -> None:
    with pytest.raises(ValueError, match="DEMO_MODE_ENABLED=true"):
        Settings(app_env="demo")


def test_demo_mode_rejects_non_demo_database() -> None:
    with pytest.raises(ValueError, match="separate eshok_reparte_demo database"):
        Settings(
            app_env="demo",
            demo_mode_enabled=True,
            database_url="postgresql+psycopg://demo:secret@localhost:5432/eshok_reparte",
        )


def test_regular_development_mode_remains_disabled() -> None:
    assert Settings(app_env="development").demo_mode_enabled is False
