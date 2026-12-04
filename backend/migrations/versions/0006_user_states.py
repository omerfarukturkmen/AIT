"""Keep app data (weights, program, favorites, photo) on the server.

Revision ID: 0006_user_states
Revises: 0005_analysis_sets
Create Date: 2026-12-04
"""

from alembic import op
import sqlalchemy as sa

revision = "0006_user_states"
down_revision = "0005_analysis_sets"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.create_table(
        "user_states",
        sa.Column("id", sa.Integer(), primary_key=True),
        sa.Column("user_id", sa.Integer(), sa.ForeignKey("users.id"), nullable=False),
        sa.Column("name", sa.String(length=40), nullable=False),
        sa.Column("data", sa.Text(), nullable=False),
        sa.Column("updated_at", sa.BigInteger(), nullable=False),
        sa.UniqueConstraint("user_id", "name"),
    )
    op.create_index("ix_user_states_id", "user_states", ["id"])
    op.create_index("ix_user_states_user_id", "user_states", ["user_id"])


def downgrade() -> None:
    op.drop_index("ix_user_states_user_id", table_name="user_states")
    op.drop_index("ix_user_states_id", table_name="user_states")
    op.drop_table("user_states")
