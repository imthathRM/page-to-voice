import re
from datetime import datetime
from typing import Optional, List
from pydantic import BaseModel, EmailStr, Field, ConfigDict, field_validator, model_validator


# User Schemas
class UserBase(BaseModel):
    email: EmailStr
    username: str = Field(..., min_length=3, max_length=50)

    @field_validator("username")
    @classmethod
    def validate_username(cls, v: str) -> str:
        trimmed = v.strip()
        if not re.match(r"^[a-zA-Z0-9_-]+$", trimmed):
            raise ValueError("Username can only contain alphanumeric characters, underscores, and hyphens.")
        return trimmed


class UserCreate(UserBase):
    password: str = Field(..., min_length=8, max_length=128)

    @field_validator("password")
    @classmethod
    def validate_password_strength(cls, v: str) -> str:
        if len(v) < 8:
            raise ValueError("Password must be at least 8 characters long.")
        if not re.search(r"\d", v):
            raise ValueError("Password must contain at least one digit.")
        if not re.search(r"[a-zA-Z]", v):
            raise ValueError("Password must contain at least one letter.")
        if not re.search(r"[!@#$%^&*()_+\-=\[\]{};':\"\\|,.<>\/?]", v):
            raise ValueError("Password must contain at least one special character.")
        if " " in v:
            raise ValueError("Password must not contain spaces.")
        return v


class UserLogin(BaseModel):
    email: Optional[str] = None
    username: Optional[str] = None
    password: str = Field(..., min_length=1)

    @model_validator(mode="after")
    def validate_identifier(self):
        if not self.email and not self.username:
            raise ValueError("Either email or username must be provided to log in.")
        return self


class UserResponse(UserBase):
    id: int
    role: str
    is_active: bool
    created_at: datetime

    model_config = ConfigDict(from_attributes=True)


# Token Schemas
class Token(BaseModel):
    access_token: str
    token_type: str = "bearer"
    expires_in: int


class TokenData(BaseModel):
    email: Optional[str] = None
    role: Optional[str] = None


# Document & Chapter Schemas
class ChapterResponse(BaseModel):
    id: int
    document_id: int
    chapter_number: int
    title: Optional[str] = None
    original_text: Optional[str] = None
    processed_text: Optional[str] = None
    audio_file_url: Optional[str] = None
    duration_seconds: Optional[float] = 0.0
    created_at: datetime

    model_config = ConfigDict(from_attributes=True)


class DocumentResponse(BaseModel):
    id: int
    user_id: int
    title: str
    file_type: str
    source_file_url: str
    mode: str
    source_language: str
    target_language: Optional[str] = None
    status: Optional[str] = "uploaded"
    created_at: datetime
    chapter_count: Optional[int] = 0

    model_config = ConfigDict(from_attributes=True)


class DocumentDetailResponse(DocumentResponse):
    chapters: List[ChapterResponse] = []
    error_message: Optional[str] = None


class DocumentProcessResponse(BaseModel):
    document_id: int
    status: str
    message: str
    detected_language: str
    chapter_count: int


# AI Request/Response Schemas
class CleanTextRequest(BaseModel):
    text: str
    language: Optional[str] = None
    chapter_id: Optional[int] = None


class CleanTextResponse(BaseModel):
    cleaned_text: str
    chapter_id: Optional[int] = None


class SummarizeRequest(BaseModel):
    text: str
    language: Optional[str] = None
    chapter_id: Optional[int] = None


class SummarizeResponse(BaseModel):
    summary: str
    chapter_id: Optional[int] = None


class TranslateRequest(BaseModel):
    text: str
    source_language: Optional[str] = None
    target_language: str = Field(..., description="Target language: en, ta, or si")
    chapter_id: Optional[int] = None


class TranslateResponse(BaseModel):
    translated_text: str
    source_language: Optional[str] = "en"
    target_language: str
    chapter_id: Optional[int] = None


