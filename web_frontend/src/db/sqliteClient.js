/**
 * Page to Voice - Browser Offline SQLite Store (SQLite WASM + OPFS with Explicit Fallback)
 *
 * Manages offline downloaded audiobooks, offline listening progress, sync metadata,
 * and pending sync_queue mutations in a real SQLite database in the browser.
 *
 * Persistence Tiers:
 * - 'opfs-persistent': True persistent SQLite via Origin Private File System (OPFS).
 * - 'memory-temporary': Temporary in-memory SQLite with best-effort localStorage
 *   snapshots (used only when OPFS/COOP-COEP is unavailable; NOT equivalent to OPFS).
 */

import sqlite3InitModule from '@sqlite.org/sqlite-wasm';

const DB_FILENAME = 'page_to_voice_offline.sqlite3';
const FALLBACK_STORAGE_KEY = 'page_to_voice_sqlite_fallback_v2';
const MAX_SYNC_RETRIES = 5;

let dbPromise = null;
let storageMode = 'initializing';
let isPersistentStorage = false;
let lastStorageWarning = null;

const SCHEMA_SQL = `
  CREATE TABLE IF NOT EXISTS downloaded_books (
    audiobook_id INTEGER PRIMARY KEY,
    document_id INTEGER NOT NULL,
    title TEXT NOT NULL,
    language TEXT NOT NULL DEFAULT 'en',
    download_status TEXT NOT NULL DEFAULT 'completed',
    local_storage_key TEXT,
    file_size_bytes INTEGER DEFAULT 0,
    downloaded_at TEXT,
    deleted_at TEXT,
    updated_at TEXT NOT NULL
  );

  CREATE TABLE IF NOT EXISTS offline_listening_progress (
    audiobook_id INTEGER PRIMARY KEY,
    last_chapter_id INTEGER,
    current_position_seconds REAL NOT NULL DEFAULT 0.0,
    is_completed INTEGER NOT NULL DEFAULT 0,
    version INTEGER NOT NULL DEFAULT 1,
    updated_at TEXT NOT NULL
  );

  CREATE TABLE IF NOT EXISTS sync_queue (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    entity_type TEXT NOT NULL,
    entity_id INTEGER NOT NULL,
    operation TEXT NOT NULL,
    payload_json TEXT,
    idempotency_key TEXT NOT NULL UNIQUE,
    status TEXT NOT NULL DEFAULT 'pending',
    retry_count INTEGER NOT NULL DEFAULT 0,
    error_message TEXT,
    expected_version INTEGER,
    client_updated_at TEXT NOT NULL
  );

  CREATE TABLE IF NOT EXISTS sync_meta (
    key TEXT PRIMARY KEY,
    value TEXT NOT NULL
  );
`;

function persistFallbackSnapshot(db) {
  if (storageMode !== 'memory-temporary' || typeof window === 'undefined') return;
  try {
    const downloads = db.selectObjects('SELECT * FROM downloaded_books');
    const progress = db.selectObjects('SELECT * FROM offline_listening_progress');
    const queue = db.selectObjects('SELECT * FROM sync_queue');
    const meta = db.selectObjects('SELECT * FROM sync_meta');
    window.localStorage.setItem(
      FALLBACK_STORAGE_KEY,
      JSON.stringify({ downloads, progress, queue, meta })
    );
  } catch (err) {
    lastStorageWarning = `Temporary storage snapshot failed: ${err.message}`;
  }
}

function restoreFallbackSnapshot(db) {
  if (typeof window === 'undefined') return;
  try {
    const raw = window.localStorage.getItem(FALLBACK_STORAGE_KEY);
    if (!raw) return;
    const parsed = JSON.parse(raw);

    for (const d of parsed.downloads || []) {
      db.exec({
        sql: `INSERT OR REPLACE INTO downloaded_books
              (audiobook_id, document_id, title, language, download_status, local_storage_key, file_size_bytes, downloaded_at, deleted_at, updated_at)
              VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
        bind: [
          d.audiobook_id,
          d.document_id,
          d.title,
          d.language,
          d.download_status,
          d.local_storage_key,
          d.file_size_bytes,
          d.downloaded_at,
          d.deleted_at || null,
          d.updated_at,
        ],
      });
    }
    for (const p of parsed.progress || []) {
      db.exec({
        sql: `INSERT OR REPLACE INTO offline_listening_progress
              (audiobook_id, last_chapter_id, current_position_seconds, is_completed, version, updated_at)
              VALUES (?, ?, ?, ?, ?, ?)`,
        bind: [
          p.audiobook_id,
          p.last_chapter_id,
          p.current_position_seconds,
          p.is_completed,
          p.version || 1,
          p.updated_at,
        ],
      });
    }
    for (const q of parsed.queue || []) {
      db.exec({
        sql: `INSERT OR IGNORE INTO sync_queue
              (entity_type, entity_id, operation, payload_json, idempotency_key, status, retry_count, error_message, expected_version, client_updated_at)
              VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
        bind: [
          q.entity_type,
          q.entity_id,
          q.operation,
          q.payload_json,
          q.idempotency_key,
          q.status,
          q.retry_count || 0,
          q.error_message || null,
          q.expected_version || null,
          q.client_updated_at,
        ],
      });
    }
    for (const m of parsed.meta || []) {
      db.exec({
        sql: 'INSERT OR REPLACE INTO sync_meta (key, value) VALUES (?, ?)',
        bind: [m.key, m.value],
      });
    }
  } catch (err) {
    lastStorageWarning = `Could not restore temporary snapshot: ${err.message}`;
  }
}

