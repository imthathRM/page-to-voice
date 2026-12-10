import json
from datetime import datetime, timezone
from typing import Optional, Tuple, List
from fastapi import HTTPException, status
from sqlalchemy.orm import Session

import models
import schemas


def utc_now() -> datetime:
    return datetime.now(timezone.utc)


def _as_utc(dt: Optional[datetime]) -> Optional[datetime]:
    if dt is None:
        return None
    if dt.tzinfo is None:
        return dt.replace(tzinfo=timezone.utc)
    return dt.astimezone(timezone.utc)


def get_or_create_role(db: Session, role_name: str = "user") -> models.Role:
    role = db.query(models.Role).filter(models.Role.name == role_name).first()
    if not role:
        role = models.Role(
            name=role_name,
            description=f"{role_name.capitalize()} role",
        )
        db.add(role)
        db.commit()
        db.refresh(role)
    return role


def get_or_create_user_settings(db: Session, user_id: int) -> models.UserSettings:
    settings = (
        db.query(models.UserSettings)
        .filter(models.UserSettings.user_id == user_id)
        .first()
    )
    if not settings:
        settings = models.UserSettings(user_id=user_id)
        db.add(settings)
        db.commit()
        db.refresh(settings)
    return settings


def check_document_access(
    db: Session,
    doc: models.Document,
    user: models.User,
    required_permission: str = "view",
) -> str:
    """
    Verify whether `user` can access `doc` (owner, admin, or shared user).
    Returns the effective permission string ('owner', 'admin', 'edit', 'listen', 'view').
    Raises 403 if unauthorized.
    """
    if doc.user_id == user.id:
        return "owner"
    if user.role == models.UserRole.ADMIN.value:
        return "admin"

    share = (
        db.query(models.DocumentShare)
        .filter(
            models.DocumentShare.document_id == doc.id,
            models.DocumentShare.shared_with_user_id == user.id,
        )
        .first()
    )
    if not share:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Access denied",
        )

    perm_rank = {"view": 1, "listen": 2, "edit": 3}
    share_perm = share.permission.value if hasattr(share.permission, "value") else str(share.permission)
    if perm_rank.get(share_perm, 0) < perm_rank.get(required_permission, 1):
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail=f"Requires '{required_permission}' permission",
        )
    return share_perm


def get_chapter_primary_audio(chapter: models.Chapter) -> Tuple[Optional[str], float]:
    """Resolve primary audio URL and total duration from a chapter's AudioAsset records."""
    if not chapter.audio_assets:
        return None, 0.0
    ordered = sorted(chapter.audio_assets, key=lambda a: (a.chunk_index, a.id))
    total_dur = sum(float(a.duration_seconds or 0.0) for a in ordered)
    return ordered[0].file_url, total_dur


def get_or_create_default_audiobook(
    db: Session,
    doc: models.Document,
    language: Optional[str] = None,
    voice_name: Optional[str] = None,
    version_type: str = "full",
    provider: Optional[str] = None,
) -> models.Audiobook:
    """Find a matching audiobook version for a document or create one."""
    lang = language or doc.source_language or "en"
    v_type = models.AudiobookVersionType(version_type)
    ab = (
        db.query(models.Audiobook)
        .filter(
            models.Audiobook.document_id == doc.id,
            models.Audiobook.language == lang,
            models.Audiobook.version_type == v_type,
        )
        .order_by(models.Audiobook.id.asc())
        .first()
    )
    if not ab:
        ab = models.Audiobook(
            document_id=doc.id,
            title=doc.title if v_type == models.AudiobookVersionType.FULL else f"{doc.title} (Summary)",
            version_type=v_type,
            language=lang,
            voice_name=voice_name,
            tts_provider=provider,
            status=models.JobStatus.PROCESSING,
        )
        db.add(ab)
        db.commit()
        db.refresh(ab)
    else:
        if voice_name and not ab.voice_name:
            ab.voice_name = voice_name
        if provider and not ab.tts_provider:
            ab.tts_provider = provider
        db.commit()
    return ab


