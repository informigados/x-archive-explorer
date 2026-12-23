"""Persist the boundaries of a partially imported X timeline."""

import sqlalchemy as sa
from alembic import op


revision = "ba1e591dd410"
down_revision = "8b1f6d2a77c4"
branch_labels = None
depends_on = None


def upgrade():
    op.add_column("api_sync_states", sa.Column("pending_until_id", sa.String(length=64)))
    op.add_column("api_sync_states", sa.Column("pending_max_id", sa.String(length=64)))
    op.create_index("ix_users_is_system_default", "users", ["is_system_default"], if_not_exists=True)


def downgrade():
    op.drop_index("ix_users_is_system_default", table_name="users", if_exists=True)
    with op.batch_alter_table("api_sync_states") as batch:
        batch.drop_column("pending_max_id")
        batch.drop_column("pending_until_id")
