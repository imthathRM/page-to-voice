import enum
from datetime import datetime, timezone
from sqlalchemy import (
    Column,
    Integer,
    String,
    Boolean,
    Float,
    Text,
    DateTime,
    ForeignKey,
    UniqueConstraint,
    Enum as SAEnum,
    func,
)
from sqlalchemy.orm import relationship
from database import Base


def utc_now() -> datetime:
    """Return timezone-aware UTC timestamp."""
    return datetime.now(timezone.utc)


class UserRole(str, enum.Enum):
    USER = "user"
    ADMIN = "admin"


class DocumentMode(str, enum.Enum):
    BOOK = "book"
    DOCUMENT = "document"


class JobStatus(str, enum.Enum):
    PENDING = "pending"
    PROCESSING = "processing"
    COMPLETED = "completed"
    FAILED = "failed"


class ThemeMode(str, enum.Enum):
    LIGHT = "light"
    DARK = "dark"
    SYSTEM = "system"


class SharePermission(str, enum.Enum):
    VIEW = "view"
    LISTEN = "listen"
    EDIT = "edit"


class AudiobookVersionType(str, enum.Enum):
    FULL = "full"
    SUMMARY = "summary"


class DownloadStatus(str, enum.Enum):
    PENDING = "pending"
    DOWNLOADING = "downloading"
    COMPLETED = "completed"
    FAILED = "failed"
    REMOVED = "removed"


class AudioAssetScope(str, enum.Enum):
    CHAPTER = "chapter"
    FULL_BOOK = "full_book"


class Role(Base):
    """Normalized role definitions for RBAC (e.g. 'user', 'admin')."""
    __tablename__ = "roles"

    id = Column(Integer, primary_key=True, index=True)
    name = Column(String(50), unique=True, index=True, nullable=False)
    description = Column(String(255), nullable=True)
    created_at = Column(
        DateTime(timezone=True),
        default=utc_now,
        server_default=func.now(),
        nullable=False,
    )

    users = relationship("User", back_populates="role_obj")


class User(Base):
    """Registered user account."""
    __tablename__ = "users"

    id = Column(Integer, primary_key=True, index=True)
    role_id = Column(
        Integer,
        ForeignKey("roles.id", ondelete="RESTRICT"),
        nullable=False,
        index=True,
    )
    username = Column(String(100), nullable=False)
    email = Column(String(255), unique=True, index=True, nullable=False)
    password_hash = Column(String(255), nullable=False)
    is_active = Column(Boolean, default=True, nullable=False)
    created_at = Column(
        DateTime(timezone=True),
        default=utc_now,
        server_default=func.now(),
        nullable=False,
    )
    updated_at = Column(
        DateTime(timezone=True),
        default=utc_now,
        server_default=func.now(),
        onupdate=utc_now,
        nullable=False,
    )

    # Relationships
    role_obj = relationship("Role", back_populates="users", lazy="joined")
    settings = relationship(
        "UserSettings",
        back_populates="user",
        uselist=False,
        cascade="all, delete-orphan",
        passive_deletes=True,
    )
    documents = relationship(
        "Document",
        back_populates="user",
        cascade="all, delete-orphan",
        passive_deletes=True,
    )
    shared_by_me = relationship(
        "DocumentShare",
        foreign_keys="DocumentShare.shared_by_user_id",
        back_populates="shared_by_user",
        cascade="all, delete-orphan",
        passive_deletes=True,
    )
    shared_with_me = relationship(
        "DocumentShare",
        foreign_keys="DocumentShare.shared_with_user_id",
        back_populates="shared_with_user",
        cascade="all, delete-orphan",
        passive_deletes=True,
    )
    listening_progress = relationship(
        "ListeningProgress",
        back_populates="user",
        cascade="all, delete-orphan",
        passive_deletes=True,
    )
    downloaded_books = relationship(
        "DownloadedBook",
        back_populates="user",
        cascade="all, delete-orphan",
        passive_deletes=True,
    )
    sync_queue = relationship(
        "SyncQueue",
        back_populates="user",
        cascade="all, delete-orphan",
        passive_deletes=True,
    )

    @property
    def role(self) -> str:
        """Return the role name string for serialization and permission checks."""
        return self.role_obj.name if self.role_obj else UserRole.USER.value


