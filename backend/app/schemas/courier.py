from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field, field_validator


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
