from uuid import uuid4

import pytest
from pydantic import ValidationError

from backend.app.schemas.courier import CourierReviewRequest, DeliveryStatusRequest


def test_courier_review_accepts_only_supported_decisions() -> None:
    assert CourierReviewRequest(status="approved").status == "approved"
    assert CourierReviewRequest(status="needs_information").status == "needs_information"


def test_courier_review_rejects_unknown_decision() -> None:
    with pytest.raises(ValidationError):
        CourierReviewRequest(status="delete_everything")


@pytest.mark.parametrize("status", ["picked_up", "in_transit", "delivered"])
def test_delivery_status_accepts_lifecycle_steps(status: str) -> None:
    assert DeliveryStatusRequest(status=status).status == status


def test_delivery_status_rejects_invalid_transition_value() -> None:
    with pytest.raises(ValidationError):
        DeliveryStatusRequest(status="cancelled")
