from datetime import UTC, datetime
from typing import Annotated
from uuid import UUID

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from backend.app.api.auth import CurrentUser
from backend.app.db import get_session
from backend.app.models.entities import (
    AuditLog,
    CourierProfile,
    CourierVerification,
    DeliveryAssignment,
    DeliveryEvent,
    DeliveryOrder,
)
from backend.app.schemas.courier import (
    CourierDeliveryResponse,
    CourierProfileResponse,
    CourierProfileUpdate,
    DeliveryIncidentRequest,
    DeliveryStatusRequest,
)

router = APIRouter(prefix="/couriers", tags=["couriers"])
SessionDep = Annotated[AsyncSession, Depends(get_session)]


async def _courier_profile(user: CurrentUser, session: SessionDep) -> CourierProfile:
    profile = await session.scalar(
        select(CourierProfile).where(CourierProfile.user_id == user.id)
    )
    if profile is None:
        raise HTTPException(status_code=404, detail="Courier profile not found")
    return profile


@router.get("/me", response_model=CourierProfileResponse)
async def my_courier_profile(user: CurrentUser, session: SessionDep) -> CourierProfileResponse:
    profile = await _courier_profile(user, session)
    return CourierProfileResponse.model_validate(profile)




@router.patch('/me', response_model=CourierProfileResponse)
async def update_my_profile(payload: CourierProfileUpdate, user: CurrentUser, session: SessionDep):
    profile = await _courier_profile(user, session)
    if profile.verification_status in {'submitted', 'under_review', 'approved'}:
        raise HTTPException(status_code=409, detail='Profile is locked')
    for key, value in payload.model_dump(exclude_unset=True).items():
        setattr(profile, key, value)
    session.add(
        AuditLog(
            actor_user_id=user.id,
            action='courier.profile_updated',
            entity_type='courier_profile',
            entity_id=str(profile.id),
            details={'fields': sorted(payload.model_dump(exclude_unset=True).keys())},
        )
    )
    await session.commit()
    await session.refresh(profile)
    return CourierProfileResponse.model_validate(profile)

@router.post("/me/submit", response_model=CourierProfileResponse)
async def submit_profile(user: CurrentUser, session: SessionDep) -> CourierProfileResponse:
    profile = await _courier_profile(user, session)
    if profile.verification_status not in {"draft", "needs_information", "rejected"}:
        raise HTTPException(
            status_code=409,
            detail="Profile cannot be submitted in its current state",
        )
    required_fields = {
        "address": profile.address,
        "city": profile.city,
        "state": profile.state,
        "emergency_contact_name": profile.emergency_contact_name,
        "emergency_contact_phone": profile.emergency_contact_phone,
        "vehicle_type": profile.vehicle_type,
    }
    missing_fields = [
        name
        for name, value in required_fields.items()
        if not value or not str(value).strip()
    ]
    if missing_fields:
        raise HTTPException(
            status_code=422,
            detail={
                "message": "Complete the required profile fields before submission",
                "missing_fields": missing_fields,
            },
        )

    required_documents = {"identity_front", "identity_back", "proof_of_address"}
    if profile.vehicle_type in {"motorcycle", "car", "van"}:
        required_documents.update({"driving_license", "vehicle_registration", "vehicle_insurance"})
    documents = await session.scalars(
        select(CourierVerification)
        .where(CourierVerification.courier_profile_id == profile.id)
        .order_by(CourierVerification.created_at.desc())
    )
    latest_by_type = {}
    for document in documents.all():
        latest_by_type.setdefault(document.verification_type, document)
    missing_documents = sorted(
        document_type for document_type in required_documents
        if document_type not in latest_by_type
        or latest_by_type[document_type].status not in {"pending", "approved"}
    )
    if missing_documents:
        raise HTTPException(
            status_code=422,
            detail={
                "message": "Upload all required documents before submission",
                "missing_documents": missing_documents,
            },
        )
    profile.verification_status = "submitted"
    profile.availability = "offline"
    session.add(AuditLog(
        actor_user_id=user.id,
        action="courier.profile_submitted",
        entity_type="courier_profile",
        entity_id=str(profile.id),
        details={"status": "submitted"},
    ))
    await session.commit()
    await session.refresh(profile)
    return CourierProfileResponse.model_validate(profile)