export async function initOfflineDb() {
  if (dbPromise) return dbPromise;

  dbPromise = (async () => {
    const sqlite3 = await sqlite3InitModule({
      print: () => {},
      printErr: (...args) => console.warn('[SQLite WASM]', ...args),
    });

    let db;
    if ('opfs' in sqlite3 && sqlite3.oo1?.OpfsDb) {
      try {
        db = new sqlite3.oo1.OpfsDb(`/${DB_FILENAME}`);
        storageMode = 'opfs-persistent';
        isPersistentStorage = true;
        if (typeof navigator !== 'undefined' && navigator.storage?.persist) {
          navigator.storage.persist().then((granted) => {
            isPersistentStorage = granted;
          }).catch(() => {});
        }
      } catch (opfsErr) {
        lastStorageWarning = `OPFS unavailable (${opfsErr.message}); using temporary in-memory fallback.`;
        db = new sqlite3.oo1.DB(':memory:', 'ct');
        storageMode = 'memory-temporary';
        isPersistentStorage = false;
      }
    } else {
      lastStorageWarning = 'Browser does not support OPFS SQLite; using temporary in-memory fallback.';
      db = new sqlite3.oo1.DB(':memory:', 'ct');
      storageMode = 'memory-temporary';
      isPersistentStorage = false;
    }

    db.exec(SCHEMA_SQL);
    if (storageMode === 'memory-temporary') {
      restoreFallbackSnapshot(db);
    }
    return db;
  })();

  return dbPromise;
}

export function getOfflineStorageInfo() {
  return {
    storageMode,
    isPersistent: isPersistentStorage,
    warning: lastStorageWarning,
  };
}

export async function getOrCreateDeviceId() {
  const db = await initOfflineDb();
  const rows = db.selectObjects("SELECT value FROM sync_meta WHERE key = 'device_id'");
  if (rows[0]?.value) return rows[0].value;
  const id = typeof crypto !== 'undefined' && crypto.randomUUID
    ? `web-${crypto.randomUUID()}`
    : `web-${Date.now()}-${Math.random().toString(36).slice(2, 10)}`;
  db.exec({
    sql: "INSERT OR REPLACE INTO sync_meta (key, value) VALUES ('device_id', ?)",
    bind: [id],
  });
  persistFallbackSnapshot(db);
  return id;
}

export async function getSyncMeta(key) {
  const db = await initOfflineDb();
  const rows = db.selectObjects('SELECT value FROM sync_meta WHERE key = ?', [key]);
  return rows[0]?.value || null;
}

export async function setSyncMeta(key, value) {
  const db = await initOfflineDb();
  db.exec({
    sql: 'INSERT OR REPLACE INTO sync_meta (key, value) VALUES (?, ?)',
    bind: [key, String(value)],
  });
  persistFallbackSnapshot(db);
}

function makeIdempotencyKey(entityType, entityId) {
  const rand = typeof crypto !== 'undefined' && crypto.randomUUID
    ? crypto.randomUUID()
    : `${Date.now()}_${Math.random().toString(36).slice(2, 10)}`;
  return `web_${entityType}_${entityId}_${rand}`;
}

export async function enqueueSync(entityType, entityId, operation, payload, expectedVersion = null) {
  const db = await initOfflineDb();
  const now = new Date().toISOString();
  const key = makeIdempotencyKey(entityType, entityId);
  db.exec({
    sql: `INSERT INTO sync_queue (entity_type, entity_id, operation, payload_json, idempotency_key, status, retry_count, expected_version, client_updated_at)
          VALUES (?, ?, ?, ?, ?, 'pending', 0, ?, ?)`,
    bind: [entityType, entityId, operation, payload ? JSON.stringify(payload) : null, key, expectedVersion, now],
  });
  persistFallbackSnapshot(db);
  return key;
}

