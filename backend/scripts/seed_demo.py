"""Create isolated eShokReparte demo users and a sample delivery.

Run only after applying Alembic migrations against the dedicated demo database.
"""

import asyncio
from uuid import UUID

from sqlalchemy import select

from backend.app.core.config import settings
from backend.app.core.security import hash_password
from backend.app.db import SessionFactory, engine
from backend.app.models.entities import (
    CourierProfile,
    DeliveryEvent,
    DeliveryOrder,
    Organization,
    OrganizationMember,
    User,
)

ADMIN_ID = UUID("00000000-0000-4000-8000-000000000001")
COURIER_ID = UUID("00000000-0000-4000-8000-000000000002")
PENDING_COURIER_ID = UUID("00000000-0000-4000-8000-000000000003")
STORE_ID = UUID("00000000-0000-4000-8000-000000000004")
ORG_ID = UUID("00000000-0000-4000-8000-000000000010")
ADMIN_PHONE = "+528990000001"
COURIER_PHONE = "+528990000002"
PENDING_PHONE = "+528990000003"
STORE_PHONE = "+528990000004"


async def seed_demo() -> None:
    if not settings.demo_mode_enabled or settings.app_env.lower() != "demo":
        raise RuntimeError("Demo seeding is disabled. Set APP_ENV=demo and DEMO_MODE_ENABLED=true.")
    if "/eshok_reparte_demo" not in settings.database_url:
        raise RuntimeError("Refusing to seed a database that is not named eshok_reparte_demo.")

    async with SessionFactory() as session:
        users = [
            (ADMIN_ID, ADMIN_PHONE, "Administrador Demo", "DemoAdmin!2027"),
            (COURIER_ID, COURIER_PHONE, "Repartidor Demo", "DemoCourier!2027"),
            (PENDING_COURIER_ID, PENDING_PHONE, "Repartidor Pendiente Demo", "DemoPending!2027"),
            (STORE_ID, STORE_PHONE, "Tienda Demo", "DemoStore!2027"),
        ]
        for user_id, phone, name, password in users:
            existing = await session.scalar(select(User).where(User.id == user_id))
            if existing is None:
                by_phone = await session.scalar(select(User).where(User.phone_e164 == phone))
                if by_phone is not None:
                    raise RuntimeError(f"Demo phone {phone} is already used by another account.")
                session.add(User(
                    id=user_id,
                    phone_e164=phone,
                    display_name=name,
                    password_hash=hash_password(password),
                    is_active=True,
                ))

        organization = await session.get(Organization, ORG_ID)
        if organization is None:
            session.add(Organization(id=ORG_ID, name="Tienda de Prueba eShok", status="active"))
        await session.flush()

        memberships = await session.scalar(
            select(OrganizationMember).where(
                OrganizationMember.organization_id == ORG_ID,
                OrganizationMember.user_id == STORE_ID,
            )
        )
        if memberships is None:
            session.add(OrganizationMember(
                organization_id=ORG_ID,
                user_id=STORE_ID,
                role="owner",
                status="active",
            ))

        courier = await session.scalar(
            select(CourierProfile).where(CourierProfile.user_id == COURIER_ID)
        )
        if courier is None:
            session.add(CourierProfile(
                user_id=COURIER_ID,
                courier_type="external",
                verification_status="approved",
                availability="available",
                vehicle_type="bicycle",
                address="Dirección ficticia de pruebas",
                city="Reynosa",
                state="Tamaulipas",
                emergency_contact_name="Contacto Demo",
                emergency_contact_phone="+528990000099",
            ))
        pending = await session.scalar(
            select(CourierProfile).where(CourierProfile.user_id == PENDING_COURIER_ID)
        )
        if pending is None:
            session.add(CourierProfile(
                user_id=PENDING_COURIER_ID,
                courier_type="external",
                verification_status="submitted",
                availability="offline",
                vehicle_type="bicycle",
                address="Dirección ficticia de pruebas",
                city="Reynosa",
                state="Tamaulipas",
                emergency_contact_name="Contacto Demo",
                emergency_contact_phone="+528990000099",
            ))

        order = await session.scalar(
            select(DeliveryOrder).where(
                DeliveryOrder.organization_id == ORG_ID,
                DeliveryOrder.idempotency_key == "DEMO-ORDER-0001",
            )
        )
        if order is None:
            order = DeliveryOrder(
                organization_id=ORG_ID,
                created_by_user_id=STORE_ID,
                external_reference="DEMO-0001",
                idempotency_key="DEMO-ORDER-0001",
                status="awaiting_courier",
                pickup_address={"label": "Tienda Demo, punto de recolección"},
                delivery_address={"label": "Destino ficticio, zona centro"},
                recipient_name="Cliente de Prueba",
                instructions="Entrega de demostración. No acudir a una dirección real.",
                declared_value=0,
                currency="MXN",
            )
            session.add(order)
            await session.flush()
            session.add(DeliveryEvent(
                order_id=order.id,
                actor_user_id=STORE_ID,
                event_type="delivery_order_created",
                previous_status=None,
                new_status="awaiting_courier",
                details={"demo": True, "reference": "DEMO-0001"},
            ))

        await session.commit()


async def main() -> None:
    await seed_demo()
    await engine.dispose()


if __name__ == "__main__":
    asyncio.run(main())
