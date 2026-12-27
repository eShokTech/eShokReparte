from decimal import Decimal
from typing import Any
from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field


class DeliveryOrderCreateRequest(BaseModel):
    external_reference: str | None = Field(default=None, max_length=120)
    pickup_address: dict[str, Any]
    delivery_address: dict[str, Any]
    recipient_name: str | None = Field(default=None, max_length=160)
    instructions: str | None = Field(default=None, max_length=2000)
    declared_value: Decimal | None = Field(default=None, ge=0, le=9999999999)


class DeliveryOrderResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: UUID
    external_reference: str | None
    status: str
    pickup_address: dict[str, Any]
    delivery_address: dict[str, Any]
    recipient_name: str | None
    instructions: str | None
    declared_value: Decimal | None