@router.patch("/me/availability", response_model=CourierProfileResponse)
async def update_availability(
    available: bool,
    user: CurrentUser,
    session: SessionDep,
) -> CourierProfileResponse:
    profile = await _courier_profile(user, session)
    if profile.verification_status != "approved":
        raise HTTPException(status_code=403, detail="Courier must be approved before going online")
    profile.availability = "available" if available else "offline"
    await session.commit()
    await session.refresh(profile)
    return CourierProfileResponse.model_validate(profile)


@router.get("/me/deliveries/available", response_model=list[CourierDeliveryResponse])
async def available_deliveries(
    user: CurrentUser,
    session: SessionDep,
) -> list[CourierDeliveryResponse]:
    profile = await _courier_profile(user, session)
    if profile.verification_status != "approved" or profile.availability != "available":
        return []
    active_orders = select(DeliveryAssignment.order_id).where(
        DeliveryAssignment.status.in_(["assigned", "accepted", "picked_up", "in_transit"])
    )
    orders = await session.scalars(
        select(DeliveryOrder)
        .where(DeliveryOrder.status == "awaiting_courier")
        .where(DeliveryOrder.id.not_in(active_orders))
        .order_by(DeliveryOrder.created_at.asc())
        .limit(50)
    )
    return [
        CourierDeliveryResponse.model_validate(order).model_copy(
            update={
                "pickup_address": {"label": "Punto de recolección (detalles al aceptar)"},
                "delivery_address": {"label": "Zona de entrega (detalles al aceptar)"},
            }
        )
        for order in orders.all()
    ]


@router.get("/me/deliveries", response_model=list[CourierDeliveryResponse])
async def my_deliveries(
    user: CurrentUser,
    session: SessionDep,
) -> list[CourierDeliveryResponse]:
    profile = await _courier_profile(user, session)
    rows = await session.execute(
        select(DeliveryAssignment, DeliveryOrder)
        .join(DeliveryOrder, DeliveryOrder.id == DeliveryAssignment.order_id)
        .where(DeliveryAssignment.courier_profile_id == profile.id)
        .order_by(DeliveryAssignment.assigned_at.desc())
        .limit(100)
    )
    result = []
    for assignment, order in rows.all():
        item = CourierDeliveryResponse.model_validate(order)
        result.append(item.model_copy(update={
            "assignment_id": assignment.id, "assignment_status": assignment.status,
            "accepted_at": assignment.accepted_at,
            "picked_up_at": assignment.picked_up_at,
            "delivered_at": assignment.delivered_at,
            "proof_filename": assignment.proof_filename,
            "proof_content_type": assignment.proof_content_type,
            "proof_file_size": assignment.proof_file_size,
        }))
    return result


@router.post("/me/deliveries/{order_id}/accept", response_model=CourierDeliveryResponse)
async def accept_delivery(
    order_id: UUID,
    user: CurrentUser,
    session: SessionDep,
) -> CourierDeliveryResponse:
    profile = await _courier_profile(user, session)
    if profile.verification_status != "approved" or profile.availability != "available":
        raise HTTPException(status_code=403, detail="You must be approved and online")
    order = await session.scalar(
        select(DeliveryOrder).where(DeliveryOrder.id == order_id).with_for_update()
    )
    if order is None or order.status != "awaiting_courier":
        raise HTTPException(status_code=409, detail="Delivery is no longer available")
    existing = await session.scalar(
        select(DeliveryAssignment.id).where(
            DeliveryAssignment.order_id == order.id,
            DeliveryAssignment.status.in_(["assigned", "accepted", "picked_up", "in_transit"]),
        )
    )
    if existing is not None:
        raise HTTPException(status_code=409, detail="Delivery has already been assigned")
    assignment = DeliveryAssignment(
        order_id=order.id,
        courier_profile_id=profile.id,
        assigned_by_user_id=user.id,
        status="accepted",
        accepted_at=datetime.now(UTC),
    )
    order.status = "accepted"
    session.add(assignment)
    await session.flush()
    session.add(DeliveryEvent(
        order_id=order.id,
        assignment_id=assignment.id,
        actor_user_id=user.id,
        event_type="courier_accepted",
        previous_status="awaiting_courier",
        new_status="accepted",
        details={},
    ))
    await session.commit()
    await session.refresh(order)
    result = CourierDeliveryResponse.model_validate(order)
    return result.model_copy(update={
        "assignment_id": assignment.id, "assignment_status": assignment.status,
        "accepted_at": assignment.accepted_at,
        "picked_up_at": assignment.picked_up_at,
        "delivered_at": assignment.delivered_at,
        "proof_filename": assignment.proof_filename,
        "proof_content_type": assignment.proof_content_type,
        "proof_file_size": assignment.proof_file_size,
    })


