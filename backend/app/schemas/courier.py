from uuid import UUID

from pydantic import BaseModel, ConfigDict


class CourierProfileResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: UUID
    courier_type: str
    verification_status: str
    availability: str
    vehicle_type: str | None
