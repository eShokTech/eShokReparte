import uuid
from datetime import UTC, datetime
from pathlib import Path
from typing import Annotated
from uuid import UUID

from fastapi import APIRouter, Depends, File, Form, HTTPException, UploadFile
from fastapi.responses import FileResponse
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from backend.app.api.auth import CurrentUser, PlatformAdmin
from backend.app.core.config import settings
from backend.app.db import get_session
from backend.app.models.entities import AuditLog, CourierProfile, CourierVerification
from backend.app.schemas.courier import CourierDocumentResponse, CourierDocumentReviewRequest

router = APIRouter(tags=["courier documents"])
SessionDep = Annotated[AsyncSession, Depends(get_session)]
ALLOWED_TYPES = {
    "application/pdf": ".pdf",
    "image/jpeg": ".jpg",
    "image/png": ".png",
    "image/webp": ".webp",
}
ALLOWED_DOCUMENT_TYPES = {
    "identity_front", "identity_back", "driving_license", "vehicle_registration",
    "vehicle_insurance", "proof_of_address", "profile_photo",
}


async def _profile(user: CurrentUser, session: SessionDep) -> CourierProfile:
    profile = await session.scalar(select(CourierProfile).where(CourierProfile.user_id == user.id))
    if profile is None:
        raise HTTPException(status_code=404, detail="Courier profile not found")
    return profile


def _stored_path(key: str) -> Path:
    root = Path(settings.courier_document_storage_path).resolve()
    path = (root / key).resolve()
    if root not in path.parents:
        raise HTTPException(status_code=404, detail="Document not found")
    return path


@router.get("/couriers/me/documents", response_model=list[CourierDocumentResponse])
async def list_my_documents(user: CurrentUser, session: SessionDep):
    profile = await _profile(user, session)
    rows = await session.scalars(
        select(CourierVerification)
        .where(CourierVerification.courier_profile_id == profile.id)
        .order_by(CourierVerification.created_at.desc())
    )
    return [CourierDocumentResponse.model_validate(row) for row in rows.all()]


@router.post("/couriers/me/documents", response_model=CourierDocumentResponse, status_code=201)
async def upload_my_document(
    user: CurrentUser,
    session: SessionDep,
    document_type: Annotated[str, Form()],
    file: Annotated[UploadFile, File()],
):
    profile = await _profile(user, session)
    if profile.verification_status not in {"draft", "needs_information", "rejected"}:
        raise HTTPException(status_code=409, detail="Profile documents are locked during review")
    if document_type not in ALLOWED_DOCUMENT_TYPES:
        raise HTTPException(status_code=422, detail="Unsupported document type")
    content_type = (file.content_type or "").lower()
    suffix = ALLOWED_TYPES.get(content_type)
    if suffix is None:
        raise HTTPException(
            status_code=415,
            detail="Only PDF, JPEG, PNG and WEBP files are accepted",
        )
    content = await file.read(settings.courier_document_max_bytes + 1)
    if not content or len(content) > settings.courier_document_max_bytes:
        raise HTTPException(status_code=413, detail="Document is empty or exceeds the size limit")
    key = f"{uuid.uuid4().hex}{suffix}"
    destination = _stored_path(key)
    destination.parent.mkdir(parents=True, exist_ok=True)
    destination.write_bytes(content)
    original_name = Path(file.filename or "document").name[:180]
    record = CourierVerification(
        courier_profile_id=profile.id,
        verification_type=document_type,
        status="pending",
        document_storage_key=key,
        original_filename=original_name,
        content_type=content_type,
        file_size=len(content),
    )
    session.add(record)
    session.add(AuditLog(
        actor_user_id=user.id,
        action="courier.document_uploaded",
        entity_type="courier_verification",
        entity_id=str(record.id),
        details={"document_type": document_type, "file_size": len(content)},
    ))
    try:
        await session.commit()
        await session.refresh(record)
    except Exception:
        await session.rollback()
        destination.unlink(missing_ok=True)
        raise
    return CourierDocumentResponse.model_validate(record)


@router.get("/couriers/me/documents/{document_id}/file")
async def download_my_document(document_id: UUID, user: CurrentUser, session: SessionDep):
    profile = await _profile(user, session)
    record = await session.scalar(
        select(CourierVerification)
        .where(CourierVerification.id == document_id)
        .where(CourierVerification.courier_profile_id == profile.id)
    )
    if record is None or not record.document_storage_key:
        raise HTTPException(status_code=404, detail="Document not found")
    path = _stored_path(record.document_storage_key)
    if not path.is_file():
        raise HTTPException(status_code=404, detail="Document file is missing")
    return FileResponse(path, media_type=record.content_type or "application/octet-stream",
                        filename=record.original_filename or "document")


@router.get("/admin/couriers/{profile_id}/documents", response_model=list[CourierDocumentResponse])
async def list_courier_documents(profile_id: UUID, _: PlatformAdmin, session: SessionDep):
    profile = await session.get(CourierProfile, profile_id)
    if profile is None or profile.courier_type != "external":
        raise HTTPException(status_code=404, detail="Courier profile not found")
    rows = await session.scalars(
        select(CourierVerification)
        .where(CourierVerification.courier_profile_id == profile_id)
        .order_by(CourierVerification.created_at.asc())
    )
    return [CourierDocumentResponse.model_validate(row) for row in rows.all()]


@router.get("/admin/courier-documents/{document_id}/file")
async def download_courier_document(document_id: UUID, _: PlatformAdmin, session: SessionDep):
    record = await session.get(CourierVerification, document_id)
    if record is None or not record.document_storage_key:
        raise HTTPException(status_code=404, detail="Document not found")
    path = _stored_path(record.document_storage_key)
    if not path.is_file():
        raise HTTPException(status_code=404, detail="Document file is missing")
    return FileResponse(path, media_type=record.content_type or "application/octet-stream",
                        filename=record.original_filename or "document")


@router.patch(
    "/admin/courier-documents/{document_id}/review",
    response_model=CourierDocumentResponse,
)
async def review_courier_document(
    document_id: UUID,
    payload: CourierDocumentReviewRequest,
    admin: PlatformAdmin,
    session: SessionDep,
):
    record = await session.get(CourierVerification, document_id)
    if record is None:
        raise HTTPException(status_code=404, detail="Document not found")
    record.status = payload.status
    record.reviewer_user_id = admin.id
    record.reviewer_note = payload.reviewer_note
    record.reviewed_at = datetime.now(UTC)
    session.add(AuditLog(
        actor_user_id=admin.id,
        action="courier.document_reviewed",
        entity_type="courier_verification",
        entity_id=str(record.id),
        details={"status": payload.status, "document_type": record.verification_type},
    ))
    await session.commit()
    await session.refresh(record)
    return CourierDocumentResponse.model_validate(record)
