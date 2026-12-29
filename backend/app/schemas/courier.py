from decimal import Decimal
from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field


class CourierProfileResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: UUID
    display_name: str | None = None
    phone_e164: str | None = None
    courier_type: str
    verification_status: str
    availability: str
    vehicle_type: str | None
    address: str | None = None
    city: str | None = None
    state: str | None = None
    postal_code: str | None = None
    emergency_contact_name: str | None = None
    emergency_contact_phone: str | None = None
    vehicle_make: str | None = None
    vehicle_model: str | None = None
    vehicle_year: int | None = None
    vehicle_color: str | None = None
    vehicle_plate: str | None = None


class CourierProfileUpdate(BaseModel):
    address: str | None = Field(default=None, max_length=240)
    city: str | None = Field(default=None, max_length=100)
    state: str | None = Field(default=None, max_length=100)
    postal_code: str | None = Field(default=None, max_length=12)
    emergency_contact_name: str | None = Field(default=None, max_length=160)
    emergency_contact_phone: str | None = Field(default=None, max_length=20)
    vehicle_type: str | None = Field(default=None, pattern="^(motorcycle|bicycle|car|van|walking)$")
    vehicle_make: str | None = Field(default=None, max_length=80)
    vehicle_model: str | None = Field(default=None, max_length=80)
    vehicle_year: int | None = Field(default=None, ge=1980, le=2100)
    vehicle_color: str | None = Field(default=None, max_length=40)
    vehicle_plate: str | None = Field(default=None, max_length=20)


class CourierReviewRequest(BaseModel):
    status: str = Field(pattern="^(approved|rejected|needs_information|suspended|revoked)$")
    reviewer_note: str | None = Field(default=None, max_length=1000)


class CourierDeliveryResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: UUID
    external_reference: str | None
    status: str
    pickup_address: dict
    delivery_address: dict
    instructions: str | None
    declared_value: Decimal | None = None
    assignment_id: UUID | None = None
    assignment_status: str | None = None
    recipient_name: str | None = None
    accepted_at: object | None = None
    picked_up_at: object | None = None
    delivered_at: object | None = None
    proof_filename: str | None = None
    proof_content_type: str | None = None
    proof_file_size: int | None = None


class DeliveryIncidentRequest(BaseModel):
    reason: str = Field(
        pattern="^(recipient_unavailable|wrong_address|damaged_package|safety_concern|other)$"
    )
    note: str | None = Field(default=None, max_length=1000)


class DeliveryStatusRequest(BaseModel):
    status: str = Field(pattern="^(picked_up|in_transit|delivered)$")
    note: str | None = Field(default=None, max_length=1000)


class CourierDocumentResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: UUID
    verification_type: str
    status: str
    original_filename: str | None = None
    content_type: str | None = None
    file_size: int | None = None
    reviewer_note: str | None = None
    reviewed_at: object | None = None


class CourierDocumentReviewRequest(BaseModel):
    status: str = Field(pattern="^(approved|rejected|needs_information)$")
    reviewer_note: str | None = Field(default=None, max_length=1000)
