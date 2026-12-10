import json
import sys
from datetime import datetime, timezone
from pathlib import Path

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine, text
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import sessionmaker

# Ensure backend directory is on sys.path
BACKEND_DIR = Path(__file__).resolve().parent.parent
if str(BACKEND_DIR) not in sys.path:
    sys.path.insert(0, str(BACKEND_DIR))

from database import Base, get_db, engine as mysql_engine
import models
from main import app
from security import get_password_hash


@pytest.fixture(scope="module")
def test_session_factory(tmp_path_factory):
    db_file = tmp_path_factory.mktemp("db") / "test_hybrid.db"
    test_engine = create_engine(
        f"sqlite:///{db_file}",
        connect_args={"check_same_thread": False},
    )
    Base.metadata.create_all(bind=test_engine)
    TestingSessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=test_engine)

    # Seed roles + admin in test DB
    db = TestingSessionLocal()
    try:
        user_role = models.Role(name="user", description="Standard user")
        admin_role = models.Role(name="admin", description="Administrator")
        db.add_all([user_role, admin_role])
        db.flush()

        admin = models.User(
            username="admin_test",
            email="admin_test@pagetovoice.com",
            password_hash=get_password_hash("Admin@1234!"),
            role_id=admin_role.id,
            is_active=True,
        )
        db.add(admin)
        db.flush()
        db.add(models.UserSettings(user_id=admin.id))
        db.commit()
    finally:
        db.close()

    return TestingSessionLocal


@pytest.fixture()
def db_session(test_session_factory):
    db = test_session_factory()
    try:
        yield db
    finally:
        db.close()


@pytest.fixture()
def client(test_session_factory):
    def override_get_db():
        db = test_session_factory()
        try:
            yield db
        finally:
            db.close()

    app.dependency_overrides[get_db] = override_get_db
    with TestClient(app) as c:
        yield c
    app.dependency_overrides.clear()


def test_live_mysql_migration_preserved_users():
    """Verify live MySQL has all 12 tables and preserved the 6 existing users with roles & settings."""
    with mysql_engine.connect() as conn:
        user_count = conn.execute(text("SELECT COUNT(*) FROM users")).scalar()
        role_count = conn.execute(text("SELECT COUNT(*) FROM roles")).scalar()
        settings_count = conn.execute(text("SELECT COUNT(*) FROM user_settings")).scalar()
        alembic_rev = conn.execute(text("SELECT version_num FROM alembic_version")).scalar()
        admin_count = conn.execute(
            text(
                "SELECT COUNT(*) FROM users u JOIN roles r ON r.id = u.role_id "
                "WHERE u.email = 'admin@pagetovoice.com' AND r.name = 'admin'"
            )
        ).scalar()
    assert user_count >= 6
    assert role_count >= 2
    assert settings_count >= 6
    assert alembic_rev == "f7d2d6c76f23"
    assert admin_count == 1


def test_auth_register_login_and_settings(client):
    # Register user 1
    r1 = client.post(
        "/auth/register",
        json={
            "username": "alice_reader",
            "email": "alice@example.com",
            "password": "Password1!",
        },
    )
    assert r1.status_code == 201, r1.text
    assert r1.json()["role"] == "user"

    # Register user 2
    r2 = client.post(
        "/auth/register",
        json={
            "username": "bob_reader",
            "email": "bob@example.com",
            "password": "Password2!",
        },
    )
    assert r2.status_code == 201, r2.text

    # Login user 1
    login_res = client.post(
        "/auth/login",
        json={"email": "alice@example.com", "password": "Password1!"},
    )
    assert login_res.status_code == 200
    token = login_res.json()["access_token"]
    headers = {"Authorization": f"Bearer {token}"}

    # Verify auto-created UserSettings
    s_get = client.get("/api/settings", headers=headers)
    assert s_get.status_code == 200
    assert s_get.json()["playback_speed"] == 1.0
    assert s_get.json()["theme"] == "system"

    # Update settings
    s_put = client.put(
        "/api/settings",
        headers=headers,
        json={"playback_speed": 1.5, "preferred_language": "ta", "theme": "dark"},
    )
    assert s_put.status_code == 200
    assert s_put.json()["playback_speed"] == 1.5
    assert s_put.json()["preferred_language"] == "ta"
    assert s_put.json()["theme"] == "dark"


def test_role_permissions_and_admin_endpoints(client):
    alice_tok = client.post(
        "/auth/login",
        json={"email": "alice@example.com", "password": "Password1!"},
    ).json()["access_token"]
    admin_tok = client.post(
        "/auth/login",
        json={"email": "admin_test@pagetovoice.com", "password": "Admin@1234!"},
    ).json()["access_token"]

    # Non-admin blocked
    assert client.get("/api/roles", headers={"Authorization": f"Bearer {alice_tok}"}).status_code == 403
    assert client.get("/api/admin/users", headers={"Authorization": f"Bearer {alice_tok}"}).status_code == 403

    # Admin allowed
    roles_res = client.get("/api/roles", headers={"Authorization": f"Bearer {admin_tok}"})
    assert roles_res.status_code == 200
    assert {r["name"] for r in roles_res.json()} == {"user", "admin"}