class TTSGenerateRequest(BaseModel):
    chapter_id: int
    text: Optional[str] = None
    language: Optional[str] = "en"
    voice_name: Optional[str] = None


class TTSGenerateResponse(BaseModel):
    chapter_id: int
    audio_url: str
    duration_seconds: float
    format: str
    language: str
    provider: str


# Batch Audiobook Generation Schemas
class AudiobookChapterProgress(BaseModel):
    chapter_id: int
    chapter_number: int
    title: Optional[str] = None
    status: str  # pending, processing, completed, failed
    audio_url: Optional[str] = None
    duration_seconds: Optional[float] = 0.0
    error: Optional[str] = None


class AudiobookProgressResponse(BaseModel):
    document_id: int
    total_chapters: int
    completed_chapters: int
    overall_progress_percent: int
    status: str  # pending, processing, completed, failed
    provider: str
    chapters: List[AudiobookChapterProgress] = []


class GenerateAudiobookRequest(BaseModel):
    voice_name: Optional[str] = None
    language: Optional[str] = None
    force_regenerate: Optional[bool] = False


class GenerateAudiobookResponse(BaseModel):
    job_id: int
    document_id: int
    status: str
    message: str
    provider: str


class VoiceItem(BaseModel):
    name: str
    gender: str
    label: str
    locale: Optional[str] = None


class AvailableVoicesResponse(BaseModel):
    provider: str
    language: str
    voices: List[VoiceItem]


# ==========================================
# ROLES & ADMIN SCHEMAS
# ==========================================
class RoleResponse(BaseModel):
    id: int
    name: str
    description: Optional[str] = None
    created_at: datetime

    model_config = ConfigDict(from_attributes=True)


class RoleAssignRequest(BaseModel):
    role_name: str = Field(..., pattern="^(user|admin)$")


# ==========================================
# USER SETTINGS SCHEMAS
# ==========================================
class UserSettingsResponse(BaseModel):
    id: int
    user_id: int
    playback_speed: float
    preferred_language: str
    preferred_voice: Optional[str] = None
    theme: str
    updated_at: datetime

    model_config = ConfigDict(from_attributes=True)


class UserSettingsUpdate(BaseModel):
    playback_speed: Optional[float] = Field(None, ge=0.5, le=3.0)
    preferred_language: Optional[str] = Field(None, min_length=2, max_length=20)
    preferred_voice: Optional[str] = Field(None, max_length=100)
    theme: Optional[str] = Field(None, pattern="^(light|dark|system)$")


# ==========================================
# DOCUMENT SHARING SCHEMAS
# ==========================================
class DocumentShareCreate(BaseModel):
    recipient_email: EmailStr
    permission: str = Field("listen", pattern="^(view|listen|edit)$")


class DocumentShareResponse(BaseModel):
    id: int
    document_id: int
    shared_by_user_id: int
    shared_with_user_id: int
    shared_with_email: Optional[str] = None
    shared_with_username: Optional[str] = None
    permission: str
    created_at: datetime

    model_config = ConfigDict(from_attributes=True)


class SharedDocumentResponse(DocumentResponse):
    permission: str
    shared_by_username: Optional[str] = None


# ==========================================
# AUDIOBOOKS & AUDIO ASSETS SCHEMAS
# ==========================================
class AudioAssetResponse(BaseModel):
    id: int
    audiobook_id: int
    chapter_id: Optional[int] = None
    asset_scope: str = "chapter"
    scope_key: str = "chap_0"
    chunk_index: int
    file_url: str
    file_format: str
    duration_seconds: float
    file_size_bytes: Optional[int] = None
    created_at: datetime

    model_config = ConfigDict(from_attributes=True)


class ProcessingJobResponse(BaseModel):
    id: int
    document_id: int
    audiobook_id: Optional[int] = None
    job_type: str
    stage: Optional[str] = None
    status: str
    progress_percentage: int = 0
    retry_count: int = 0
    error_message: Optional[str] = None
    started_at: Optional[datetime] = None
    completed_at: Optional[datetime] = None
    created_at: datetime
    updated_at: datetime

    model_config = ConfigDict(from_attributes=True)


