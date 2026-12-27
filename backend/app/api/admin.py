from datetime import UTC, datetime
from typing import Annotated
from uuid import UUID

from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from backend.app.api.auth import PlatformAdmin
from backend.app.db import get_session
from backend.app.models.entities import AuditLog, CourierProfile, User
from backend.app.schemas.courier import (
    CourierProfileResponse,
    CourierReviewRequest,
)

router = APIRouter(prefix="/admin/couriers", tags=["administration"])
SessionDep = Annotated[AsyncSession, Depends(get_session)]


@router.get("", response_model=list[CourierProfileResponse])
async def list_couriers_for_review(
    _: PlatformAdmin,
    session: SessionDep,
    review_status: str = Query(default="submitted", alias="status"),
) -> list[CourierProfileResponse]:
    allowed = {"submitted", "under_review", "needs_information", "approved", "rejected"}
    if review_status not in allowed:
        raise HTTPException(status_code=422, detail="Invalid review status")
    profiles = await session.scalars(
        select(CourierProfile)
        .where(CourierProfile.courier_type == "external")
        .where(CourierProfile.verification_status == review_status)
        .order_by(CourierProfile.created_at.asc())
    )
    return [CourierProfileResponse.model_validate(item) for item in profiles.all()]


@router.patch("/{profile_id}/review", response_model=CourierProfileResponse)
async def review_courier(
    profile_id: UUID,
    payload: CourierReviewRequest,
    admin: PlatformAdmin,
    session: SessionDep,
) -> CourierProfileResponse:
    profile = await session.get(CourierProfile, profile_id)
    if profile is None or profile.courier_type != "external":
        raise HTTPException(status_code=404, detail="Courier profile not found")
    if profile.verification_status not in {"submitted", "under_review", "needs_information"}:
        raise HTTPException(status_code=409, detail="Courier profile is not awaiting review")

    previous_status = profile.verification_status
    profile.verification_status = payload.status
    if payload.status == "approved":
        profile.approved_at = datetime.now(UTC)
        profile.approved_by_user_id = admin.id
    else:
        profile.approved_at = None
        profile.approved_by_user_id = None
        profile.availability = "offline"

    session.add(AuditLog(
        actor_user_id=admin.id,
        action="courier.profile_reviewed",
        entity_type="courier_profile",
        entity_id=str(profile.id),
        details={
            "previous_status": previous_status,
            "new_status": payload.status,
            "reviewer_note": payload.reviewer_note,
        },
    ))
    await session.commit()
    await session.refresh(profile)
    return CourierProfileResponse.model_validate(profile)
