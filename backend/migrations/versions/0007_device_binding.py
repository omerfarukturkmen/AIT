"""One registered device per account.

Revision ID: 0007_device_binding
Revises: 0006_user_states
Create Date: 2026-12-10
"""

from alembic import op
import sqlalchemy as sa

revision = "0007_device_binding"
down_revision = "0006_user_states"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.add_column("users", sa.Column("device_hash", sa.String(), nullable=True))
    op.add_column(
        "auth_sessions", sa.Column("device_hash", sa.String(), nullable=True)
    )
    op.create_table(
        "device_changes",
        sa.Column("id", sa.Integer(), primary_key=True),
        sa.Column("user_id", sa.Integer(), sa.ForeignKey("users.id"), nullable=False),
        sa.Column("created_at", sa.DateTime(), nullable=False),
    )
    op.create_index("ix_device_changes_id", "device_changes", ["id"])
    op.create_index("ix_device_changes_user_id", "device_changes", ["user_id"])


def downgrade() -> None:
    op.drop_index("ix_device_changes_user_id", table_name="device_changes")
    op.drop_index("ix_device_changes_id", table_name="device_changes")
    op.drop_table("device_changes")
    op.drop_column("auth_sessions", "device_hash")
    op.drop_column("users", "device_hash")