def upsert_audio_asset(
    db: Session,
    audiobook_id: int,
    chapter_id: Optional[int],
    file_url: str,
    file_format: str = "mp3",
    duration_seconds: float = 0.0,
    chunk_index: int = 0,
    file_size_bytes: Optional[int] = None,
    asset_scope: str = "chapter",
) -> models.AudioAsset:
    """Create or update an AudioAsset (chapter-level or full-book) and recalculate Audiobook duration."""
    resolved_scope = models.AudioAssetScope(asset_scope if chapter_id is not None else "full_book")
    scope_key = f"chap_{chapter_id}" if (resolved_scope == models.AudioAssetScope.CHAPTER and chapter_id is not None) else "full_book"

    asset = (
        db.query(models.AudioAsset)
        .filter(
            models.AudioAsset.audiobook_id == audiobook_id,
            models.AudioAsset.scope_key == scope_key,
            models.AudioAsset.chunk_index == chunk_index,
        )
        .first()
    )
    if asset:
        asset.file_url = file_url
        asset.file_format = file_format
        asset.duration_seconds = float(duration_seconds or 0.0)
        if file_size_bytes is not None:
            asset.file_size_bytes = file_size_bytes
    else:
        asset = models.AudioAsset(
            audiobook_id=audiobook_id,
            chapter_id=chapter_id if resolved_scope == models.AudioAssetScope.CHAPTER else None,
            asset_scope=resolved_scope,
            scope_key=scope_key,
            chunk_index=chunk_index,
            file_url=file_url,
            file_format=file_format,
            duration_seconds=float(duration_seconds or 0.0),
            file_size_bytes=file_size_bytes,
        )
        db.add(asset)

    db.flush()
    recalculate_audiobook_duration(db, audiobook_id)
    db.commit()
    db.refresh(asset)
    return asset


def recalculate_audiobook_duration(db: Session, audiobook_id: int) -> None:
    ab = db.query(models.Audiobook).filter(models.Audiobook.id == audiobook_id).first()
    if ab:
        assets = db.query(models.AudioAsset).filter(models.AudioAsset.audiobook_id == audiobook_id).all()
        ab.total_duration_seconds = sum(float(a.duration_seconds or 0.0) for a in assets)


def upsert_listening_progress_with_resolution(
    db: Session,
    user_id: int,
    audiobook_id: int,
    last_chapter_id: Optional[int],
    current_position_seconds: float,
    is_completed: bool,
    expected_version: Optional[int] = None,
    client_updated_at: Optional[datetime] = None,
) -> Tuple[models.ListeningProgress, str]:
    """
    Create or update listening progress using optimistic version checks rather than
    relying blindly on client clocks.
    Returns (progress_row, resolution_strategy: 'client_applied' | 'server_wins').
    """
    prog = (
        db.query(models.ListeningProgress)
        .filter(
            models.ListeningProgress.user_id == user_id,
            models.ListeningProgress.audiobook_id == audiobook_id,
        )
        .first()
    )
    if prog:
        if expected_version is not None and expected_version < prog.version:
            # Server has a newer committed version -> server-authoritative wins
            return prog, "server_wins"
        prog.last_chapter_id = last_chapter_id
        prog.current_position_seconds = float(current_position_seconds)
        prog.is_completed = bool(is_completed)
        prog.version += 1
        resolution = "client_applied"
    else:
        prog = models.ListeningProgress(
            user_id=user_id,
            audiobook_id=audiobook_id,
            last_chapter_id=last_chapter_id,
            current_position_seconds=float(current_position_seconds),
            is_completed=bool(is_completed),
            version=1,
        )
        db.add(prog)
        resolution = "client_applied"

    db.commit()
    db.refresh(prog)
    return prog, resolution


def upsert_listening_progress(
    db: Session,
    user_id: int,
    audiobook_id: int,
    last_chapter_id: Optional[int],
    current_position_seconds: float,
    is_completed: bool,
    expected_version: Optional[int] = None,
    client_updated_at: Optional[datetime] = None,
) -> models.ListeningProgress:
    prog, _ = upsert_listening_progress_with_resolution(
        db=db,
        user_id=user_id,
        audiobook_id=audiobook_id,
        last_chapter_id=last_chapter_id,
        current_position_seconds=current_position_seconds,
        is_completed=is_completed,
        expected_version=expected_version,
        client_updated_at=client_updated_at,
    )
    return prog


def upsert_downloaded_book(
    db: Session,
    user_id: int,
    audiobook_id: int,
    download_status: str,
    local_storage_key: Optional[str] = None,
    file_size_bytes: Optional[int] = None,
) -> models.DownloadedBook:
    rec = (
        db.query(models.DownloadedBook)
        .filter(
            models.DownloadedBook.user_id == user_id,
            models.DownloadedBook.audiobook_id == audiobook_id,
        )
        .first()
    )
    status_enum = models.DownloadStatus(download_status)
    if rec:
        rec.download_status = status_enum
        if local_storage_key is not None:
            rec.local_storage_key = local_storage_key
        if file_size_bytes is not None:
            rec.file_size_bytes = file_size_bytes
        if status_enum == models.DownloadStatus.REMOVED:
            rec.deleted_at = utc_now()
        else:
            rec.deleted_at = None
            if status_enum == models.DownloadStatus.COMPLETED and rec.downloaded_at is None:
                rec.downloaded_at = utc_now()
    else:
        rec = models.DownloadedBook(
            user_id=user_id,
            audiobook_id=audiobook_id,
            download_status=status_enum,
            local_storage_key=local_storage_key,
            file_size_bytes=file_size_bytes,
            downloaded_at=utc_now() if status_enum == models.DownloadStatus.COMPLETED else None,
            deleted_at=utc_now() if status_enum == models.DownloadStatus.REMOVED else None,
        )
        db.add(rec)
    db.commit()
    db.refresh(rec)
    return rec


