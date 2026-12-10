"""Free plan: a daily video limit; premium_until for paid memberships.

Revision ID: 0008_free_video_quota
Revises: 0007_device_binding
Create Date: 2026-12-10
"""

from alembic import op
import sqlalchemy as sa

revision = "0008_free_video_quota"
down_revision = "0007_device_binding"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.add_column("users", sa.Column("premium_until", sa.DateTime(), nullable=True))
    op.create_table(
        "video_uploads",
        sa.Column("id", sa.Integer(), primary_key=True),
        sa.Column("user_id", sa.Integer(), sa.ForeignKey("users.id"), nullable=False),
        sa.Column("analysis_id", sa.Integer(), nullable=True),
        sa.Column("created_at", sa.DateTime(), nullable=False),
        sa.Column("refunded_at", sa.DateTime(), nullable=True),
    )
    op.create_index("ix_video_uploads_id", "video_uploads", ["id"])
    op.create_index("ix_video_uploads_user_id", "video_uploads", ["user_id"])
    op.create_index("ix_video_uploads_analysis_id", "video_uploads", ["analysis_id"])


def downgrade() -> None:
    op.drop_index("ix_video_uploads_analysis_id", table_name="video_uploads")
    op.drop_index("ix_video_uploads_user_id", table_name="video_uploads")
    op.drop_index("ix_video_uploads_id", table_name="video_uploads")
    op.drop_table("video_uploads")
    op.drop_column("users", "premium_until")