class UserSettings(Base):
    """Per-user playback, language, voice, and UI theme preferences (1:1 with users)."""
    __tablename__ = "user_settings"

    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(
        Integer,
        ForeignKey("users.id", ondelete="CASCADE"),
        unique=True,
        nullable=False,
        index=True,
    )
    playback_speed = Column(Float, default=1.0, nullable=False)
    preferred_language = Column(String(20), default="en", nullable=False)
    preferred_voice = Column(String(100), nullable=True)
    theme = Column(
        SAEnum(ThemeMode, values_callable=lambda x: [e.value for e in x]),
        default=ThemeMode.SYSTEM,
        nullable=False,
    )
    updated_at = Column(
        DateTime(timezone=True),
        default=utc_now,
        server_default=func.now(),
        onupdate=utc_now,
        nullable=False,
    )

    user = relationship("User", back_populates="settings")


class Document(Base):
    """Uploaded source document or book."""
    __tablename__ = "documents"

    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(
        Integer,
        ForeignKey("users.id", ondelete="CASCADE"),
        nullable=False,
        index=True,
    )
    title = Column(String(255), nullable=False)
    file_type = Column(String(50), nullable=False)
    source_file_url = Column(String(1024), nullable=False)
    mode = Column(
        SAEnum(DocumentMode, values_callable=lambda x: [e.value for e in x]),
        default=DocumentMode.DOCUMENT,
        nullable=False,
    )
    source_language = Column(String(20), default="en", nullable=False)
    target_language = Column(String(20), nullable=True)
    created_at = Column(
        DateTime(timezone=True),
        default=utc_now,
        server_default=func.now(),
        nullable=False,
    )
    updated_at = Column(
        DateTime(timezone=True),
        default=utc_now,
        server_default=func.now(),
        onupdate=utc_now,
        nullable=False,
    )

    # Relationships
    user = relationship("User", back_populates="documents")
    shares = relationship(
        "DocumentShare",
        back_populates="document",
        cascade="all, delete-orphan",
        passive_deletes=True,
    )
    chapters = relationship(
        "Chapter",
        back_populates="document",
        cascade="all, delete-orphan",
        passive_deletes=True,
    )
    processing_jobs = relationship(
        "ProcessingJob",
        back_populates="document",
        cascade="all, delete-orphan",
        passive_deletes=True,
    )
    audiobooks = relationship(
        "Audiobook",
        back_populates="document",
        cascade="all, delete-orphan",
        passive_deletes=True,
    )


class DocumentShare(Base):
    """Document sharing permissions between registered users."""
    __tablename__ = "document_shares"
    __table_args__ = (
        UniqueConstraint("document_id", "shared_with_user_id", name="uq_document_share_doc_user"),
    )

    id = Column(Integer, primary_key=True, index=True)
    document_id = Column(
        Integer,
        ForeignKey("documents.id", ondelete="CASCADE"),
        nullable=False,
        index=True,
    )
    shared_by_user_id = Column(
        Integer,
        ForeignKey("users.id", ondelete="CASCADE"),
        nullable=False,
        index=True,
    )
    shared_with_user_id = Column(
        Integer,
        ForeignKey("users.id", ondelete="CASCADE"),
        nullable=False,
        index=True,
    )
    permission = Column(
        SAEnum(SharePermission, values_callable=lambda x: [e.value for e in x]),
        default=SharePermission.LISTEN,
        nullable=False,
    )
    created_at = Column(
        DateTime(timezone=True),
        default=utc_now,
        server_default=func.now(),
        nullable=False,
    )

    document = relationship("Document", back_populates="shares")
    shared_by_user = relationship(
        "User",
        foreign_keys=[shared_by_user_id],
        back_populates="shared_by_me",
    )
    shared_with_user = relationship(
        "User",
        foreign_keys=[shared_with_user_id],
        back_populates="shared_with_me",
    )


class Chapter(Base):
    """Extracted document chapter storing original and processed narration text."""
    __tablename__ = "chapters"
    __table_args__ = (
        UniqueConstraint("document_id", "chapter_number", name="uq_chapters_doc_num"),
    )

    id = Column(Integer, primary_key=True, index=True)
    document_id = Column(
        Integer,
        ForeignKey("documents.id", ondelete="CASCADE"),
        nullable=False,
        index=True,
    )
    chapter_number = Column(Integer, nullable=False)
    title = Column(String(255), nullable=True)
    original_text = Column(Text, nullable=True)
    processed_text = Column(Text, nullable=True)
    created_at = Column(
        DateTime(timezone=True),
        default=utc_now,
        server_default=func.now(),
        nullable=False,
    )

    # Relationships
    document = relationship("Document", back_populates="chapters")
    audio_assets = relationship(
        "AudioAsset",
        back_populates="chapter",
        cascade="all, delete-orphan",
        passive_deletes=True,
    )
    listening_progress = relationship(
        "ListeningProgress",
        back_populates="last_chapter",
    )


