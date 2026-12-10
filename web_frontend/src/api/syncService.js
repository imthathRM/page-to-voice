import axiosInstance from './axiosClient';
import {
  initOfflineDb,
  getOfflineStorageInfo,
  getOrCreateDeviceId,
  getSyncMeta,
  setSyncMeta,
  getPendingSyncItems,
  markSyncItemsStatus,
  saveListeningProgressOffline,
  saveDownloadedBookOffline,
  getDownloadedBooksOffline,
  removeDownloadedBookOffline,
} from '../db/sqliteClient';

export const syncService = {
  // User Settings
  async getUserSettings() {
    const res = await axiosInstance.get('/api/settings');
    return res.data;
  },

  async updateUserSettings(payload) {
    const res = await axiosInstance.put('/api/settings', payload);
    return res.data;
  },

  // Document Sharing
  async getSharedWithMe() {
    const res = await axiosInstance.get('/api/documents/shared-with-me');
    return res.data;
  },

  async shareDocument(documentId, { recipientEmail, permission = 'listen' }) {
    const res = await axiosInstance.post(`/api/documents/${documentId}/share`, {
      recipient_email: recipientEmail,
      permission,
    });
    return res.data;
  },

  async getDocumentShares(documentId) {
    const res = await axiosInstance.get(`/api/documents/${documentId}/shares`);
    return res.data;
  },

  async revokeDocumentShare(documentId, shareId) {
    await axiosInstance.delete(`/api/documents/${documentId}/shares/${shareId}`);
  },

  // Audiobooks & Progress
  async getDocumentAudiobooks(documentId) {
    const res = await axiosInstance.get(`/api/documents/${documentId}/audiobooks`);
    return res.data;
  },

  async saveListeningProgress(audiobookId, { lastChapterId, currentPositionSeconds, isCompleted = false }) {
    await saveListeningProgressOffline({
      audiobookId,
      lastChapterId,
      currentPositionSeconds,
      isCompleted,
      queueForSync: !navigator.onLine,
    });

    if (navigator.onLine) {
      try {
        const res = await axiosInstance.put(`/api/audiobooks/${audiobookId}/progress`, {
          last_chapter_id: lastChapterId,
          current_position_seconds: currentPositionSeconds,
          is_completed: isCompleted,
          client_updated_at: new Date().toISOString(),
        });
        if (res.data?.version) {
          await saveListeningProgressOffline({
            audiobookId,
            lastChapterId: res.data.last_chapter_id,
            currentPositionSeconds: res.data.current_position_seconds,
            isCompleted: res.data.is_completed,
            version: res.data.version,
            queueForSync: false,
          });
        }
        return res.data;
      } catch (err) {
        await saveListeningProgressOffline({
          audiobookId,
          lastChapterId,
          currentPositionSeconds,
          isCompleted,
          queueForSync: true,
        });
        throw err;
      }
    }
    return null;
  },

  // Downloads (SQLite + MySQL with tombstones)
  async saveOfflineBook({ audiobookId, documentId, title, language = 'en', fileSizeBytes = 0 }) {
    await saveDownloadedBookOffline({
      audiobookId,
      documentId,
      title,
      language,
      fileSizeBytes,
      queueForSync: !navigator.onLine,
    });

    if (navigator.onLine) {
      try {
        const res = await axiosInstance.post('/api/downloads', {
          audiobook_id: audiobookId,
          download_status: 'completed',
          local_storage_key: `opfs://audiobook_${audiobookId}`,
          file_size_bytes: fileSizeBytes,
        });
        return res.data;
      } catch {
        await saveDownloadedBookOffline({
          audiobookId,
          documentId,
          title,
          language,
          fileSizeBytes,
          queueForSync: true,
        });
      }
    }
    return null;
  },

  async getOfflineBooks() {
    return await getDownloadedBooksOffline();
  },

  async removeOfflineBook(audiobookId) {
    await removeDownloadedBookOffline(audiobookId, !navigator.onLine);
    if (navigator.onLine) {
      try {
        await axiosInstance.delete(`/api/downloads/${audiobookId}`);
      } catch {
        // Ignore if not on server
      }
    }
  },

  // Synchronization (SQLite <-> MySQL)
  async getSyncStatus() {
    await initOfflineDb();
    const pending = await getPendingSyncItems();
    const info = getOfflineStorageInfo();
    return {
      ...info,
      pendingCount: pending.length,
    };
  },

  async syncNow() {
    await initOfflineDb();
    const deviceId = await getOrCreateDeviceId();
    const pending = await getPendingSyncItems();

    let pushSummary = { processed: 0, skipped_duplicates: 0, conflicts: 0, failed: 0 };
    if (pending.length > 0) {
      const payload = {
        items: pending.map((item) => ({
          entity_type: item.entity_type,
          entity_id: item.entity_id,
          operation: item.operation,
          payload_json: item.payload_json,
          idempotency_key: item.idempotency_key,
          device_id: deviceId,
          expected_version: item.expected_version || undefined,
          client_updated_at: item.client_updated_at,
        })),
      };
      const pushRes = await axiosInstance.post('/api/sync/push', payload);
      pushSummary = pushRes.data;

      const completedKeys = (pushSummary.results || [])
        .filter((r) => ['completed', 'skipped_duplicate', 'conflict_server_wins'].includes(r.status))
        .map((r) => r.idempotency_key);
      const failedKeys = (pushSummary.results || [])
        .filter((r) => r.status === 'failed')
        .map((r) => r.idempotency_key);

      await markSyncItemsStatus(completedKeys, 'completed');
      await markSyncItemsStatus(failedKeys, 'failed', 'Server sync rejected item');
    }

    const lastPullAt = await getSyncMeta('last_pull_at');
    const pullRes = await axiosInstance.get('/api/sync/pull', {
      params: lastPullAt ? { since: lastPullAt } : {},
    });
    const pullData = pullRes.data;

    // Hydrate local SQLite with authoritative server progress
    for (const p of pullData.listening_progress || []) {
      await saveListeningProgressOffline({
        audiobookId: p.audiobook_id,
        lastChapterId: p.last_chapter_id,
        currentPositionSeconds: p.current_position_seconds,
        isCompleted: p.is_completed,
        version: p.version || 1,
        queueForSync: false,
      });
    }

    // Apply download tombstones from server
    for (const d of pullData.downloaded_books || []) {
      if (d.download_status === 'removed' || d.deleted_at) {
        await removeDownloadedBookOffline(d.audiobook_id, false);
      }
    }

    if (pullData.server_time) {
      await setSyncMeta('last_pull_at', pullData.server_time);
    }

    return {
      push: pushSummary,
      pull: pullData,
      ...getOfflineStorageInfo(),
    };
  },
};

export default syncService;
