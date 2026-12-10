"""redesign hybrid database architecture

Revision ID: 92dc8af62d36
Revises: 
Create Date: 2026-12-10 18:07:37.937465

"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa
from sqlalchemy import inspect, text
from sqlalchemy.dialects import mysql

# revision identifiers, used by Alembic.
revision: str = '92dc8af62d36'
down_revision: Union[str, Sequence[str], None] = None
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def _has_column(inspector, table_name: str, col_name: str) -> bool:
    return any(c["name"] == col_name for c in inspector.get_columns(table_name))


def _has_index(inspector, table_name: str, index_name: str) -> bool:
    return any(i["name"] == index_name for i in inspector.get_indexes(table_name))


def _has_fk(inspector, table_name: str, fk_name: str) -> bool:
    return any(fk["name"] == fk_name for fk in inspector.get_foreign_keys(table_name))


def _has_unique(inspector, table_name: str, uq_name: str) -> bool:
    return any(uq["name"] == uq_name for uq in inspector.get_unique_constraints(table_name))


def upgrade() -> None:
    """Safely migrate the 5-table schema to the 12-table hybrid architecture while preserving all data."""
    bind = op.get_bind()
    insp = inspect(bind)

    # 1. Create `roles` table if needed and seed default roles
    if not insp.has_table("roles"):
        op.create_table(
            "roles",
            sa.Column("id", sa.Integer(), primary_key=True),
            sa.Column("name", sa.String(length=50), nullable=False),
            sa.Column("description", sa.String(length=255), nullable=True),
            sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.text("now()"), nullable=False),
        )
        op.create_index("ix_roles_id", "roles", ["id"], unique=False)
        op.create_index("ix_roles_name", "roles", ["name"], unique=True)

    # Seed 'user' and 'admin' roles idempotently
    for role_name, desc in [
        ("user", "Standard registered user"),
        ("admin", "Platform administrator"),
    ]:
        exists = bind.execute(
            text("SELECT id FROM roles WHERE name = :name"),
            {"name": role_name},
        ).fetchone()
        if not exists:
            bind.execute(
                text("INSERT INTO roles (name, description) VALUES (:name, :desc)"),
                {"name": role_name, "desc": desc},
            )

    user_role_id = bind.execute(text("SELECT id FROM roles WHERE name = 'user'")).scalar()
    admin_role_id = bind.execute(text("SELECT id FROM roles WHERE name = 'admin'")).scalar()

    # 2. Migrate `users` table: add role_id + updated_at, migrate old enum `role`, then drop `role`
    insp = inspect(bind)
    if not _has_column(insp, "users", "role_id"):
        op.add_column("users", sa.Column("role_id", sa.Integer(), nullable=True))
    if not _has_column(insp, "users", "updated_at"):
        op.add_column(
            "users",
            sa.Column("updated_at", sa.DateTime(timezone=True), server_default=sa.text("now()"), nullable=False),
        )

    insp = inspect(bind)
    if _has_column(insp, "users", "role"):
        bind.execute(
            text("UPDATE users SET role_id = :admin_id WHERE LOWER(CAST(role AS CHAR)) = 'admin'"),
            {"admin_id": admin_role_id},
        )
        bind.execute(
            text("UPDATE users SET role_id = :user_id WHERE role_id IS NULL"),
            {"user_id": user_role_id},
        )
    else:
        bind.execute(
            text("UPDATE users SET role_id = :user_id WHERE role_id IS NULL"),
            {"user_id": user_role_id},
        )

    op.alter_column("users", "role_id", existing_type=sa.Integer(), nullable=False)
    insp = inspect(bind)
    if not _has_index(insp, "users", "ix_users_role_id"):
        op.create_index("ix_users_role_id", "users", ["role_id"], unique=False)
    if not _has_fk(insp, "users", "fk_users_role_id"):
        op.create_foreign_key("fk_users_role_id", "users", "roles", ["role_id"], ["id"], ondelete="RESTRICT")
    if _has_column(insp, "users", "role"):
        op.drop_column("users", "role")

    # 3. Create `user_settings` if needed and seed defaults for existing users
    insp = inspect(bind)
    if not insp.has_table("user_settings"):
        op.create_table(
            "user_settings",
            sa.Column("id", sa.Integer(), primary_key=True),
            sa.Column("user_id", sa.Integer(), sa.ForeignKey("users.id", ondelete="CASCADE"), nullable=False),
            sa.Column("playback_speed", sa.Float(), nullable=False, server_default="1.0"),
            sa.Column("preferred_language", sa.String(length=20), nullable=False, server_default="en"),
            sa.Column("preferred_voice", sa.String(length=100), nullable=True),
            sa.Column("theme", sa.Enum("light", "dark", "system", name="thememode"), nullable=False, server_default="system"),
            sa.Column("updated_at", sa.DateTime(timezone=True), server_default=sa.text("now()"), nullable=False),
        )
        op.create_index("ix_user_settings_id", "user_settings", ["id"], unique=False)
        op.create_index("ix_user_settings_user_id", "user_settings", ["user_id"], unique=True)

    user_ids = [r[0] for r in bind.execute(text("SELECT id FROM users")).fetchall()]
    for uid in user_ids:
        has_settings = bind.execute(
            text("SELECT id FROM user_settings WHERE user_id = :uid"),
            {"uid": uid},
        ).fetchone()
        if not has_settings:
            bind.execute(
                text(
                    "INSERT INTO user_settings (user_id, playback_speed, preferred_language, theme) "
                    "VALUES (:uid, 1.0, 'en', 'system')"
                ),
                {"uid": uid},
            )

    # 4. Update `documents` (add updated_at)
    insp = inspect(bind)
    if not _has_column(insp, "documents", "updated_at"):
        op.add_column(
            "documents",
            sa.Column("updated_at", sa.DateTime(timezone=True), server_default=sa.text("now()"), nullable=False),
        )

    # 5. Create `document_shares` if needed
    insp = inspect(bind)
    if not insp.has_table("document_shares"):
        op.create_table(
            "document_shares",
            sa.Column("id", sa.Integer(), primary_key=True),
            sa.Column("document_id", sa.Integer(), sa.ForeignKey("documents.id", ondelete="CASCADE"), nullable=False),
            sa.Column("shared_by_user_id", sa.Integer(), sa.ForeignKey("users.id", ondelete="CASCADE"), nullable=False),
            sa.Column("shared_with_user_id", sa.Integer(), sa.ForeignKey("users.id", ondelete="CASCADE"), nullable=False),
            sa.Column("permission", sa.Enum("view", "listen", "edit", name="sharepermission"), nullable=False, server_default="listen"),
            sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.text("now()"), nullable=False),
            sa.UniqueConstraint("document_id", "shared_with_user_id", name="uq_document_share_doc_user"),
        )
        op.create_index("ix_document_shares_id", "document_shares", ["id"], unique=False)
        op.create_index("ix_document_shares_document_id", "document_shares", ["document_id"], unique=False)
        op.create_index("ix_document_shares_shared_by_user_id", "document_shares", ["shared_by_user_id"], unique=False)
        op.create_index("ix_document_shares_shared_with_user_id", "document_shares", ["shared_with_user_id"], unique=False)

    # 6. Create `audiobooks` & `audio_assets` if needed
    insp = inspect(bind)
    if not insp.has_table("audiobooks"):
        op.create_table(
            "audiobooks",
            sa.Column("id", sa.Integer(), primary_key=True),
            sa.Column("document_id", sa.Integer(), sa.ForeignKey("documents.id", ondelete="CASCADE"), nullable=False),
            sa.Column("title", sa.String(length=255), nullable=False),
            sa.Column("version_type", sa.Enum("full", "summary", name="audiobookversiontype"), nullable=False, server_default="full"),
            sa.Column("language", sa.String(length=20), nullable=False, server_default="en"),
            sa.Column("voice_name", sa.String(length=100), nullable=True),
            sa.Column("tts_provider", sa.String(length=50), nullable=True),
            sa.Column("total_duration_seconds", sa.Float(), nullable=False, server_default="0.0"),
            sa.Column("status", sa.Enum("pending", "processing", "completed", "failed", name="jobstatus"), nullable=False, server_default="pending"),
            sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.text("now()"), nullable=False),
            sa.Column("updated_at", sa.DateTime(timezone=True), server_default=sa.text("now()"), nullable=False),
        )
        op.create_index("ix_audiobooks_id", "audiobooks", ["id"], unique=False)
        op.create_index("ix_audiobooks_document_id", "audiobooks", ["document_id"], unique=False)
        op.create_index("ix_audiobooks_status", "audiobooks", ["status"], unique=False)

    insp = inspect(bind)
    if not insp.has_table("audio_assets"):
        op.create_table(
            "audio_assets",
            sa.Column("id", sa.Integer(), primary_key=True),
            sa.Column("audiobook_id", sa.Integer(), sa.ForeignKey("audiobooks.id", ondelete="CASCADE"), nullable=False),
            sa.Column("chapter_id", sa.Integer(), sa.ForeignKey("chapters.id", ondelete="CASCADE"), nullable=False),
            sa.Column("chunk_index", sa.Integer(), nullable=False, server_default="0"),
            sa.Column("file_url", sa.String(length=1024), nullable=False),
            sa.Column("file_format", sa.String(length=20), nullable=False, server_default="mp3"),
            sa.Column("duration_seconds", sa.Float(), nullable=False, server_default="0.0"),
            sa.Column("file_size_bytes", sa.Integer(), nullable=True),
            sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.text("now()"), nullable=False),
            sa.UniqueConstraint("audiobook_id", "chapter_id", "chunk_index", name="uq_audio_assets_ab_chap_chunk"),
        )
        op.create_index("ix_audio_assets_id", "audio_assets", ["id"], unique=False)
        op.create_index("ix_audio_assets_audiobook_id", "audio_assets", ["audiobook_id"], unique=False)
        op.create_index("ix_audio_assets_chapter_id", "audio_assets", ["chapter_id"], unique=False)

    # 7. Migrate any existing chapter audio into `audiobooks` + `audio_assets`, then update `chapters`
    insp = inspect(bind)
    doc_to_ab = {}
    if _has_column(insp, "chapters", "audio_file_url"):
        chap_rows = bind.execute(
            text(
                "SELECT c.id, c.document_id, c.audio_file_url, c.duration_seconds, d.title, d.source_language "
                "FROM chapters c JOIN documents d ON d.id = c.document_id "
                "WHERE c.audio_file_url IS NOT NULL AND c.audio_file_url != ''"
            )
        ).fetchall()
        for c_id, d_id, a_url, dur, doc_title, src_lang in chap_rows:
            if d_id not in doc_to_ab:
                bind.execute(
                    text(
                        "INSERT INTO audiobooks (document_id, title, version_type, language, status, total_duration_seconds) "
                        "VALUES (:did, :title, 'full', :lang, 'completed', 0.0)"
                    ),
                    {"did": d_id, "title": doc_title or f"Audiobook #{d_id}", "lang": src_lang or "en"},
                )
                ab_id = bind.execute(text("SELECT LAST_INSERT_ID()")).scalar()
                doc_to_ab[d_id] = ab_id
            ab_id = doc_to_ab[d_id]
            fmt = "wav" if str(a_url).lower().endswith(".wav") else "mp3"
            bind.execute(
                text(
                    "INSERT INTO audio_assets (audiobook_id, chapter_id, chunk_index, file_url, file_format, duration_seconds) "
                    "VALUES (:ab_id, :cid, 0, :url, :fmt, :dur)"
                ),
                {"ab_id": ab_id, "cid": c_id, "url": a_url, "fmt": fmt, "dur": float(dur or 0.0)},
            )
            bind.execute(
                text("UPDATE audiobooks SET total_duration_seconds = total_duration_seconds + :dur WHERE id = :ab_id"),
                {"dur": float(dur or 0.0), "ab_id": ab_id},
            )

    insp = inspect(bind)
    if not _has_unique(insp, "chapters", "uq_chapters_doc_num"):
        op.create_unique_constraint("uq_chapters_doc_num", "chapters", ["document_id", "chapter_number"])
    if _has_column(insp, "chapters", "audio_file_url"):
        op.drop_column("chapters", "audio_file_url")
    if _has_column(insp, "chapters", "duration_seconds"):
        op.drop_column("chapters", "duration_seconds")

    # 8. Update `processing_jobs` (add audiobook_id FK)
    insp = inspect(bind)
    if not _has_column(insp, "processing_jobs", "audiobook_id"):
        op.add_column("processing_jobs", sa.Column("audiobook_id", sa.Integer(), nullable=True))
    insp = inspect(bind)
    if not _has_index(insp, "processing_jobs", "ix_processing_jobs_audiobook_id"):
        op.create_index("ix_processing_jobs_audiobook_id", "processing_jobs", ["audiobook_id"], unique=False)
    if not _has_fk(insp, "processing_jobs", "fk_processing_jobs_audiobook_id"):
        op.create_foreign_key(
            "fk_processing_jobs_audiobook_id",
            "processing_jobs",
            "audiobooks",
            ["audiobook_id"],
            ["id"],
            ondelete="SET NULL",
        )

    # 9. Update `listening_progress`: migrate document_id -> audiobook_id
    insp = inspect(bind)
    if not _has_column(insp, "listening_progress", "audiobook_id"):
        op.add_column("listening_progress", sa.Column("audiobook_id", sa.Integer(), nullable=True))

    insp = inspect(bind)
    if _has_column(insp, "listening_progress", "document_id"):
        lp_rows = bind.execute(
            text("SELECT id, document_id FROM listening_progress WHERE audiobook_id IS NULL")
        ).fetchall()
        for lp_id, d_id in lp_rows:
            if d_id not in doc_to_ab:
                existing_ab = bind.execute(
                    text("SELECT id FROM audiobooks WHERE document_id = :did LIMIT 1"),
                    {"did": d_id},
                ).scalar()
                if not existing_ab:
                    doc_row = bind.execute(
                        text("SELECT title, source_language FROM documents WHERE id = :did"),
                        {"did": d_id},
                    ).fetchone()
                    bind.execute(
                        text(
                            "INSERT INTO audiobooks (document_id, title, version_type, language, status, total_duration_seconds) "
                            "VALUES (:did, :title, 'full', :lang, 'pending', 0.0)"
                        ),
                        {
                            "did": d_id,
                            "title": (doc_row[0] if doc_row else f"Audiobook #{d_id}"),
                            "lang": (doc_row[1] if doc_row else "en"),
                        },
                    )
                    existing_ab = bind.execute(text("SELECT LAST_INSERT_ID()")).scalar()
                doc_to_ab[d_id] = existing_ab
            bind.execute(
                text("UPDATE listening_progress SET audiobook_id = :ab_id WHERE id = :lp_id"),
                {"ab_id": doc_to_ab[d_id], "lp_id": lp_id},
            )

    op.alter_column("listening_progress", "audiobook_id", existing_type=sa.Integer(), nullable=False)
    insp = inspect(bind)
    if _has_fk(insp, "listening_progress", "listening_progress_ibfk_2"):
        op.drop_constraint("listening_progress_ibfk_2", "listening_progress", type_="foreignkey")
    if _has_index(insp, "listening_progress", "ix_listening_progress_document_id"):
        op.drop_index("ix_listening_progress_document_id", table_name="listening_progress")
    if _has_column(insp, "listening_progress", "document_id"):
        op.drop_column("listening_progress", "document_id")

    insp = inspect(bind)
    if not _has_index(insp, "listening_progress", "ix_listening_progress_audiobook_id"):
        op.create_index("ix_listening_progress_audiobook_id", "listening_progress", ["audiobook_id"], unique=False)
    if not _has_unique(insp, "listening_progress", "uq_listening_progress_user_audiobook"):
        op.create_unique_constraint(
            "uq_listening_progress_user_audiobook",
            "listening_progress",
            ["user_id", "audiobook_id"],
        )
    if not _has_fk(insp, "listening_progress", "fk_listening_progress_audiobook_id"):
        op.create_foreign_key(
            "fk_listening_progress_audiobook_id",
            "listening_progress",
            "audiobooks",
            ["audiobook_id"],
            ["id"],
            ondelete="CASCADE",
        )

    # 10. Create `downloaded_books` and `sync_queue` if needed
    insp = inspect(bind)
    if not insp.has_table("downloaded_books"):
        op.create_table(
            "downloaded_books",
            sa.Column("id", sa.Integer(), primary_key=True),
            sa.Column("user_id", sa.Integer(), sa.ForeignKey("users.id", ondelete="CASCADE"), nullable=False),
            sa.Column("audiobook_id", sa.Integer(), sa.ForeignKey("audiobooks.id", ondelete="CASCADE"), nullable=False),
            sa.Column("download_status", sa.Enum("pending", "downloading", "completed", "failed", "removed", name="downloadstatus"), nullable=False, server_default="pending"),
            sa.Column("local_storage_key", sa.String(length=255), nullable=True),
            sa.Column("file_size_bytes", sa.Integer(), nullable=True),
            sa.Column("downloaded_at", sa.DateTime(timezone=True), nullable=True),
            sa.Column("updated_at", sa.DateTime(timezone=True), server_default=sa.text("now()"), nullable=False),
            sa.UniqueConstraint("user_id", "audiobook_id", name="uq_downloaded_books_user_audiobook"),
        )
        op.create_index("ix_downloaded_books_id", "downloaded_books", ["id"], unique=False)
        op.create_index("ix_downloaded_books_user_id", "downloaded_books", ["user_id"], unique=False)
        op.create_index("ix_downloaded_books_audiobook_id", "downloaded_books", ["audiobook_id"], unique=False)
        op.create_index("ix_downloaded_books_download_status", "downloaded_books", ["download_status"], unique=False)

    insp = inspect(bind)
    if not insp.has_table("sync_queue"):
        op.create_table(
            "sync_queue",
            sa.Column("id", sa.Integer(), primary_key=True),
            sa.Column("user_id", sa.Integer(), sa.ForeignKey("users.id", ondelete="CASCADE"), nullable=False),
            sa.Column("entity_type", sa.String(length=50), nullable=False),
            sa.Column("entity_id", sa.Integer(), nullable=False),
            sa.Column("operation", sa.String(length=50), nullable=False),
            sa.Column("payload_json", sa.Text(), nullable=True),
            sa.Column("idempotency_key", sa.String(length=128), nullable=False),
            sa.Column("status", sa.Enum("pending", "processing", "completed", "failed", name="jobstatus"), nullable=False, server_default="pending"),
            sa.Column("retry_count", sa.Integer(), nullable=False, server_default="0"),
            sa.Column("error_message", sa.Text(), nullable=True),
            sa.Column("client_updated_at", sa.DateTime(timezone=True), nullable=False),
            sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.text("now()"), nullable=False),
            sa.Column("updated_at", sa.DateTime(timezone=True), server_default=sa.text("now()"), nullable=False),
        )
        op.create_index("ix_sync_queue_id", "sync_queue", ["id"], unique=False)
        op.create_index("ix_sync_queue_user_id", "sync_queue", ["user_id"], unique=False)
        op.create_index("ix_sync_queue_idempotency_key", "sync_queue", ["idempotency_key"], unique=True)
        op.create_index("ix_sync_queue_status", "sync_queue", ["status"], unique=False)


def downgrade() -> None:
    """Revert schema back to the 5-table structure while preserving users and documents."""
    bind = op.get_bind()

    op.add_column("users", sa.Column("role", mysql.ENUM("user", "admin", collation="utf8mb4_unicode_ci"), nullable=False, server_default="user"))
    bind.execute(
        text(
            "UPDATE users u JOIN roles r ON r.id = u.role_id "
            "SET u.role = CASE WHEN r.name = 'admin' THEN 'admin' ELSE 'user' END"
        )
    )
    op.drop_constraint("fk_users_role_id", "users", type_="foreignkey")
    op.drop_index("ix_users_role_id", table_name="users")
    op.drop_column("users", "updated_at")
    op.drop_column("users", "role_id")

    op.drop_constraint("fk_processing_jobs_audiobook_id", "processing_jobs", type_="foreignkey")
    op.drop_index("ix_processing_jobs_audiobook_id", table_name="processing_jobs")
    op.drop_column("processing_jobs", "audiobook_id")

    op.add_column("listening_progress", sa.Column("document_id", mysql.INTEGER(), autoincrement=False, nullable=True))
    bind.execute(
        text(
            "UPDATE listening_progress lp JOIN audiobooks ab ON ab.id = lp.audiobook_id "
            "SET lp.document_id = ab.document_id"
        )
    )
    op.drop_constraint("fk_listening_progress_audiobook_id", "listening_progress", type_="foreignkey")
    op.drop_constraint("uq_listening_progress_user_audiobook", "listening_progress", type_="unique")
    op.drop_index("ix_listening_progress_audiobook_id", table_name="listening_progress")
    op.drop_column("listening_progress", "audiobook_id")
    op.alter_column("listening_progress", "document_id", existing_type=mysql.INTEGER(), nullable=False)
    op.create_index("ix_listening_progress_document_id", "listening_progress", ["document_id"], unique=False)
    op.create_foreign_key("listening_progress_ibfk_2", "listening_progress", "documents", ["document_id"], ["id"], ondelete="CASCADE")

    op.drop_column("documents", "updated_at")
    op.add_column("chapters", sa.Column("duration_seconds", mysql.FLOAT(), nullable=True))
    op.add_column("chapters", sa.Column("audio_file_url", mysql.VARCHAR(collation="utf8mb4_unicode_ci", length=1024), nullable=True))
    op.drop_constraint("uq_chapters_doc_num", "chapters", type_="unique")

    op.drop_table("sync_queue")
    op.drop_table("downloaded_books")
    op.drop_table("audio_assets")
    op.drop_table("audiobooks")
    op.drop_table("document_shares")
    op.drop_table("user_settings")
    op.drop_table("roles")