class AudiobookCreate(BaseModel):
    title: Optional[str] = Field(None, max_length=255)
    version_type: str = Field("full", pattern="^(full|summary)$")
    language: Optional[str] = Field("en", max_length=20)
    voice_name: Optional[str] = Field(None, max_length=100)


class AudiobookResponse(BaseModel):
    id: int
    document_id: int
    title: str
    version_type: str
    language: str
    voice_name: Optional[str] = None
    tts_provider: Optional[str] = None
    total_duration_seconds: float
    status: str
    created_at: datetime
    updated_at: datetime
    assets: List[AudioAssetResponse] = []

    model_config = ConfigDict(from_attributes=True)


# ==========================================
# LISTENING PROGRESS SCHEMAS
# ==========================================
class ListeningProgressUpdate(BaseModel):
    last_chapter_id: Optional[int] = None
    current_position_seconds: float = Field(..., ge=0.0)
    is_completed: bool = False
    expected_version: Optional[int] = Field(None, ge=1)
    client_updated_at: Optional[datetime] = None


class ListeningProgressResponse(BaseModel):
    id: int
    user_id: int
    audiobook_id: int
    last_chapter_id: Optional[int] = None
    current_position_seconds: float
    is_completed: bool
    version: int = 1
    updated_at: datetime

    model_config = ConfigDict(from_attributes=True)


# ==========================================
# DOWNLOADED BOOKS SCHEMAS
# ==========================================
class DownloadedBookCreate(BaseModel):
    audiobook_id: int
    download_status: str = Field("completed", pattern="^(pending|downloading|completed|failed|removed)$")
    local_storage_key: Optional[str] = Field(None, max_length=255)
    file_size_bytes: Optional[int] = Field(None, ge=0)


class DownloadedBookResponse(BaseModel):
    id: int
    user_id: int
    audiobook_id: int
    download_status: str
    local_storage_key: Optional[str] = None
    file_size_bytes: Optional[int] = None
    downloaded_at: Optional[datetime] = None
    deleted_at: Optional[datetime] = None
    updated_at: datetime

    model_config = ConfigDict(from_attributes=True)


# ==========================================
# SYNCHRONIZATION SCHEMAS
# ==========================================
class SyncItemIn(BaseModel):
    entity_type: str = Field(..., pattern="^(listening_progress|downloaded_books|user_settings)$")
    entity_id: int
    operation: str = Field(..., pattern="^(upsert|delete)$")
    payload_json: Optional[str] = None
    idempotency_key: str = Field(..., min_length=8, max_length=128)
    device_id: Optional[str] = Field(None, max_length=100)
    expected_version: Optional[int] = Field(None, ge=1)
    client_updated_at: datetime


class SyncPushRequest(BaseModel):
    items: List[SyncItemIn] = []


class SyncPushItemResult(BaseModel):
    idempotency_key: str
    status: str
    conflict_resolved_by: Optional[str] = None
    authoritative_version: Optional[int] = None
    error_message: Optional[str] = None


class SyncPushResponse(BaseModel):
    processed: int
    skipped_duplicates: int
    conflicts: int = 0
    failed: int
    results: List[SyncPushItemResult]


class SyncQueueResponse(BaseModel):
    id: int
    user_id: int
    device_id: Optional[str] = None
    entity_type: str
    entity_id: int
    operation: str
    idempotency_key: str
    status: str
    retry_count: int
    conflict_resolved_by: Optional[str] = None
    error_message: Optional[str] = None
    client_updated_at: datetime
    server_received_at: datetime
    created_at: datetime
    updated_at: datetime

    model_config = ConfigDict(from_attributes=True)


class SyncPullResponse(BaseModel):
    server_time: datetime
    listening_progress: List[ListeningProgressResponse] = []
    downloaded_books: List[DownloadedBookResponse] = []
    user_settings: Optional[UserSettingsResponse] = None