class Audiobook(Base):
    """Generated audiobook version (full or summary, specific language/voice) for a document."""
    __tablename__ = "audiobooks"

    id = Column(Integer, primary_key=True, index=True)
    document_id = Column(
        Integer,
        ForeignKey("documents.id", ondelete="CASCADE"),
        nullable=False,
        index=True,
    )
    title = Column(String(255), nullable=False)
    version_type = Column(
        SAEnum(AudiobookVersionType, values_callable=lambda x: [e.value for e in x]),
        default=AudiobookVersionType.FULL,
        nullable=False,
    )
    language = Column(String(20), default="en", nullable=False)
    voice_name = Column(String(100), nullable=True)
    tts_provider = Column(String(50), nullable=True)
    total_duration_seconds = Column(Float, default=0.0, nullable=False)
    status = Column(
        SAEnum(JobStatus, values_callable=lambda x: [e.value for e in x]),
        default=JobStatus.PENDING,
        nullable=False,
        index=True,
    )
    created_at = Column(
        DateTime(timezone=True),
        default=utc_now,
        server_default=func.now(),
        nullable=False,
    )
    updated_at = Column(
        DateTime(timezone=True),
        default=utc_now,
        server_default=func.now(),
        onupdate=utc_now,
        nullable=False,
    )

    # Relationships
    document = relationship("Document", back_populates="audiobooks")
    audio_assets = relationship(
        "AudioAsset",
        back_populates="audiobook",
        cascade="all, delete-orphan",
        passive_deletes=True,
    )
    processing_jobs = relationship(
        "ProcessingJob",
        back_populates="audiobook",
    )
    listening_progress = relationship(
        "ListeningProgress",
        back_populates="audiobook",
        cascade="all, delete-orphan",
        passive_deletes=True,
    )
    downloaded_books = relationship(
        "DownloadedBook",
        back_populates="audiobook",
        cascade="all, delete-orphan",
        passive_deletes=True,
    )


class AudioAsset(Base):
    """Individual audio file/chunk belonging to an audiobook (chapter-level or full-book)."""
    __tablename__ = "audio_assets"
    __table_args__ = (
        UniqueConstraint("audiobook_id", "scope_key", "chunk_index", name="uq_audio_assets_ab_scope_chunk"),
    )

    id = Column(Integer, primary_key=True, index=True)
    audiobook_id = Column(
        Integer,
        ForeignKey("audiobooks.id", ondelete="CASCADE"),
        nullable=False,
        index=True,
    )
    chapter_id = Column(
        Integer,
        ForeignKey("chapters.id", ondelete="CASCADE"),
        nullable=True,
        index=True,
    )
    asset_scope = Column(
        SAEnum(AudioAssetScope, values_callable=lambda x: [e.value for e in x]),
        default=AudioAssetScope.CHAPTER,
        nullable=False,
    )
    scope_key = Column(String(64), default="chap_0", nullable=False)
    chunk_index = Column(Integer, default=0, nullable=False)
    file_url = Column(String(1024), nullable=False)
    file_format = Column(String(20), default="mp3", nullable=False)
    duration_seconds = Column(Float, default=0.0, nullable=False)
    file_size_bytes = Column(Integer, nullable=True)
    created_at = Column(
        DateTime(timezone=True),
        default=utc_now,
        server_default=func.now(),
        nullable=False,
    )

    audiobook = relationship("Audiobook", back_populates="audio_assets")
    chapter = relationship("Chapter", back_populates="audio_assets")


class ProcessingJob(Base):
    """Background extraction, AI processing, or TTS generation job with stage & retry tracking."""
    __tablename__ = "processing_jobs"

    id = Column(Integer, primary_key=True, index=True)
    document_id = Column(
        Integer,
        ForeignKey("documents.id", ondelete="CASCADE"),
        nullable=False,
        index=True,
    )
    audiobook_id = Column(
        Integer,
        ForeignKey("audiobooks.id", ondelete="SET NULL"),
        nullable=True,
        index=True,
    )
    job_type = Column(String(100), nullable=False)
    stage = Column(String(100), nullable=True, index=True)
    status = Column(
        SAEnum(JobStatus, values_callable=lambda x: [e.value for e in x]),
        default=JobStatus.PENDING,
        nullable=False,
        index=True,
    )
    progress_percentage = Column(Integer, default=0, nullable=False)
    retry_count = Column(Integer, default=0, nullable=False)
    error_message = Column(Text, nullable=True)
    started_at = Column(DateTime(timezone=True), nullable=True)
    completed_at = Column(DateTime(timezone=True), nullable=True)
    created_at = Column(
        DateTime(timezone=True),
        default=utc_now,
        server_default=func.now(),
        nullable=False,
    )
    updated_at = Column(
        DateTime(timezone=True),
        default=utc_now,
        server_default=func.now(),
        onupdate=utc_now,
        nullable=False,
    )

    document = relationship("Document", back_populates="processing_jobs")
    audiobook = relationship("Audiobook", back_populates="processing_jobs")


