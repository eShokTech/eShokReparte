from backend.app.models import Base


def test_initial_domain_schema_contains_tenant_and_delivery_tables() -> None:
    expected = {
        "organizations",
        "users",
        "organization_members",
        "courier_profiles",
        "courier_verifications",
        "delivery_orders",
        "delivery_assignments",
        "delivery_events",
        "courier_location_pings",
        "audit_logs",
    }
    assert expected.issubset(Base.metadata.tables.keys())
