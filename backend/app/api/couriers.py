from datetime import UTC, datetime
from typing import Annotated

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from backend.app.api.auth import CurrentUser
from backend.app.db import get_session
from backend.app.models.entities import AuditLog, CourierProfile
from backend.app.schemas.courier import CourierProfileResponse

router = APIRouter(prefix="/couriers", tags=["couriers"])
SessionDep = Annotated[AsyncSession, Depends(get_session)]


@router.get("/me", response_model=CourierProfileResponse)
async def my_courier_profile(user: CurrentUser, session: SessionDep) -> CourierProfileResponse:
    profile = await session.scalar(
        select(CourierProfile).where(CourierProfile.user_id == user.id)
    )
    if profile is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Courier profile not found",
        )
    return CourierProfileResponse.model_validate(profile)


@router.post("/me/submit", response_model=CourierProfileResponse)
async def submit_profile(user: CurrentUser, session: SessionDep) -> CourierProfileResponse:
    profile = await session.scalar(
        select(CourierProfile).where(CourierProfile.user_id == user.id)
    )
    if profile is None:
        raise HTTPException(status_code=404, detail="Courier profile not found")
    if profile.verification_status not in {"draft", "needs_information", "rejected"}:
        raise HTTPException(status_code=409, detail="Profile cannot be submitted in its current state")
    if not profile.vehicle_type:
        raise HTTPException(status_code=422, detail="Vehicle type is required before review")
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
    profile = await session.scalar(
        select(CourierProfile).where(CourierProfile.user_id == user.id)
    )
    if profile is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Courier profile not found",
        )
    if profile.verification_status != "approved":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Courier must be approved before going online",
        )
    profile.availability = "available" if available else "offline"
    await session.commit()
    await session.refresh(profile)
    return CourierProfileResponse.model_validate(profile)