export async function saveListeningProgressOffline({
  audiobookId,
  lastChapterId = null,
  currentPositionSeconds = 0,
  isCompleted = false,
  version = null,
  queueForSync = true,
}) {
  const db = await initOfflineDb();
  const now = new Date().toISOString();
  const existing = await getListeningProgressOffline(audiobookId);
  const currentVersion = version ?? (existing?.version || 1);

  db.exec({
    sql: `INSERT OR REPLACE INTO offline_listening_progress
          (audiobook_id, last_chapter_id, current_position_seconds, is_completed, version, updated_at)
          VALUES (?, ?, ?, ?, ?, ?)`,
    bind: [audiobookId, lastChapterId, currentPositionSeconds, isCompleted ? 1 : 0, currentVersion, now],
  });
  if (queueForSync) {
    await enqueueSync(
      'listening_progress',
      audiobookId,
      'upsert',
      {
        last_chapter_id: lastChapterId,
        current_position_seconds: currentPositionSeconds,
        is_completed: Boolean(isCompleted),
      },
      currentVersion
    );
  } else {
    persistFallbackSnapshot(db);
  }
}

export async function getListeningProgressOffline(audiobookId) {
  const db = await initOfflineDb();
  const rows = db.selectObjects(
    'SELECT * FROM offline_listening_progress WHERE audiobook_id = ?',
    [audiobookId]
  );
  return rows[0] || null;
}

export async function saveDownloadedBookOffline({
  audiobookId,
  documentId,
  title,
  language = 'en',
  localStorageKey = null,
  fileSizeBytes = 0,
  queueForSync = true,
}) {
  const db = await initOfflineDb();
  const now = new Date().toISOString();
  const key = localStorageKey || `opfs://audiobook_${audiobookId}`;
  db.exec({
    sql: `INSERT OR REPLACE INTO downloaded_books
          (audiobook_id, document_id, title, language, download_status, local_storage_key, file_size_bytes, downloaded_at, deleted_at, updated_at)
          VALUES (?, ?, ?, ?, 'completed', ?, ?, ?, NULL, ?)`,
    bind: [audiobookId, documentId, title, language, key, fileSizeBytes, now, now],
  });
  if (queueForSync) {
    await enqueueSync('downloaded_books', audiobookId, 'upsert', {
      download_status: 'completed',
      local_storage_key: key,
      file_size_bytes: fileSizeBytes,
    });
  } else {
    persistFallbackSnapshot(db);
  }
}

export async function getDownloadedBooksOffline() {
  const db = await initOfflineDb();
  return db.selectObjects(
    "SELECT * FROM downloaded_books WHERE download_status != 'removed' AND deleted_at IS NULL ORDER BY updated_at DESC"
  );
}

export async function removeDownloadedBookOffline(audiobookId, queueForSync = true) {
  const db = await initOfflineDb();
  const now = new Date().toISOString();
  db.exec({
    sql: "UPDATE downloaded_books SET download_status = 'removed', deleted_at = ?, updated_at = ? WHERE audiobook_id = ?",
    bind: [now, now, audiobookId],
  });
  if (queueForSync) {
    await enqueueSync('downloaded_books', audiobookId, 'delete', { download_status: 'removed' });
  } else {
    persistFallbackSnapshot(db);
  }
}

export async function getPendingSyncItems() {
  const db = await initOfflineDb();
  return db.selectObjects(
    `SELECT * FROM sync_queue WHERE status IN ('pending', 'failed') AND retry_count < ? ORDER BY id ASC`,
    [MAX_SYNC_RETRIES]
  );
}

export async function markSyncItemsStatus(idempotencyKeys, status, errorMsg = null) {
  if (!idempotencyKeys || idempotencyKeys.length === 0) return;
  const db = await initOfflineDb();
  const placeholders = idempotencyKeys.map(() => '?').join(',');
  if (status === 'failed') {
    db.exec({
      sql: `UPDATE sync_queue SET status = ?, retry_count = retry_count + 1, error_message = ? WHERE idempotency_key IN (${placeholders})`,
      bind: [status, errorMsg, ...idempotencyKeys],
    });
  } else {
    db.exec({
      sql: `UPDATE sync_queue SET status = ?, error_message = NULL WHERE idempotency_key IN (${placeholders})`,
      bind: [status, ...idempotencyKeys],
    });
  }
  persistFallbackSnapshot(db);
}
