from uuid import UUID

from typing import Annotated

from pydantic import BaseModel, ConfigDict, Field, StringConstraints

PhoneE164 = Annotated[str, StringConstraints(pattern=r"^\+[1-9]\d{7,14}$")]
Password = Annotated[str, Field(min_length=10, max_length=128)]


class RegisterRequest(BaseModel):
    phone_e164: PhoneE164
    display_name: str = Field(min_length=2, max_length=160)
    password: Password
    vehicle_type: str | None = Field(default=None, max_length=32)


class LoginRequest(BaseModel):
    phone_e164: PhoneE164
    password: str = Field(min_length=1, max_length=128)


class UserResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: UUID
    phone_e164: str
    display_name: str
    is_active: bool


class TokenResponse(BaseModel):
    access_token: str
    token_type: str = "bearer"
    expires_in: int
    user: UserResponse
