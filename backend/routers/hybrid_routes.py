from typing import List, Optional
from datetime import datetime
from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session
from sqlalchemy import desc

from database import get_db
import models
import schemas
from security import get_current_user, require_admin
from services import db_service

router = APIRouter()


# ==========================================
# ROLES & ADMIN ENDPOINTS
# ==========================================

@router.get("/api/roles", response_model=List[schemas.RoleResponse], tags=["Roles & Admin"])
def list_roles(
    current_user: models.User = Depends(require_admin),
    db: Session = Depends(get_db),
):
    """List all roles (admin only)."""
    return db.query(models.Role).order_by(models.Role.id.asc()).all()


@router.get("/api/admin/users", response_model=List[schemas.UserResponse], tags=["Roles & Admin"])
def list_all_users(
    current_user: models.User = Depends(require_admin),
    db: Session = Depends(get_db),
):
    """List all registered users (admin only)."""
    return db.query(models.User).order_by(models.User.id.asc()).all()


@router.patch(
    "/api/admin/users/{user_id}/role",
    response_model=schemas.UserResponse,
    tags=["Roles & Admin"],
)
def assign_user_role(
    user_id: int,
    req: schemas.RoleAssignRequest,
    current_user: models.User = Depends(require_admin),
    db: Session = Depends(get_db),
):
    """Update a user's role (admin only)."""
    target_user = db.query(models.User).filter(models.User.id == user_id).first()
    if not target_user:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="User not found")

    role_obj = db_service.get_or_create_role(db, req.role_name)
    target_user.role_id = role_obj.id
    db.commit()
    db.refresh(target_user)
    return target_user


# ==========================================
# USER SETTINGS ENDPOINTS
# ==========================================

