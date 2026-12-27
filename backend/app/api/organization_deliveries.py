from typing import Annotated
from uuid import UUID

from fastapi import APIRouter, Depends, Header, HTTPException, status
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from backend.app.api.auth import CurrentUser
from backend.app.db import get_session
from backend.app.models.entities import (
    AuditLog,
    DeliveryEvent,
    DeliveryOrder,
    Organization,
    OrganizationMember,
)
from backend.app.schemas.delivery import DeliveryOrderCreateRequest, DeliveryOrderResponse

router = APIRouter(prefix="/organizations", tags=["organization deliveries"])
SessionDep = Annotated[AsyncSession, Depends(get_session)]
MANAGER_ROLES = {"owner", "admin", "manager"}


@router.post(
    "/{organization_id}/deliveries",
    response_model=DeliveryOrderResponse,
    status_code=status.HTTP_201_CREATED,
)
async def create_delivery_order(
    organization_id: UUID,
    payload: DeliveryOrderCreateRequest,
    user: CurrentUser,
    session: SessionDep,
    idempotency_key: Annotated[str, Header(alias="Idempotency-Key", min_length=8, max_length=120)],
) -> DeliveryOrderResponse:
    membership = await session.scalar(
        select(OrganizationMember)
        .where(OrganizationMember.organization_id == organization_id)
        .where(OrganizationMember.user_id == user.id)
        .where(OrganizationMember.status == "active")
    )
    if membership is None or membership.role not in MANAGER_ROLES:
        raise HTTPException(
            status_code=403,
            detail="Organization delivery management access required",
        )

    organization = await session.get(Organization, organization_id)
    if organization is None or organization.status != "active":
        raise HTTPException(status_code=404, detail="Active organization not found")

    existing = await session.scalar(
        select(DeliveryOrder).where(
            DeliveryOrder.organization_id == organization_id,
            DeliveryOrder.idempotency_key == idempotency_key,
        )
    )
    if existing is not None:
        return DeliveryOrderResponse.model_validate(existing)

    if not payload.pickup_address or not payload.delivery_address:
        raise HTTPException(status_code=422, detail="Pickup and delivery addresses are required")

    order = DeliveryOrder(
        organization_id=organization_id,
        created_by_user_id=user.id,
        external_reference=payload.external_reference,
        idempotency_key=idempotency_key,
        status="awaiting_courier",
        pickup_address=payload.pickup_address,
        delivery_address=payload.delivery_address,
        recipient_name=payload.recipient_name,
        instructions=payload.instructions,
        declared_value=payload.declared_value,
        currency="MXN",
    )
    session.add(order)
    await session.flush()
    session.add(DeliveryEvent(
        order_id=order.id,
        actor_user_id=user.id,
        event_type="delivery_order_created",
        previous_status=None,
        new_status="awaiting_courier",
        details={"organization_id": str(organization_id)},
    ))
    session.add(AuditLog(
        organization_id=organization_id,
        actor_user_id=user.id,
        action="delivery.order_created",
        entity_type="delivery_order",
        entity_id=str(order.id),
        details={"status": "awaiting_courier"},
    ))
    await session.commit()
    await session.refresh(order)
    return DeliveryOrderResponse.model_validate(order)
