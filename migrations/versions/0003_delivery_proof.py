"""Add private delivery proof metadata."""
import sqlalchemy as sa
from alembic import op

revision = "0003_delivery_proof"
down_revision = "0002_courier_profile_docs"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.add_column(
        "delivery_assignments",
        sa.Column("proof_storage_key", sa.String(512), nullable=True),
    )
    op.add_column(
        "delivery_assignments",
        sa.Column("proof_filename", sa.String(180), nullable=True),
    )
    op.add_column(
        "delivery_assignments",
        sa.Column("proof_content_type", sa.String(100), nullable=True),
    )
    op.add_column("delivery_assignments", sa.Column("proof_file_size", sa.Integer(), nullable=True))


def downgrade() -> None:
    op.drop_column("delivery_assignments", "proof_file_size")
    op.drop_column("delivery_assignments", "proof_content_type")
    op.drop_column("delivery_assignments", "proof_filename")
    op.drop_column("delivery_assignments", "proof_storage_key")
