from uuid import uuid4

import jwt
import pytest

from backend.app.core.security import (
    create_access_token,
    decode_access_token,
    hash_password,
    verify_password,
)


def test_password_hash_is_not_plaintext_and_verifies() -> None:
    password = "Correct-Horse-Battery-42"
    hashed = hash_password(password)
    assert hashed != password
    assert verify_password(password, hashed)
    assert not verify_password("wrong-password", hashed)


def test_access_token_round_trip() -> None:
    user_id = uuid4()
    token = create_access_token(user_id)
    assert decode_access_token(token) == user_id


def test_access_token_rejects_tampering() -> None:
    token = create_access_token(uuid4())
    with pytest.raises(jwt.InvalidTokenError):
        decode_access_token(token + "tampered")
