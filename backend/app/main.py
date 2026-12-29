from contextlib import asynccontextmanager

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from backend.app.api.admin import router as admin_router
from backend.app.api.auth import router as auth_router
from backend.app.api.courier_documents import router as courier_documents_router
from backend.app.api.couriers import router as couriers_router
from backend.app.api.health import router as health_router
from backend.app.api.organization_deliveries import router as organization_deliveries_router
from backend.app.core.config import settings
from backend.app.db import engine


@asynccontextmanager
async def lifespan(_: FastAPI):
    yield
    await engine.dispose()


app = FastAPI(
    title=settings.app_name,
    version="0.2.0",
    description="API de identidad, repartidores, pedidos y entregas del ecosistema eShok.",
    lifespan=lifespan,
)

if settings.cors_origins:
    app.add_middleware(
        CORSMiddleware,
        allow_origins=settings.cors_origins,
        allow_credentials=True,
        allow_methods=["GET", "POST", "PUT", "PATCH", "DELETE"],
        allow_headers=["Authorization", "Content-Type", "Idempotency-Key"],
    )

app.include_router(health_router, prefix=settings.api_v1_prefix)
app.include_router(auth_router, prefix=settings.api_v1_prefix)
app.include_router(couriers_router, prefix=settings.api_v1_prefix)
app.include_router(admin_router, prefix=settings.api_v1_prefix)
app.include_router(courier_documents_router, prefix=settings.api_v1_prefix)
app.include_router(organization_deliveries_router, prefix=settings.api_v1_prefix)