class ListeningProgress(Base):
    """Per-user playback progress for a specific audiobook with optimistic version tracking."""
    __tablename__ = "listening_progress"
    __table_args__ = (
        UniqueConstraint("user_id", "audiobook_id", name="uq_listening_progress_user_audiobook"),
    )

    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(
        Integer,
        ForeignKey("users.id", ondelete="CASCADE"),
        nullable=False,
        index=True,
    )
    audiobook_id = Column(
        Integer,
        ForeignKey("audiobooks.id", ondelete="CASCADE"),
        nullable=False,
        index=True,
    )
    last_chapter_id = Column(
        Integer,
        ForeignKey("chapters.id", ondelete="SET NULL"),
        nullable=True,
        index=True,
    )
    current_position_seconds = Column(Float, default=0.0, nullable=False)
    is_completed = Column(Boolean, default=False, nullable=False)
    version = Column(Integer, default=1, nullable=False)
    updated_at = Column(
        DateTime(timezone=True),
        default=utc_now,
        server_default=func.now(),
        onupdate=utc_now,
        nullable=False,
    )

    user = relationship("User", back_populates="listening_progress")
    audiobook = relationship("Audiobook", back_populates="listening_progress")
    last_chapter = relationship("Chapter", back_populates="listening_progress")


class DownloadedBook(Base):
    """Tracks audiobooks downloaded for offline playback per user, with tombstone support."""
    __tablename__ = "downloaded_books"
    __table_args__ = (
        UniqueConstraint("user_id", "audiobook_id", name="uq_downloaded_books_user_audiobook"),
    )

    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(
        Integer,
        ForeignKey("users.id", ondelete="CASCADE"),
        nullable=False,
        index=True,
    )
    audiobook_id = Column(
        Integer,
        ForeignKey("audiobooks.id", ondelete="CASCADE"),
        nullable=False,
        index=True,
    )
    download_status = Column(
        SAEnum(DownloadStatus, values_callable=lambda x: [e.value for e in x]),
        default=DownloadStatus.PENDING,
        nullable=False,
        index=True,
    )
    local_storage_key = Column(String(255), nullable=True)
    file_size_bytes = Column(Integer, nullable=True)
    downloaded_at = Column(DateTime(timezone=True), nullable=True)
    deleted_at = Column(DateTime(timezone=True), nullable=True)
    updated_at = Column(
        DateTime(timezone=True),
        default=utc_now,
        server_default=func.now(),
        onupdate=utc_now,
        nullable=False,
    )

    user = relationship("User", back_populates="downloaded_books")
    audiobook = relationship("Audiobook", back_populates="downloaded_books")


class SyncQueue(Base):
    """Central synchronization log & deduplication table for offline SQLite updates."""
    __tablename__ = "sync_queue"

    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(
        Integer,
        ForeignKey("users.id", ondelete="CASCADE"),
        nullable=False,
        index=True,
    )
    device_id = Column(String(100), nullable=True)
    entity_type = Column(String(50), nullable=False)
    entity_id = Column(Integer, nullable=False)
    operation = Column(String(50), nullable=False)
    payload_json = Column(Text, nullable=True)
    idempotency_key = Column(String(128), unique=True, nullable=False, index=True)
    status = Column(
        SAEnum(JobStatus, values_callable=lambda x: [e.value for e in x]),
        default=JobStatus.PENDING,
        nullable=False,
        index=True,
    )
    retry_count = Column(Integer, default=0, nullable=False)
    error_message = Column(Text, nullable=True)
    conflict_resolved_by = Column(String(50), nullable=True)
    client_updated_at = Column(DateTime(timezone=True), nullable=False)
    server_received_at = Column(
        DateTime(timezone=True),
        default=utc_now,
        server_default=func.now(),
        nullable=False,
    )
    created_at = Column(
        DateTime(timezone=True),
        default=utc_now,
        server_default=func.now(),
        nullable=False,
    )
    updated_at = Column(
        DateTime(timezone=True),
        default=utc_now,
        server_default=func.now(),
        onupdate=utc_now,
        nullable=False,
    )

    user = relationship("User", back_populates="sync_queue")