def process_sync_push(
    db: Session,
    user_id: int,
    items: List[schemas.SyncItemIn],
) -> schemas.SyncPushResponse:
    """
    Process a batch of offline sync mutations idempotently using `sync_queue.idempotency_key`
    with server-authoritative optimistic version conflict resolution and tombstone support.
    """
    processed = 0
    skipped = 0
    conflicts = 0
    failed = 0
    results: List[schemas.SyncPushItemResult] = []

    for item in items:
        existing = (
            db.query(models.SyncQueue)
            .filter(models.SyncQueue.idempotency_key == item.idempotency_key)
            .first()
        )
        if existing and existing.status == models.JobStatus.COMPLETED:
            skipped += 1
            results.append(
                schemas.SyncPushItemResult(
                    idempotency_key=item.idempotency_key,
                    status="skipped_duplicate",
                    conflict_resolved_by="deduplicated",
                )
            )
            continue

        queue_rec = existing or models.SyncQueue(
            user_id=user_id,
            device_id=item.device_id,
            entity_type=item.entity_type,
            entity_id=item.entity_id,
            operation=item.operation,
            payload_json=item.payload_json,
            idempotency_key=item.idempotency_key,
            status=models.JobStatus.PROCESSING,
            client_updated_at=_as_utc(item.client_updated_at) or utc_now(),
            server_received_at=utc_now(),
        )
        if not existing:
            db.add(queue_rec)
            db.flush()
        else:
            queue_rec.status = models.JobStatus.PROCESSING
            queue_rec.retry_count += 1
            queue_rec.server_received_at = utc_now()

        try:
            payload = json.loads(item.payload_json) if item.payload_json else {}
            resolution = "client_applied"
            auth_version = None

            if item.entity_type == "listening_progress" and item.operation == "upsert":
                ab = db.query(models.Audiobook).filter(models.Audiobook.id == item.entity_id).first()
                if not ab:
                    raise ValueError(f"Audiobook {item.entity_id} not found")
                prog, resolution = upsert_listening_progress_with_resolution(
                    db=db,
                    user_id=user_id,
                    audiobook_id=item.entity_id,
                    last_chapter_id=payload.get("last_chapter_id"),
                    current_position_seconds=float(payload.get("current_position_seconds", 0.0)),
                    is_completed=bool(payload.get("is_completed", False)),
                    expected_version=item.expected_version or payload.get("expected_version"),
                    client_updated_at=item.client_updated_at,
                )
                auth_version = prog.version
                if resolution == "server_wins":
                    conflicts += 1
            elif item.entity_type == "downloaded_books":
                ab = db.query(models.Audiobook).filter(models.Audiobook.id == item.entity_id).first()
                if not ab:
                    raise ValueError(f"Audiobook {item.entity_id} not found")
                dl_status = "removed" if item.operation == "delete" else payload.get("download_status", "completed")
                upsert_downloaded_book(
                    db=db,
                    user_id=user_id,
                    audiobook_id=item.entity_id,
                    download_status=dl_status,
                    local_storage_key=payload.get("local_storage_key"),
                    file_size_bytes=payload.get("file_size_bytes"),
                )
            elif item.entity_type == "user_settings" and item.operation == "upsert":
                settings = get_or_create_user_settings(db, user_id)
                if "playback_speed" in payload:
                    settings.playback_speed = float(payload["playback_speed"])
                if "preferred_language" in payload:
                    settings.preferred_language = str(payload["preferred_language"])
                if "preferred_voice" in payload:
                    settings.preferred_voice = payload["preferred_voice"]
                if "theme" in payload:
                    settings.theme = models.ThemeMode(payload["theme"])
                db.commit()

            queue_rec.status = models.JobStatus.COMPLETED
            queue_rec.conflict_resolved_by = resolution
            queue_rec.error_message = None
            db.commit()
            processed += 1
            results.append(
                schemas.SyncPushItemResult(
                    idempotency_key=item.idempotency_key,
                    status="conflict_server_wins" if resolution == "server_wins" else "completed",
                    conflict_resolved_by=resolution,
                    authoritative_version=auth_version,
                )
            )
        except Exception as exc:
            db.rollback()
            q = (
                db.query(models.SyncQueue)
                .filter(models.SyncQueue.idempotency_key == item.idempotency_key)
                .first()
            )
            if q:
                q.status = models.JobStatus.FAILED
                q.retry_count += 1
                q.error_message = str(exc)
                db.commit()
            failed += 1
            results.append(
                schemas.SyncPushItemResult(
                    idempotency_key=item.idempotency_key,
                    status="failed",
                    error_message=str(exc),
                )
            )

    return schemas.SyncPushResponse(
        processed=processed,
        skipped_duplicates=skipped,
        conflicts=conflicts,
        failed=failed,
        results=results,
    )