@router.get("/api/settings", response_model=schemas.UserSettingsResponse, tags=["User Settings"])
def get_user_settings(
    current_user: models.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """Retrieve the current user's playback and UI settings."""
    return db_service.get_or_create_user_settings(db, current_user.id)


@router.put("/api/settings", response_model=schemas.UserSettingsResponse, tags=["User Settings"])
def update_user_settings(
    req: schemas.UserSettingsUpdate,
    current_user: models.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """Update the current user's playback speed, preferred language/voice, or theme."""
    settings = db_service.get_or_create_user_settings(db, current_user.id)
    if req.playback_speed is not None:
        settings.playback_speed = req.playback_speed
    if req.preferred_language is not None:
        settings.preferred_language = req.preferred_language
    if req.preferred_voice is not None:
        settings.preferred_voice = req.preferred_voice
    if req.theme is not None:
        settings.theme = models.ThemeMode(req.theme)
    db.commit()
    db.refresh(settings)
    return settings


# ==========================================
# DOCUMENT SHARING ENDPOINTS
# ==========================================

@router.get(
    "/api/documents/shared-with-me",
    response_model=List[schemas.SharedDocumentResponse],
    tags=["Document Sharing"],
)
def list_shared_with_me(
    current_user: models.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """List documents shared with the current user."""
    shares = (
        db.query(models.DocumentShare)
        .filter(models.DocumentShare.shared_with_user_id == current_user.id)
        .order_by(desc(models.DocumentShare.created_at))
        .all()
    )
    results = []
    for s in shares:
        doc = s.document
        if not doc:
            continue
        status_val = "uploaded"
        if doc.processing_jobs:
            latest_job = sorted(doc.processing_jobs, key=lambda j: j.created_at, reverse=True)[0]
            status_val = latest_job.status.value if hasattr(latest_job.status, "value") else str(latest_job.status)
        results.append(
            schemas.SharedDocumentResponse(
                id=doc.id,
                user_id=doc.user_id,
                title=doc.title,
                file_type=doc.file_type,
                source_file_url=doc.source_file_url,
                mode=doc.mode.value if hasattr(doc.mode, "value") else str(doc.mode),
                source_language=doc.source_language,
                target_language=doc.target_language,
                status=status_val,
                created_at=doc.created_at,
                chapter_count=len(doc.chapters) if doc.chapters else 0,
                permission=s.permission.value if hasattr(s.permission, "value") else str(s.permission),
                shared_by_username=s.shared_by_user.username if s.shared_by_user else None,
            )
        )
    return results


@router.post(
    "/api/documents/{document_id}/share",
    response_model=schemas.DocumentShareResponse,
    status_code=status.HTTP_201_CREATED,
    tags=["Document Sharing"],
)
def share_document(
    document_id: int,
    req: schemas.DocumentShareCreate,
    current_user: models.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """Share an owned document with another registered user."""
    doc = db.query(models.Document).filter(models.Document.id == document_id).first()
    if not doc:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Document not found")
    if doc.user_id != current_user.id and current_user.role != models.UserRole.ADMIN.value:
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Only the document owner can share it")

    recipient = (
        db.query(models.User)
        .filter(models.User.email == req.recipient_email.strip().lower())
        .first()
    )
    if not recipient:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Recipient user not found")
    if recipient.id == doc.user_id:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Cannot share document with its owner")

    existing = (
        db.query(models.DocumentShare)
        .filter(
            models.DocumentShare.document_id == doc.id,
            models.DocumentShare.shared_with_user_id == recipient.id,
        )
        .first()
    )
    perm_enum = models.SharePermission(req.permission)
    if existing:
        existing.permission = perm_enum
        db.commit()
        db.refresh(existing)
        share_rec = existing
    else:
        share_rec = models.DocumentShare(
            document_id=doc.id,
            shared_by_user_id=current_user.id,
            shared_with_user_id=recipient.id,
            permission=perm_enum,
        )
        db.add(share_rec)
        db.commit()
        db.refresh(share_rec)

    return schemas.DocumentShareResponse(
        id=share_rec.id,
        document_id=share_rec.document_id,
        shared_by_user_id=share_rec.shared_by_user_id,
        shared_with_user_id=share_rec.shared_with_user_id,
        shared_with_email=recipient.email,
        shared_with_username=recipient.username,
        permission=share_rec.permission.value,
        created_at=share_rec.created_at,
    )


@router.get(
    "/api/documents/{document_id}/shares",
    response_model=List[schemas.DocumentShareResponse],
    tags=["Document Sharing"],
)
def list_document_shares(
    document_id: int,
    current_user: models.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """List all shares for a document (owner or admin only)."""
    doc = db.query(models.Document).filter(models.Document.id == document_id).first()
    if not doc:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Document not found")
    if doc.user_id != current_user.id and current_user.role != models.UserRole.ADMIN.value:
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Access denied")

    shares = (
        db.query(models.DocumentShare)
        .filter(models.DocumentShare.document_id == document_id)
        .all()
    )
    return [
        schemas.DocumentShareResponse(
            id=s.id,
            document_id=s.document_id,
            shared_by_user_id=s.shared_by_user_id,
            shared_with_user_id=s.shared_with_user_id,
            shared_with_email=s.shared_with_user.email if s.shared_with_user else None,
            shared_with_username=s.shared_with_user.username if s.shared_with_user else None,
            permission=s.permission.value if hasattr(s.permission, "value") else str(s.permission),
            created_at=s.created_at,
        )
        for s in shares
    ]


@router.delete(
    "/api/documents/{document_id}/shares/{share_id}",
    status_code=status.HTTP_204_NO_CONTENT,
    tags=["Document Sharing"],
)
def revoke_document_share(
    document_id: int,
    share_id: int,
    current_user: models.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """Revoke a document share."""
    doc = db.query(models.Document).filter(models.Document.id == document_id).first()
    if not doc:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Document not found")
    if doc.user_id != current_user.id and current_user.role != models.UserRole.ADMIN.value:
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Access denied")

    share = (
        db.query(models.DocumentShare)
        .filter(
            models.DocumentShare.id == share_id,
            models.DocumentShare.document_id == document_id,
        )
        .first()
    )
    if not share:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Share record not found")

    db.delete(share)
    db.commit()


# ==========================================
# AUDIOBOOKS & AUDIO ASSETS ENDPOINTS
# ==========================================

@router.get(
    "/api/documents/{document_id}/audiobooks",
    response_model=List[schemas.AudiobookResponse],
    tags=["Audiobooks"],
)
def list_document_audiobooks(
    document_id: int,
    current_user: models.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """List all audiobook versions generated for a document."""
    doc = db.query(models.Document).filter(models.Document.id == document_id).first()
    if not doc:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Document not found")
    db_service.check_document_access(db, doc, current_user, "view")

    audiobooks = (
        db.query(models.Audiobook)
        .filter(models.Audiobook.document_id == document_id)
        .order_by(desc(models.Audiobook.created_at))
        .all()
    )
    return [
        schemas.AudiobookResponse(
            id=ab.id,
            document_id=ab.document_id,
            title=ab.title,
            version_type=ab.version_type.value if hasattr(ab.version_type, "value") else str(ab.version_type),
            language=ab.language,
            voice_name=ab.voice_name,
            tts_provider=ab.tts_provider,
            total_duration_seconds=ab.total_duration_seconds,
            status=ab.status.value if hasattr(ab.status, "value") else str(ab.status),
            created_at=ab.created_at,
            updated_at=ab.updated_at,
            assets=[schemas.AudioAssetResponse.model_validate(a) for a in ab.audio_assets],
        )
        for ab in audiobooks
    ]


@router.post(
    "/api/documents/{document_id}/audiobooks",
    response_model=schemas.AudiobookResponse,
    status_code=status.HTTP_201_CREATED,
    tags=["Audiobooks"],
)
def create_audiobook_version(
    document_id: int,
    req: schemas.AudiobookCreate,
    current_user: models.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """Create a new audiobook version (full or summary, language, voice) for a document."""
    doc = db.query(models.Document).filter(models.Document.id == document_id).first()
    if not doc:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Document not found")
    db_service.check_document_access(db, doc, current_user, "edit")

    ab = models.Audiobook(
        document_id=doc.id,
        title=req.title or (doc.title if req.version_type == "full" else f"{doc.title} (Summary)"),
        version_type=models.AudiobookVersionType(req.version_type),
        language=req.language or doc.source_language or "en",
        voice_name=req.voice_name,
        status=models.JobStatus.PENDING,
    )
    db.add(ab)
    db.commit()
    db.refresh(ab)
    return schemas.AudiobookResponse(
        id=ab.id,
        document_id=ab.document_id,
        title=ab.title,
        version_type=ab.version_type.value,
        language=ab.language,
        voice_name=ab.voice_name,
        tts_provider=ab.tts_provider,
        total_duration_seconds=ab.total_duration_seconds,
        status=ab.status.value,
        created_at=ab.created_at,
        updated_at=ab.updated_at,
        assets=[],
    )


@router.get("/api/audiobooks/{audiobook_id}", response_model=schemas.AudiobookResponse, tags=["Audiobooks"])
def get_audiobook(
    audiobook_id: int,
    current_user: models.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """Retrieve a specific audiobook and its audio assets."""
    ab = db.query(models.Audiobook).filter(models.Audiobook.id == audiobook_id).first()
    if not ab:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Audiobook not found")
    db_service.check_document_access(db, ab.document, current_user, "listen")

    return schemas.AudiobookResponse(
        id=ab.id,
        document_id=ab.document_id,
        title=ab.title,
        version_type=ab.version_type.value if hasattr(ab.version_type, "value") else str(ab.version_type),
        language=ab.language,
        voice_name=ab.voice_name,
        tts_provider=ab.tts_provider,
        total_duration_seconds=ab.total_duration_seconds,
        status=ab.status.value if hasattr(ab.status, "value") else str(ab.status),
        created_at=ab.created_at,
        updated_at=ab.updated_at,
        assets=[schemas.AudioAssetResponse.model_validate(a) for a in ab.audio_assets],
    )


@router.get(
    "/api/audiobooks/{audiobook_id}/assets",
    response_model=List[schemas.AudioAssetResponse],
    tags=["Audiobooks"],
)
def list_audiobook_assets(
    audiobook_id: int,
    current_user: models.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """List ordered audio assets for an audiobook."""
    ab = db.query(models.Audiobook).filter(models.Audiobook.id == audiobook_id).first()
    if not ab:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Audiobook not found")
    db_service.check_document_access(db, ab.document, current_user, "listen")

    assets = (
        db.query(models.AudioAsset)
        .filter(models.AudioAsset.audiobook_id == audiobook_id)
        .order_by(models.AudioAsset.chapter_id.asc(), models.AudioAsset.chunk_index.asc())
        .all()
    )
    return assets


# ==========================================
# LISTENING PROGRESS ENDPOINTS
# ==========================================

@router.get("/api/progress", response_model=List[schemas.ListeningProgressResponse], tags=["Listening Progress"])
def list_my_progress(
    current_user: models.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """List all listening progress records for the current user."""
    return (
        db.query(models.ListeningProgress)
        .filter(models.ListeningProgress.user_id == current_user.id)
        .order_by(desc(models.ListeningProgress.updated_at))
        .all()
    )


@router.get(
    "/api/audiobooks/{audiobook_id}/progress",
    response_model=Optional[schemas.ListeningProgressResponse],
    tags=["Listening Progress"],
)
def get_audiobook_progress(
    audiobook_id: int,
    current_user: models.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """Get listening progress for a specific audiobook."""
    ab = db.query(models.Audiobook).filter(models.Audiobook.id == audiobook_id).first()
    if not ab:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Audiobook not found")
    db_service.check_document_access(db, ab.document, current_user, "listen")

    return (
        db.query(models.ListeningProgress)
        .filter(
            models.ListeningProgress.user_id == current_user.id,
            models.ListeningProgress.audiobook_id == audiobook_id,
        )
        .first()
    )


@router.put(
    "/api/audiobooks/{audiobook_id}/progress",
    response_model=schemas.ListeningProgressResponse,
    tags=["Listening Progress"],
)
def update_audiobook_progress(
    audiobook_id: int,
    req: schemas.ListeningProgressUpdate,
    current_user: models.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """Upsert listening progress for the current user and audiobook."""
    ab = db.query(models.Audiobook).filter(models.Audiobook.id == audiobook_id).first()
    if not ab:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Audiobook not found")
    db_service.check_document_access(db, ab.document, current_user, "listen")

    if req.last_chapter_id is not None:
        chap = (
            db.query(models.Chapter)
            .filter(
                models.Chapter.id == req.last_chapter_id,
                models.Chapter.document_id == ab.document_id,
            )
            .first()
        )
        if not chap:
            raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Invalid chapter_id for this audiobook")

    return db_service.upsert_listening_progress(
        db=db,
        user_id=current_user.id,
        audiobook_id=audiobook_id,
        last_chapter_id=req.last_chapter_id,
        current_position_seconds=req.current_position_seconds,
        is_completed=req.is_completed,
        expected_version=req.expected_version,
        client_updated_at=req.client_updated_at,
    )


# ==========================================
# DOWNLOADED BOOKS ENDPOINTS
# ==========================================

@router.get("/api/downloads", response_model=List[schemas.DownloadedBookResponse], tags=["Downloads"])
def list_downloads(
    current_user: models.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """List all downloaded audiobook records for the current user."""
    recs = (
        db.query(models.DownloadedBook)
        .filter(
            models.DownloadedBook.user_id == current_user.id,
            models.DownloadedBook.download_status != models.DownloadStatus.REMOVED,
        )
        .order_by(desc(models.DownloadedBook.updated_at))
        .all()
    )
    return [
        schemas.DownloadedBookResponse(
            id=r.id,
            user_id=r.user_id,
            audiobook_id=r.audiobook_id,
            download_status=r.download_status.value if hasattr(r.download_status, "value") else str(r.download_status),
            local_storage_key=r.local_storage_key,
            file_size_bytes=r.file_size_bytes,
            downloaded_at=r.downloaded_at,
            deleted_at=r.deleted_at,
            updated_at=r.updated_at,
        )
        for r in recs
    ]


@router.post(
    "/api/downloads",
    response_model=schemas.DownloadedBookResponse,
    status_code=status.HTTP_201_CREATED,
    tags=["Downloads"],
)
def record_download(
    req: schemas.DownloadedBookCreate,
    current_user: models.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """Register or update a downloaded audiobook record in central MySQL."""
    ab = db.query(models.Audiobook).filter(models.Audiobook.id == req.audiobook_id).first()
    if not ab:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Audiobook not found")
    db_service.check_document_access(db, ab.document, current_user, "listen")

    rec = db_service.upsert_downloaded_book(
        db=db,
        user_id=current_user.id,
        audiobook_id=req.audiobook_id,
        download_status=req.download_status,
        local_storage_key=req.local_storage_key,
        file_size_bytes=req.file_size_bytes,
    )
    return schemas.DownloadedBookResponse(
        id=rec.id,
        user_id=rec.user_id,
        audiobook_id=rec.audiobook_id,
        download_status=rec.download_status.value,
        local_storage_key=rec.local_storage_key,
        file_size_bytes=rec.file_size_bytes,
        downloaded_at=rec.downloaded_at,
        deleted_at=rec.deleted_at,
        updated_at=rec.updated_at,
    )


@router.delete(
    "/api/downloads/{audiobook_id}",
    status_code=status.HTTP_204_NO_CONTENT,
    tags=["Downloads"],
)
def remove_download(
    audiobook_id: int,
    current_user: models.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """Mark a downloaded audiobook as removed (tombstone)."""
    rec = (
        db.query(models.DownloadedBook)
        .filter(
            models.DownloadedBook.user_id == current_user.id,
            models.DownloadedBook.audiobook_id == audiobook_id,
        )
        .first()
    )
    if not rec:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Download record not found")
    rec.download_status = models.DownloadStatus.REMOVED
    rec.deleted_at = db_service.utc_now()
    db.commit()


# ==========================================
# SYNCHRONIZATION ENDPOINTS (SQLite <-> MySQL)
# ==========================================

@router.post("/api/sync/push", response_model=schemas.SyncPushResponse, tags=["Synchronization"])
def sync_push(
    req: schemas.SyncPushRequest,
    current_user: models.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """Idempotently push offline SQLite mutations to central MySQL."""
    return db_service.process_sync_push(db, current_user.id, req.items)


@router.get("/api/sync/pull", response_model=schemas.SyncPullResponse, tags=["Synchronization"])
def sync_pull(
    since: Optional[datetime] = None,
    current_user: models.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """Pull latest listening progress, download records, and user settings from central MySQL."""
    prog_q = db.query(models.ListeningProgress).filter(models.ListeningProgress.user_id == current_user.id)
    dl_q = db.query(models.DownloadedBook).filter(models.DownloadedBook.user_id == current_user.id)
    if since is not None:
        prog_q = prog_q.filter(models.ListeningProgress.updated_at >= since)
        dl_q = dl_q.filter(models.DownloadedBook.updated_at >= since)

    settings = db_service.get_or_create_user_settings(db, current_user.id)
    return schemas.SyncPullResponse(
        server_time=db_service.utc_now(),
        listening_progress=prog_q.all(),
        downloaded_books=[
            schemas.DownloadedBookResponse(
                id=r.id,
                user_id=r.user_id,
                audiobook_id=r.audiobook_id,
                download_status=r.download_status.value if hasattr(r.download_status, "value") else str(r.download_status),
                local_storage_key=r.local_storage_key,
                file_size_bytes=r.file_size_bytes,
                downloaded_at=r.downloaded_at,
                deleted_at=r.deleted_at,
                updated_at=r.updated_at,
            )
            for r in dl_q.all()
        ],
        user_settings=schemas.UserSettingsResponse(
            id=settings.id,
            user_id=settings.user_id,
            playback_speed=settings.playback_speed,
            preferred_language=settings.preferred_language,
            preferred_voice=settings.preferred_voice,
            theme=settings.theme.value if hasattr(settings.theme, "value") else str(settings.theme),
            updated_at=settings.updated_at,
        ),
    )


@router.get("/api/sync/queue", response_model=List[schemas.SyncQueueResponse], tags=["Synchronization"])
def list_sync_queue(
    current_user: models.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """Inspect recent synchronization records for the current user."""
    recs = (
        db.query(models.SyncQueue)
        .filter(models.SyncQueue.user_id == current_user.id)
        .order_by(desc(models.SyncQueue.created_at))
        .limit(50)
        .all()
    )
    return [
        schemas.SyncQueueResponse(
            id=r.id,
            user_id=r.user_id,
            device_id=r.device_id,
            entity_type=r.entity_type,
            entity_id=r.entity_id,
            operation=r.operation,
            idempotency_key=r.idempotency_key,
            status=r.status.value if hasattr(r.status, "value") else str(r.status),
            retry_count=r.retry_count,
            conflict_resolved_by=r.conflict_resolved_by,
            error_message=r.error_message,
            client_updated_at=r.client_updated_at,
            server_received_at=r.server_received_at,
            created_at=r.created_at,
            updated_at=r.updated_at,
        )
        for r in recs
    ]


# ==========================================
# PROCESSING JOBS ENDPOINTS
# ==========================================

@router.get(
    "/api/documents/{document_id}/jobs",
    response_model=List[schemas.ProcessingJobResponse],
    tags=["Processing Jobs"],
)
def list_document_jobs(
    document_id: int,
    current_user: models.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """List all processing jobs and their stages/progress for a document."""
    doc = db.query(models.Document).filter(models.Document.id == document_id).first()
    if not doc:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Document not found")
    db_service.check_document_access(db, doc, current_user, "view")

    jobs = (
        db.query(models.ProcessingJob)
        .filter(models.ProcessingJob.document_id == document_id)
        .order_by(desc(models.ProcessingJob.created_at))
        .all()
    )
    return [
        schemas.ProcessingJobResponse(
            id=j.id,
            document_id=j.document_id,
            audiobook_id=j.audiobook_id,
            job_type=j.job_type,
            stage=j.stage,
            status=j.status.value if hasattr(j.status, "value") else str(j.status),
            progress_percentage=j.progress_percentage,
            retry_count=j.retry_count,
            error_message=j.error_message,
            started_at=j.started_at,
            completed_at=j.completed_at,
            created_at=j.created_at,
            updated_at=j.updated_at,
        )
        for j in jobs
    ]