@router.patch("/me/deliveries/{assignment_id}/status", response_model=CourierDeliveryResponse)
async def update_delivery_status(
    assignment_id: UUID,
    payload: DeliveryStatusRequest,
    user: CurrentUser,
    session: SessionDep,
) -> CourierDeliveryResponse:
    profile = await _courier_profile(user, session)
    assignment = await session.scalar(
        select(DeliveryAssignment)
        .where(DeliveryAssignment.id == assignment_id)
        .where(DeliveryAssignment.courier_profile_id == profile.id)
        .with_for_update()
    )
    if assignment is None:
        raise HTTPException(status_code=404, detail="Delivery assignment not found")
    order = await session.get(DeliveryOrder, assignment.order_id)
    if order is None:
        raise HTTPException(status_code=404, detail="Delivery not found")
    transitions = {
        "accepted": {"picked_up"},
        "picked_up": {"in_transit"},
        "in_transit": {"delivered"},
    }
    if payload.status not in transitions.get(assignment.status, set()):
        raise HTTPException(status_code=409, detail="Invalid delivery status transition")
    previous = assignment.status
    assignment.status = payload.status
    order.status = payload.status
    now = datetime.now(UTC)
    if payload.status == "picked_up":
        assignment.picked_up_at = now
    elif payload.status == "delivered":
        assignment.delivered_at = now
    session.add(DeliveryEvent(
        order_id=order.id,
        assignment_id=assignment.id,
        actor_user_id=user.id,
        event_type=f"courier_{payload.status}",
        previous_status=previous,
        new_status=payload.status,
        details={"note": payload.note} if payload.note else {},
    ))
    await session.commit()
    await session.refresh(order)
    result = CourierDeliveryResponse.model_validate(order)
    return result.model_copy(update={"assignment_id": assignment.id,
                                     "assignment_status": assignment.status})


@router.post("/me/deliveries/{assignment_id}/incident", status_code=status.HTTP_201_CREATED)
async def report_delivery_incident(
    assignment_id: UUID,
    payload: DeliveryIncidentRequest,
    user: CurrentUser,
    session: SessionDep,
) -> dict[str, str]:
    profile = await _courier_profile(user, session)
    assignment = await session.scalar(
        select(DeliveryAssignment)
        .where(DeliveryAssignment.id == assignment_id)
        .where(DeliveryAssignment.courier_profile_id == profile.id)
        .with_for_update()
    )
    if assignment is None:
        raise HTTPException(status_code=404, detail="Delivery assignment not found")
    if assignment.status not in {"accepted", "picked_up", "in_transit"}:
        raise HTTPException(status_code=409, detail="Incident cannot be reported for this delivery")
    session.add(DeliveryEvent(
        order_id=assignment.order_id,
        assignment_id=assignment.id,
        actor_user_id=user.id,
        event_type="delivery_issue_reported",
        previous_status=assignment.status,
        new_status=assignment.status,
        details={"reason": payload.reason, "note": payload.note},
    ))
    session.add(AuditLog(
        actor_user_id=user.id,
        action="courier.delivery_incident_reported",
        entity_type="delivery_assignment",
        entity_id=str(assignment.id),
        details={"reason": payload.reason},
    ))
    await session.commit()
    return {"status": "reported"}
