"""Group the sets of one exercise uploaded together.

Revision ID: 0005_analysis_sets
Revises: 0004_analysis_error_code
Create Date: 2026-12-04
"""

from alembic import op
import sqlalchemy as sa

revision = "0005_analysis_sets"
down_revision = "0004_analysis_error_code"
branch_labels = None
depends_on = None


def upgrade() -> None:
    with op.batch_alter_table("analysis_results") as batch:
        batch.add_column(sa.Column("set_group", sa.String(length=36)))
        batch.add_column(sa.Column("set_index", sa.Integer()))
        batch.create_index("ix_analysis_results_set_group", ["set_group"])


def downgrade() -> None:
    with op.batch_alter_table("analysis_results") as batch:
        batch.drop_index("ix_analysis_results_set_group")
        batch.drop_column("set_index")
        batch.drop_column("set_group")
