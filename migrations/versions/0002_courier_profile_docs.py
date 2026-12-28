"""Add courier profile details and document metadata."""
from alembic import op
import sqlalchemy as sa

revision = "0002_courier_profile_docs"
down_revision = "0001_initial"
branch_labels = None
depends_on = None


def upgrade():
    columns = [
        ("address", sa.String(240)), ("city", sa.String(100)), ("state", sa.String(100)),
        ("postal_code", sa.String(12)), ("emergency_contact_name", sa.String(160)),
        ("emergency_contact_phone", sa.String(20)), ("vehicle_make", sa.String(80)),
        ("vehicle_model", sa.String(80)), ("vehicle_year", sa.Integer()),
        ("vehicle_color", sa.String(40)), ("vehicle_plate", sa.String(20)),
    ]
    for name, column_type in columns:
        op.add_column("courier_profiles", sa.Column(name, column_type, nullable=True))
    for name, column_type in [("original_filename", sa.String(180)), ("content_type", sa.String(100)), ("file_size", sa.Integer())]:
        op.add_column("courier_verifications", sa.Column(name, column_type, nullable=True))


def downgrade():
    for name in ["original_filename", "content_type", "file_size"]:
        op.drop_column("courier_verifications", name)
    for name in ["address", "city", "state", "postal_code", "emergency_contact_name", "emergency_contact_phone", "vehicle_make", "vehicle_model", "vehicle_year", "vehicle_color", "vehicle_plate"]:
        op.drop_column("courier_profiles", name)
