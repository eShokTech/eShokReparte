from decimal import Decimal
from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field


class CourierProfileResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: UUID
    courier_type: str
    verification_status: str
    availability: str
    vehicle_type: str | None


class CourierReviewRequest(BaseModel):
    status: str = Field(pattern="^(approved|rejected|needs_information)$")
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


class DeliveryIncidentRequest(BaseModel):
    reason: str = Field(
        pattern="^(recipient_unavailable|wrong_address|damaged_package|safety_concern|other)$"
    )
    note: str | None = Field(default=None, max_length=1000)


class DeliveryStatusRequest(BaseModel):
    status: str = Field(pattern="^(picked_up|in_transit|delivered)$")
    note: str | None = Field(default=None, max_length=1000)