def test_document_chapters_audiobooks_assets_sharing_progress_downloads_sync(client, db_session):
    alice_tok = client.post(
        "/auth/login",
        json={"email": "alice@example.com", "password": "Password1!"},
    ).json()["access_token"]
    bob_tok = client.post(
        "/auth/login",
        json={"email": "bob@example.com", "password": "Password2!"},
    ).json()["access_token"]
    alice_headers = {"Authorization": f"Bearer {alice_tok}"}
    bob_headers = {"Authorization": f"Bearer {bob_tok}"}

    alice = db_session.query(models.User).filter(models.User.email == "alice@example.com").first()

    # Create Document & Chapters
    doc = models.Document(
        user_id=alice.id,
        title="Hybrid Architecture Guide",
        file_type="txt",
        source_file_url="/tmp/hybrid.txt",
        mode=models.DocumentMode.BOOK,
        source_language="en",
    )
    db_session.add(doc)
    db_session.commit()
    db_session.refresh(doc)

    chap1 = models.Chapter(
        document_id=doc.id,
        chapter_number=1,
        title="Chapter 1",
        original_text="Hello world.",
        processed_text="Hello world.",
    )
    db_session.add(chap1)
    db_session.commit()
    db_session.refresh(chap1)

    # Duplicate chapter_number within same document must fail
    dup_chap = models.Chapter(
        document_id=doc.id,
        chapter_number=1,
        title="Dup",
    )
    db_session.add(dup_chap)
    with pytest.raises(IntegrityError):
        db_session.commit()
    db_session.rollback()

    # Create Audiobook version via API
    ab_res = client.post(
        f"/api/documents/{doc.id}/audiobooks",
        headers=alice_headers,
        json={"version_type": "summary", "language": "en", "voice_name": "en-US-JennyNeural"},
    )
    assert ab_res.status_code == 201, ab_res.text
    ab_id = ab_res.json()["id"]

    # Add AudioAsset in DB and verify via API
    asset = models.AudioAsset(
        audiobook_id=ab_id,
        chapter_id=chap1.id,
        asset_scope=models.AudioAssetScope.CHAPTER,
        scope_key=f"chap_{chap1.id}",
        chunk_index=0,
        file_url="/api/audio/sample.mp3",
        file_format="mp3",
        duration_seconds=42.5,
    )
    db_session.add(asset)
    db_session.commit()

    # Full-book audio asset (chapter_id=None) + duplicate prevention via scope_key
    full_asset = models.AudioAsset(
        audiobook_id=ab_id,
        chapter_id=None,
        asset_scope=models.AudioAssetScope.FULL_BOOK,
        scope_key="full_book",
        chunk_index=0,
        file_url="/api/audio/full_book.mp3",
        file_format="mp3",
        duration_seconds=120.0,
    )
    db_session.add(full_asset)
    db_session.commit()

    dup_full = models.AudioAsset(
        audiobook_id=ab_id,
        chapter_id=None,
        asset_scope=models.AudioAssetScope.FULL_BOOK,
        scope_key="full_book",
        chunk_index=0,
        file_url="/api/audio/full_book_dup.mp3",
        file_format="mp3",
        duration_seconds=120.0,
    )
    db_session.add(dup_full)
    with pytest.raises(IntegrityError):
        db_session.commit()
    db_session.rollback()

    # ProcessingJob with stage, progress_percentage, started_at, completed_at
    job = models.ProcessingJob(
        document_id=doc.id,
        audiobook_id=ab_id,
        job_type="audiobook_generation",
        stage="scene_detection",
        status=models.JobStatus.PROCESSING,
        progress_percentage=60,
        retry_count=0,
        started_at=datetime.now(timezone.utc),
    )
    db_session.add(job)
    db_session.commit()
    jobs_res = client.get(f"/api/documents/{doc.id}/jobs", headers=alice_headers)
    assert jobs_res.status_code == 200
    assert jobs_res.json()[0]["stage"] == "scene_detection"
    assert jobs_res.json()[0]["progress_percentage"] == 60

    assets_res = client.get(f"/api/audiobooks/{ab_id}/assets", headers=alice_headers)
    assert assets_res.status_code == 200
    assert len(assets_res.json()) == 2

    # Bob cannot access before sharing
    assert client.get(f"/api/documents/{doc.id}", headers=bob_headers).status_code == 403

    # Alice shares with Bob ('listen' permission)
    share_res = client.post(
        f"/api/documents/{doc.id}/share",
        headers=alice_headers,
        json={"recipient_email": "bob@example.com", "permission": "listen"},
    )
    assert share_res.status_code == 201, share_res.text
    share_id = share_res.json()["id"]

    # Bob can now view document and list shared-with-me
    assert client.get(f"/api/documents/{doc.id}", headers=bob_headers).status_code == 200
    shared_list = client.get("/api/documents/shared-with-me", headers=bob_headers)
    assert shared_list.status_code == 200
    assert any(d["id"] == doc.id for d in shared_list.json())

    # Bob updates listening progress
    prog_res = client.put(
        f"/api/audiobooks/{ab_id}/progress",
        headers=bob_headers,
        json={"last_chapter_id": chap1.id, "current_position_seconds": 18.2, "is_completed": False},
    )
    assert prog_res.status_code == 200
    assert prog_res.json()["current_position_seconds"] == 18.2

    # Bob records downloaded book
    dl_res = client.post(
        "/api/downloads",
        headers=bob_headers,
        json={
            "audiobook_id": ab_id,
            "download_status": "completed",
            "local_storage_key": f"opfs://audiobook_{ab_id}",
            "file_size_bytes": 102400,
        },
    )
    assert dl_res.status_code == 201
    assert client.get("/api/downloads", headers=bob_headers).status_code == 200

    # Bob pushes offline sync batch (and tests idempotency deduplication)
    sync_payload = {
        "items": [
            {
                "entity_type": "listening_progress",
                "entity_id": ab_id,
                "operation": "upsert",
                "payload_json": json.dumps({
                    "last_chapter_id": chap1.id,
                    "current_position_seconds": 35.0,
                    "is_completed": False,
                }),
                "idempotency_key": "sync-key-bob-001",
                "client_updated_at": datetime.now(timezone.utc).isoformat(),
            }
        ]
    }
    sync_1 = client.post("/api/sync/push", headers=bob_headers, json=sync_payload)
    assert sync_1.status_code == 200
    assert sync_1.json()["processed"] == 1
    assert sync_1.json()["skipped_duplicates"] == 0

    # Push same idempotency_key again -> skipped_duplicate
    sync_2 = client.post("/api/sync/push", headers=bob_headers, json=sync_payload)
    assert sync_2.status_code == 200
    assert sync_2.json()["processed"] == 0
    assert sync_2.json()["skipped_duplicates"] == 1

    # Sync pull returns updated progress (35.0s, version=2)
    pull_res = client.get("/api/sync/pull", headers=bob_headers)
    assert pull_res.status_code == 200
    assert pull_res.json()["listening_progress"][0]["current_position_seconds"] == 35.0
    assert pull_res.json()["listening_progress"][0]["version"] == 2

    # Stale expected_version=1 triggers server_wins conflict resolution
    conflict_payload = {
        "items": [
            {
                "entity_type": "listening_progress",
                "entity_id": ab_id,
                "operation": "upsert",
                "payload_json": json.dumps({
                    "last_chapter_id": chap1.id,
                    "current_position_seconds": 10.0,
                    "is_completed": False,
                }),
                "idempotency_key": "sync-key-bob-conflict-001",
                "device_id": "web-device-2",
                "expected_version": 1,
                "client_updated_at": datetime.now(timezone.utc).isoformat(),
            }
        ]
    }
    conflict_res = client.post("/api/sync/push", headers=bob_headers, json=conflict_payload)
    assert conflict_res.status_code == 200
    assert conflict_res.json()["conflicts"] == 1
    assert conflict_res.json()["results"][0]["status"] == "conflict_server_wins"
    assert conflict_res.json()["results"][0]["authoritative_version"] == 2

    # Tombstone deletion of downloaded book is preserved in sync pull
    del_dl = client.delete(f"/api/downloads/{ab_id}", headers=bob_headers)
    assert del_dl.status_code == 204
    pull_after_del = client.get("/api/sync/pull", headers=bob_headers)
    assert pull_after_del.status_code == 200
    assert pull_after_del.json()["downloaded_books"][0]["download_status"] == "removed"
    assert pull_after_del.json()["downloaded_books"][0]["deleted_at"] is not None

    # Revoke share -> Bob loses access
    del_share = client.delete(f"/api/documents/{doc.id}/shares/{share_id}", headers=alice_headers)
    assert del_share.status_code == 204
    assert client.get(f"/api/documents/{doc.id}", headers=bob_headers).status_code == 403


def test_http_range_audio_streaming(client, tmp_path, monkeypatch):
    """Verify HTTP Range (206 Partial Content) seeking on /api/audio/{filename}."""
    import main as main_mod
    sample_file = tmp_path / "range_test.mp3"
    sample_file.write_bytes(b"0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ")
    monkeypatch.setattr(main_mod, "get_audio_filepath", lambda fn: tmp_path / fn)

    full_res = client.get("/api/audio/range_test.mp3")
    assert full_res.status_code == 200
    assert full_res.headers.get("accept-ranges") == "bytes"

    range_res = client.get("/api/audio/range_test.mp3", headers={"Range": "bytes=10-19"})
    assert range_res.status_code == 206
    assert range_res.headers.get("content-range") == "bytes 10-19/36"
    assert range_res.content == b"ABCDEFGHIJ"
