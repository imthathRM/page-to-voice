import { useState, useEffect, useRef } from 'react';
import Button from '../common/Button/Button';
import LoadingSpinner from '../common/LoadingSpinner/LoadingSpinner';
import Alert from '../common/Alert/Alert';
import Modal from '../common/Modal/Modal';
import documentService from '../../api/documentService';
import './Screens.css';

export function DocumentDetailScreen({ documentId, onNavigate, onPlayAudio, onSyncPlaylist }) {
  const [doc, setDoc] = useState(null);
  const [isLoading, setIsLoading] = useState(true);
  const [isProcessing, setIsProcessing] = useState(false);
  const [errorMsg, setErrorMsg] = useState(null);
  const [successMsg, setSuccessMsg] = useState(null);
  const [processInfo, setProcessInfo] = useState(null);

  // Active AI action states
  const [activeActionChapter, setActiveActionChapter] = useState(null);
  const [actionLoading, setActionLoading] = useState(false);
  const [summaryModal, setSummaryModal] = useState({ open: false, title: '', content: '' });
  const [translateModal, setTranslateModal] = useState({ open: false, chapter: null, targetLang: 'ta' });
  const [viewModes, setViewModes] = useState({}); // { [chapterId]: 'processed' | 'original' }
  const [chapterLanguages, setChapterLanguages] = useState({}); // { [chapterId]: 'en' | 'ta' | 'si' }

  // Audiobook Batch Generation & Voice states
  const [audiobookProgress, setAudiobookProgress] = useState(null);
  const [isStartingAudiobook, setIsStartingAudiobook] = useState(false);
  const [isGeneratingAudiobook, setIsGeneratingAudiobook] = useState(false);
  const [voiceModalOpen, setVoiceModalOpen] = useState(false);
  const [availableVoices, setAvailableVoices] = useState([]);
  const [selectedVoice, setSelectedVoice] = useState('');
  const [voiceProvider, setVoiceProvider] = useState('azure');
  const pollTimerRef = useRef(null);
  const autoPlayPendingRef = useRef(false);
  const idlePollCountRef = useRef(0);
  const docRef = useRef(null);
  const onPlayAudioRef = useRef(onPlayAudio);
  const onSyncPlaylistRef = useRef(onSyncPlaylist);

  useEffect(() => {
    docRef.current = doc;
    onPlayAudioRef.current = onPlayAudio;
    onSyncPlaylistRef.current = onSyncPlaylist;
  });


  const fetchDocument = async () => {
    setIsLoading(true);
    setErrorMsg(null);
    try {
      const data = await documentService.getDocument(documentId);
      setDoc(data);
    } catch (err) {
      setErrorMsg(err.message || 'Failed to load document details.');
    } finally {
      setIsLoading(false);
    }
  };

  useEffect(() => {
    const lifecycle = { mounted: true };

    if (documentId) {
      documentService
        .getDocument(documentId)
        .then(async (data) => {
          if (!lifecycle.mounted) return;
          setDoc(data);

          if (data?.status === 'processing') {
            try {
              const progressData = await documentService.getAudiobookProgress(documentId);
              if (!lifecycle.mounted) return;
              setAudiobookProgress(progressData);
              if (progressData?.status === 'processing') {
                setIsGeneratingAudiobook(true);
              }
            } catch {
              // Non-fatal: progress endpoint may be idle
            }
          }
        })
        .catch((err) => {
          if (lifecycle.mounted) setErrorMsg(err.message || 'Failed to load document details.');
        })
        .finally(() => {
          if (lifecycle.mounted) setIsLoading(false);
        });
    }
    return () => {
      lifecycle.mounted = false;
    };
  }, [documentId]);

  // Synchronize active audio playlist whenever chapters update
  useEffect(() => {
    if (doc?.id && doc?.chapters && onSyncPlaylistRef.current) {
      onSyncPlaylistRef.current(doc.id, doc.chapters);
    }
  }, [doc?.id, doc?.chapters]);

  // Load available voices when document is loaded
  useEffect(() => {
    if (doc?.source_language) {
      documentService
        .getAvailableVoices(doc.source_language)
        .then((res) => {
          setAvailableVoices(res.voices || []);
          setVoiceProvider(res.provider || 'azure');
          if (res.voices && res.voices.length > 0) {
            setSelectedVoice(res.voices[0].name);
          }
        })
        .catch((err) => {
          console.warn('Could not load voices:', err);
        });
    }
  }, [doc?.source_language]);

  // Audiobook progress polling effect
  useEffect(() => {
    if (!isGeneratingAudiobook || !documentId) {
      if (pollTimerRef.current) {
        clearInterval(pollTimerRef.current);
        pollTimerRef.current = null;
      }
      return undefined;
    }

    const pollState = { cancelled: false };
    idlePollCountRef.current = 0;

    const stopPolling = () => {
      if (pollTimerRef.current) {
        clearInterval(pollTimerRef.current);
        pollTimerRef.current = null;
      }
    };

    const pollProgress = async () => {
      try {
        const progressData = await documentService.getAudiobookProgress(documentId);
        if (pollState.cancelled) return;
        setAudiobookProgress(progressData);

        const currentDoc = docRef.current;
        let mergedChapters = currentDoc?.chapters || [];

        const mergeChapterProgress = (chaptersList) => {
          const hasChanged = chaptersList.some((ch) => {
            const matched = progressData.chapters.find((p) => p.chapter_id === ch.id);
            return Boolean(
              matched &&
              matched.audio_url &&
              (matched.audio_url !== ch.audio_file_url || matched.duration_seconds !== ch.duration_seconds)
            );
          });
          if (!hasChanged) {
            return { next: chaptersList, hasChanged: false };
          }
          const next = chaptersList.map((ch) => {
            const matched = progressData.chapters.find((p) => p.chapter_id === ch.id);
            if (
              matched &&
              matched.audio_url &&
              (matched.audio_url !== ch.audio_file_url || matched.duration_seconds !== ch.duration_seconds)
            ) {
              return {
                ...ch,
                audio_file_url: matched.audio_url,
                duration_seconds: matched.duration_seconds,
              };
            }
            return ch;
          });
          return { next, hasChanged: true };
        };

        // Update local document chapter audio states as they complete
        if (progressData?.chapters && currentDoc?.chapters) {
          mergedChapters = mergeChapterProgress(currentDoc.chapters).next;

          setDoc((prev) => {
            if (!prev || !prev.chapters) return prev;
            const { next, hasChanged } = mergeChapterProgress(prev.chapters);
            return hasChanged ? { ...prev, chapters: next } : prev;
          });
        }

        // Auto-play Chapter 1 when ready if user just launched generation
        if (autoPlayPendingRef.current && progressData?.chapters) {
          const chap1 = progressData.chapters.find((p) => p.chapter_number === 1);
          const playCallback = onPlayAudioRef.current;
          if (chap1 && chap1.audio_url && playCallback) {
            autoPlayPendingRef.current = false;
            const firstChap = mergedChapters[0];
            playCallback({
              documentId: currentDoc?.id,
              title: chap1.title || 'Chapter 1',
              chapter_number: 1,
              audio_url: chap1.audio_url,
              duration_seconds: chap1.duration_seconds,
              documentTitle: currentDoc?.title,
              text: firstChap?.processed_text || firstChap?.original_text,
              playlist: mergedChapters,
              currentIndex: 0,
            });
            setSuccessMsg('Chapter 1 is ready! Immediate playback started.');
          }
        }

        if (progressData.status === 'completed' || progressData.overall_progress_percent === 100) {
          setIsGeneratingAudiobook(false);
          autoPlayPendingRef.current = false;
          setSuccessMsg('Audiobook generation completed! All chapters are ready to listen.');
          stopPolling();
        } else if (progressData.status === 'failed') {
          setIsGeneratingAudiobook(false);
          autoPlayPendingRef.current = false;
          const failedChapter = progressData.chapters?.find((c) => c.status === 'failed' && c.error);
          setErrorMsg(
            failedChapter
              ? `Audiobook generation failed: ${failedChapter.error}`
              : 'Audiobook generation failed. Please retry failed chapters.'
          );
          stopPolling();
        } else if (progressData.status === 'idle') {
          idlePollCountRef.current += 1;
          if (idlePollCountRef.current >= 3) {
            setIsGeneratingAudiobook(false);
            autoPlayPendingRef.current = false;
            stopPolling();
          }
        } else {
          idlePollCountRef.current = 0;
        }
      } catch (err) {
        console.warn('Progress polling error:', err);
      }
    };

    pollProgress();
    pollTimerRef.current = setInterval(pollProgress, 2500);

    return () => {
      pollState.cancelled = true;
      stopPolling();
    };
  }, [isGeneratingAudiobook, documentId]);

  const handleProcessDocument = async () => {
    setIsProcessing(true);
    setErrorMsg(null);
    setSuccessMsg(null);
    try {
      const result = await documentService.processDocument(documentId);
      setChapterLanguages({});
      setProcessInfo(result);
      setSuccessMsg(result.message);
      await fetchDocument();
    } catch (err) {
      setErrorMsg(err.message || 'Processing failed.');
      await fetchDocument();
    } finally {
      setIsProcessing(false);
    }
  };

  const toggleViewMode = (chapterId) => {
    setViewModes((prev) => ({
      ...prev,
      [chapterId]: prev[chapterId] === 'original' ? 'processed' : 'original',
    }));
  };

  const handleCleanText = async (chapter) => {
    setActionLoading(true);
    setActiveActionChapter(chapter.id);
    setErrorMsg(null);
    try {
      const sourceText = chapter.processed_text || chapter.original_text;
      const chapterLang = chapterLanguages[chapter.id] || doc.source_language || undefined;
      const res = await documentService.cleanText({
        text: sourceText,
        language: chapterLang,
        chapterId: chapter.id,
      });
      setDoc((prev) => ({
        ...prev,
        chapters: prev.chapters.map((c) =>
          c.id === chapter.id ? { ...c, processed_text: res.cleaned_text } : c
        ),
      }));
      setViewModes((prev) => ({ ...prev, [chapter.id]: 'processed' }));
      setSuccessMsg(`Chapter ${chapter.chapter_number} narration text cleaned by Gemini AI.`);
    } catch (err) {
      setErrorMsg(err.response?.data?.detail || err.message || 'Failed to clean text.');
    } finally {
      setActionLoading(false);
      setActiveActionChapter(null);
    }
  };

  const handleSummarize = async (chapter) => {
    setActionLoading(true);
    setActiveActionChapter(chapter.id);
    setErrorMsg(null);
    try {
      const sourceText = chapter.processed_text || chapter.original_text;
      const res = await documentService.summarizeText({
        text: sourceText,
        language: doc.source_language || undefined,
        chapterId: chapter.id,
      });
      setSummaryModal({
        open: true,
        title: `Summary - ${chapter.title || `Chapter ${chapter.chapter_number}`}`,
        content: res.summary,
      });
    } catch (err) {
      setErrorMsg(err.response?.data?.detail || err.message || 'Summarization failed.');
    } finally {
      setActionLoading(false);
      setActiveActionChapter(null);
    }
  };

  const handleOpenTranslate = (chapter) => {
    const defaultTarget = doc.source_language === 'en' ? 'ta' : 'en';
    setTranslateModal({
      open: true,
      chapter,
      targetLang: defaultTarget,
    });
  };

  const handleExecuteTranslate = async () => {
    const chapter = translateModal.chapter;
    if (!chapter) return;

    const targetLang = translateModal.targetLang;
    setActionLoading(true);
    setActiveActionChapter(chapter.id);
    setErrorMsg(null);
    try {
      const sourceText = chapter.processed_text || chapter.original_text;
      const sourceLang = chapterLanguages[chapter.id] || doc.source_language || undefined;
      const res = await documentService.translateText({
        text: sourceText,
        sourceLanguage: sourceLang,
        targetLanguage: targetLang,
        chapterId: chapter.id,
      });
      setChapterLanguages((prev) => ({ ...prev, [chapter.id]: targetLang }));
      setDoc((prev) => ({
        ...prev,
        chapters: prev.chapters.map((c) =>
          c.id === chapter.id ? { ...c, processed_text: res.translated_text } : c
        ),
      }));
      setViewModes((prev) => ({ ...prev, [chapter.id]: 'processed' }));
      setTranslateModal({ open: false, chapter: null, targetLang: 'ta' });
      setSuccessMsg(
        `Chapter ${chapter.chapter_number} translated to ${targetLang.toUpperCase()} successfully!`
      );
    } catch (err) {
      setErrorMsg(err.response?.data?.detail || err.message || 'Translation failed.');
    } finally {
      setActionLoading(false);
      setActiveActionChapter(null);
    }
  };

  const handleGenerateSingleTTS = async (chapter) => {
    setActionLoading(true);
    setActiveActionChapter(chapter.id);
    setErrorMsg(null);
    try {
      const docLang = doc.source_language || 'en';
      const chapterLang = chapterLanguages[chapter.id] || docLang;
      const voiceForLang = chapterLang === docLang ? (selectedVoice || undefined) : undefined;
      const res = await documentService.generateTTS({
        chapterId: chapter.id,
        text: chapter.processed_text || chapter.original_text,
        language: chapterLang,
        voiceName: voiceForLang,
      });
      const updatedChapters = doc.chapters.map((c) =>
        c.id === chapter.id
          ? { ...c, audio_file_url: res.audio_url, duration_seconds: res.duration_seconds }
          : c
      );
      setDoc((prev) => ({
        ...prev,
        chapters: updatedChapters,
      }));
      setSuccessMsg(`Audio generated for Chapter ${chapter.chapter_number} (${res.provider}, ${res.duration_seconds}s)!`);

      if (onPlayAudio) {
        const cIndex = updatedChapters.findIndex((c) => c.id === chapter.id);
        onPlayAudio({
          documentId: doc.id,
          title: chapter.title,
          chapter_number: chapter.chapter_number,
          audio_url: res.audio_url,
          duration_seconds: res.duration_seconds,
          documentTitle: doc.title,
          text: chapter.processed_text || chapter.original_text,
          playlist: updatedChapters,
          currentIndex: cIndex >= 0 ? cIndex : 0,
        });
      }
    } catch (err) {
      setErrorMsg(err.message || 'TTS generation failed.');
    } finally {
      setActionLoading(false);
      setActiveActionChapter(null);
    }
  };

  const handleStartAudiobookGeneration = async () => {
    const chaps = doc?.chapters || [];
    const total = chaps.length;
    const completed = chaps.filter((c) => c.audio_file_url).length;
    const isRegeneratingAll = total > 0 && completed === total;

    setVoiceModalOpen(false);
    setIsStartingAudiobook(true);
    setErrorMsg(null);
    try {
      await documentService.generateAudiobook(documentId, {
        voiceName: selectedVoice || undefined,
        language: doc.source_language || 'en',
        forceRegenerate: isRegeneratingAll,
      });
      autoPlayPendingRef.current = true;
      setIsGeneratingAudiobook(true);
      setSuccessMsg('Audiobook synthesis started. Chapter 1 is prioritized and will auto-play as soon as ready!');
    } catch (err) {
      setIsGeneratingAudiobook(false);
      autoPlayPendingRef.current = false;
      setErrorMsg(err.message || 'Failed to start audiobook generation.');
    } finally {
      setIsStartingAudiobook(false);
    }
  };

  const handleRetryChapter = async (chapter) => {
    setActionLoading(true);
    setActiveActionChapter(chapter.id);
    setErrorMsg(null);
    try {
      const res = await documentService.retryChapterAudio(chapter.id);
      setDoc((prev) => ({
        ...prev,
        chapters: prev.chapters.map((c) =>
          c.id === chapter.id
            ? { ...c, audio_file_url: res.audio_url, duration_seconds: res.duration_seconds }
            : c
        ),
      }));
      setSuccessMsg(`Chapter ${chapter.chapter_number} audio re-generated successfully!`);
    } catch (err) {
      setErrorMsg(err.message || 'Retry generation failed.');
    } finally {
      setActionLoading(false);
      setActiveActionChapter(null);
    }
  };

  const handlePlayChapterAudio = (chap) => {
    if (!onPlayAudio || !chap.audio_file_url) return;
    const currentIndex = doc.chapters.findIndex((c) => c.id === chap.id);
    onPlayAudio({
      documentId: doc.id,
      title: chap.title,
      chapter_number: chap.chapter_number,
      audio_url: chap.audio_file_url,
      duration_seconds: chap.duration_seconds,
      documentTitle: doc.title,
      text: chap.processed_text || chap.original_text,
      playlist: doc.chapters,
      currentIndex: currentIndex >= 0 ? currentIndex : 0,
    });
  };

  const handleStreamChapterAudio = async (chap) => {
    if (!onPlayAudio) return;
    try {
      await documentService.prioritizeChapter(chap.id);
    } catch {
      // non-fatal
    }
    const currentIndex = doc.chapters.findIndex((c) => c.id === chap.id);
    const streamUrl = documentService.getChapterStreamUrl(chap.id);
    onPlayAudio({
      documentId: doc.id,
      title: chap.title,
      chapter_number: chap.chapter_number,
      audio_url: streamUrl,
      duration_seconds: chap.duration_seconds || 60,
      documentTitle: doc.title,
      text: chap.processed_text || chap.original_text,
      playlist: doc.chapters,
      currentIndex: currentIndex >= 0 ? currentIndex : 0,
      isStreaming: true,
    });
  };

  const handlePrioritizeChapter = async (chap) => {
    try {
      await documentService.prioritizeChapter(chap.id);
      setSuccessMsg(`Chapter #${chap.chapter_number} prioritized in background generation!`);
    } catch (err) {
      setErrorMsg(err.message || 'Failed to prioritize chapter.');
    }
  };

  // Helper to determine chapter badge
  const getChapterProgressStatus = (chap) => {
    if (chap.audio_file_url) return { status: 'completed', label: 'Audio Ready' };
    if (audiobookProgress?.chapters) {
      const p = audiobookProgress.chapters.find((item) => item.chapter_id === chap.id);
      if (p) {
        if (p.status === 'processing') return { status: 'processing', label: 'Synthesizing...' };
        if (p.status === 'failed') return { status: 'failed', label: 'Failed' };
        if (p.status === 'completed') return { status: 'completed', label: 'Audio Ready' };
      }
    }
    if (isGeneratingAudiobook) return { status: 'pending', label: 'Queued' };
    return { status: 'pending', label: 'No Audio' };
  };

  if (isLoading) {
    return (
      <div className="screen-container">
        <div className="detail-view-wrap">
          <div className="dashboard-loading-box">
            <LoadingSpinner size="lg" label="Loading document..." />
          </div>
        </div>
      </div>
    );
  }

  if (!doc) {
    return (
      <div className="screen-container">
        <div className="detail-view-wrap">
          <Alert type="error" title="Not Found">
            <p className="detail-not-found-text">Document could not be located.</p>
            <div className="detail-not-found-action">
              <Button variant="primary" size="sm" onClick={() => onNavigate('dashboard')}>
                Back to Dashboard
              </Button>
            </div>
          </Alert>
        </div>
      </div>
    );
  }

  const completedCount = doc.chapters?.filter((c) => c.audio_file_url).length || 0;
  const totalCount = doc.chapters?.length || 0;
  const overallPercent = totalCount > 0 ? Math.round((completedCount / totalCount) * 100) : 0;

  return (
    <div className="screen-container">
      <div className="detail-view-wrap">
        {/* Navigation Breadcrumb */}
        <div className="detail-topbar">
          <Button variant="outline" size="sm" onClick={() => onNavigate('dashboard')}>
            <span className="btn-content-inline">
              <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
                <line x1="19" y1="12" x2="5" y2="12" />
                <polyline points="12 19 5 12 12 5" />
              </svg>
              <span>Back to Dashboard</span>
            </span>
          </Button>
          <div className="doc-badge-group">
            <span className="file-type-pill">{doc.file_type}</span>
            <span className={`status-badge ${doc.status}`}>{doc.status}</span>
          </div>
        </div>

        {errorMsg && (
          <Alert type="error" title="Error" onClose={() => setErrorMsg(null)}>
            {errorMsg}
          </Alert>
        )}

        {!errorMsg && doc.status === 'failed' && doc.error_message && (
          <Alert type="error" title="Processing Failed">
            {doc.error_message}
          </Alert>
        )}

        {successMsg && (
          <Alert type="success" title="Success" onClose={() => setSuccessMsg(null)}>
            {successMsg}
          </Alert>
        )}

        {/* Document Header Card */}
        <section className="detail-view-header" aria-label="Document Overview">
          <div className="detail-header-top">
            <div className="detail-header-info">
              <span className="detail-eyebrow">Document Details</span>
              <h1 className="detail-doc-title">{doc.title}</h1>

              <div className="detail-meta-list">
                <span className="detail-meta-item">
                  <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" aria-hidden="true">
                    <rect x="3" y="4" width="18" height="18" rx="2" ry="2" />
                    <line x1="16" y1="2" x2="16" y2="6" />
                    <line x1="8" y1="2" x2="8" y2="6" />
                    <line x1="3" y1="10" x2="21" y2="10" />
                  </svg>
                  <span>Uploaded {new Date(doc.created_at).toLocaleDateString()}</span>
                </span>
                <span className="detail-meta-item">
                  <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" aria-hidden="true">
                    <line x1="8" y1="6" x2="21" y2="6" />
                    <line x1="8" y1="12" x2="21" y2="12" />
                    <line x1="8" y1="18" x2="21" y2="18" />
                    <line x1="3" y1="6" x2="3.01" y2="6" />
                    <line x1="3" y1="12" x2="3.01" y2="12" />
                    <line x1="3" y1="18" x2="3.01" y2="18" />
                  </svg>
                  <span>{totalCount} {totalCount === 1 ? 'Chapter' : 'Chapters'}</span>
                </span>
                <span className="detail-meta-item">
                  <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" aria-hidden="true">
                    <circle cx="12" cy="12" r="10" />
                    <line x1="2" y1="12" x2="22" y2="12" />
                    <path d="M12 2a15.3 15.3 0 0 1 4 10 15.3 15.3 0 0 1-4 10 15.3 15.3 0 0 1-4-10 15.3 15.3 0 0 1 4-10z" />
                  </svg>
                  <span>Language: <strong>{doc.source_language?.toUpperCase() || 'EN'}</strong></span>
                </span>
                <span className="detail-meta-item">
                  <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" aria-hidden="true">
                    <polygon points="11 5 6 9 2 9 2 15 6 15 11 19 11 5" />
                    <path d="M15.54 8.46a5 5 0 0 1 0 7.07" />
                  </svg>
                  <span>Audio: <strong>{completedCount} / {totalCount} ready</strong></span>
                </span>
                {processInfo?.document_format && (
                  <span className="detail-meta-item">
                    <span>Type: <strong>{processInfo.document_format}</strong></span>
                  </span>
                )}
                {processInfo?.metadata?.author && (
                  <span className="detail-meta-item">
                    <span>Author: <strong>{processInfo.metadata.author}</strong></span>
                  </span>
                )}
                {processInfo?.metadata?.page_count && (
                  <span className="detail-meta-item">
                    <span>Pages: <strong>{processInfo.metadata.page_count}</strong></span>
                  </span>
                )}
              </div>
            </div>

            <div className="detail-header-actions">
              <Button
                variant="outline"
                onClick={handleProcessDocument}
                loading={isProcessing}
                disabled={isProcessing || isStartingAudiobook || isGeneratingAudiobook}
              >
                {totalCount > 0 ? 'Re-Detect Chapters' : 'Detect Chapters'}
              </Button>

              {totalCount > 0 && (
                <Button
                  variant="primary"
                  onClick={() => setVoiceModalOpen(true)}
                  loading={isStartingAudiobook || isGeneratingAudiobook}
                  disabled={isStartingAudiobook || isGeneratingAudiobook || totalCount === 0}
                >
                  <span className="btn-content-inline">
                    <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" aria-hidden="true">
                      <polygon points="11 5 6 9 2 9 2 15 6 15 11 19 11 5" />
                      <path d="M19.07 4.93a10 10 0 0 1 0 14.14M15.54 8.46a5 5 0 0 1 0 7.07" />
                    </svg>
                    <span>
                      {completedCount === totalCount ? 'Regenerate Full Audiobook' : 'Generate Full Audiobook'}
                    </span>
                  </span>
                </Button>
              )}
            </div>
          </div>

          {totalCount > 0 && (
            <div className="detail-audio-summary-bar">
              <div className="detail-audio-summary-labels">
                <span>Audiobook Readiness</span>
                <span>{overallPercent}% ({completedCount} of {totalCount} chapters)</span>
              </div>
              <div className="progress-bar-bg">
                <div className="progress-bar-fill" style={{ width: `${overallPercent}%` }} />
              </div>
            </div>
          )}
        </section>

        {/* Live Audiobook Generation Banner */}
        {(isGeneratingAudiobook || (audiobookProgress && audiobookProgress.status === 'processing')) && (
          <div className="audiobook-banner" role="status" aria-live="polite">
            <div className="audiobook-banner-header">
              <div className="audiobook-banner-title">
                <span className="pulse-indicator" aria-hidden="true" />
                <span>
                  Synthesizing Audiobook with Microsoft Azure AI Speech (Chapter 1 Priority)
                </span>
              </div>
              <span className="audiobook-banner-count">
                {audiobookProgress?.completed_chapters ?? completedCount} of {totalCount} Chapters Complete ({audiobookProgress?.overall_progress_percent ?? overallPercent}%)
              </span>
            </div>

            <div className="progress-bar-bg progress-bar-lg">
              <div
                className="progress-bar-fill"
                style={{ width: `${audiobookProgress?.overall_progress_percent ?? overallPercent}%` }}
              />
            </div>

            <div className="audiobook-banner-footer">
              <span>
                First chapter is prioritized so you can listen while remaining chapters generate in the background.
              </span>
              <span>Provider: <strong>{voiceProvider.toUpperCase()}</strong></span>
            </div>
          </div>
        )}

        {/* Chapters Section */}
        <section className="chapters-section" aria-label="Document Chapters">
          <div className="section-header">
            <div className="section-title-group">
              <h2 className="section-title">Chapters</h2>
              <span className="section-count-badge">{totalCount}</span>
            </div>
            {totalCount === 0 && !isProcessing && (
              <span className="detail-empty-hint">
                Click &apos;Detect Chapters&apos; to extract document text.
              </span>
            )}
          </div>

          {totalCount === 0 ? (
            <div className="empty-state-card">
              <div className="empty-state-icon" aria-hidden="true">
                <svg width="26" height="26" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round">
                  <line x1="8" y1="6" x2="21" y2="6" />
                  <line x1="8" y1="12" x2="21" y2="12" />
                  <line x1="8" y1="18" x2="21" y2="18" />
                  <line x1="3" y1="6" x2="3.01" y2="6" />
                  <line x1="3" y1="12" x2="3.01" y2="12" />
                  <line x1="3" y1="18" x2="3.01" y2="18" />
                </svg>
              </div>
              <h3 className="empty-state-title">No chapters extracted yet</h3>
              <p className="empty-state-description">
                This document has not been parsed into chapters yet. Extract text to review chapters and generate narration.
              </p>
              <Button variant="primary" onClick={handleProcessDocument} loading={isProcessing}>
                Start Text Extraction
              </Button>
            </div>
          ) : (
            <div className="chapters-list">
              {doc.chapters.map((chap) => {
                const currentMode = viewModes[chap.id] || 'processed';
                const displayText =
                  currentMode === 'original' ? chap.original_text : (chap.processed_text || chap.original_text);
                const isWorking = actionLoading && activeActionChapter === chap.id;
                const statusInfo = getChapterProgressStatus(chap);

                return (
                  <article key={chap.id} className={`chapter-card chapter-card-${statusInfo.status}`}>
                    <div className="chapter-card-header">
                      <div className="chapter-title-block">
                        <div className="chapter-title-row">
                          <span className="chapter-number-badge">Ch. {chap.chapter_number}</span>
                          <h3 className="chapter-title-text">
                            {chap.title || `Chapter ${chap.chapter_number}`}
                          </h3>
                          <span className={`chapter-status-pill ${statusInfo.status}`}>
                            {statusInfo.status === 'processing' && <span className="pulse-indicator pulse-indicator-sm" aria-hidden="true" />}
                            {statusInfo.label}
                          </span>
                        </div>

                        <div className="chapter-meta-row">
                          <span className="chapter-meta-item">
                            <svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" aria-hidden="true">
                              <circle cx="12" cy="12" r="10" />
                              <polyline points="12 6 12 12 16 14" />
                            </svg>
                            <span>
                              {chap.duration_seconds > 0
                                ? `${Math.round(chap.duration_seconds)}s audio`
                                : 'No audio generated yet'}
                            </span>
                          </span>
                          <span className="chapter-view-badge">
                            {currentMode === 'original' ? 'Original Text' : 'Narration Text'}
                          </span>
                        </div>
                      </div>

                      <div className="chapter-toolbar" role="toolbar" aria-label={`Actions for Chapter ${chap.chapter_number}`}>
                        {/* Play Button if audio available */}
                        {chap.audio_file_url ? (
                          <button
                            type="button"
                            className="btn-tool primary"
                            onClick={() => handlePlayChapterAudio(chap)}
                            title="Play chapter audio"
                            aria-label={`Play audio for Chapter ${chap.chapter_number}`}
                          >
                            <svg width="13" height="13" viewBox="0 0 24 24" fill="currentColor" aria-hidden="true">
                              <path d="M5 3l14 9-14 9V3z" />
                            </svg>
                            <span>Play Audio</span>
                          </button>
                        ) : (
                          /* Live Streaming Audio Option */
                          <button
                            type="button"
                            className="btn-tool primary"
                            onClick={() => handleStreamChapterAudio(chap)}
                            title="Stream audio instantly without waiting for completion"
                            aria-label={`Stream audio for Chapter ${chap.chapter_number}`}
                          >
                            <svg width="13" height="13" viewBox="0 0 24 24" fill="currentColor" aria-hidden="true">
                              <polygon points="5 3 19 12 5 21 5 3" />
                            </svg>
                            <span>Stream &amp; Listen</span>
                          </button>
                        )}

                        {/* Prioritize button if chapter is queued */}
                        {!chap.audio_file_url && isGeneratingAudiobook && statusInfo.status === 'pending' && (
                          <button
                            type="button"
                            className="btn-tool"
                            onClick={() => handlePrioritizeChapter(chap)}
                            title="Move this chapter to top of the synthesis queue"
                          >
                            <svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
                              <polygon points="13 2 3 14 12 14 11 22 21 10 12 10 13 2" />
                            </svg>
                            <span>Prioritize</span>
                          </button>
                        )}

                        {/* Retry Button if chapter generation failed */}
                        {statusInfo.status === 'failed' && (
                          <button
                            type="button"
                            className="btn-tool btn-tool-danger"
                            onClick={() => handleRetryChapter(chap)}
                            disabled={isWorking}
                            title="Retry audio generation for this chapter"
                          >
                            <svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
                              <polyline points="23 4 23 10 17 10" />
                              <path d="M20.49 15a9 9 0 1 1-2.12-9.36L23 10" />
                            </svg>
                            <span>Retry Chapter</span>
                          </button>
                        )}

                        {/* Generate Speech TTS */}
                        <button
                          type="button"
                          className="btn-tool"
                          onClick={() => handleGenerateSingleTTS(chap)}
                          disabled={isWorking || isStartingAudiobook || isGeneratingAudiobook}
                          title={chap.audio_file_url ? 'Regenerate TTS audio' : 'Generate TTS audio'}
                        >
                          <svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" aria-hidden="true">
                            <polygon points="11 5 6 9 2 9 2 15 6 15 11 19 11 5" />
                            <path d="M19.07 4.93a10 10 0 0 1 0 14.14M15.54 8.46a5 5 0 0 1 0 7.07" />
                          </svg>
                          <span>{chap.audio_file_url ? 'Regenerate Audio' : 'Generate Audio (TTS)'}</span>
                        </button>

                        {/* Clean for Narration */}
                        <button
                          type="button"
                          className="btn-tool"
                          onClick={() => handleCleanText(chap)}
                          disabled={isWorking}
                          title="Clean chapter text for natural narration with Gemini AI"
                        >
                          <svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
                            <path d="M12 3l1.912 5.813a2 2 0 0 0 1.275 1.275L21 12l-5.813 1.912a2 2 0 0 0-1.275 1.275L12 21l-1.912-5.813a2 2 0 0 0-1.275-1.275L3 12l5.813-1.912a2 2 0 0 0 1.275-1.275L12 3z" />
                          </svg>
                          <span>Clean with AI</span>
                        </button>

                        {/* Summarize */}
                        <button
                          type="button"
                          className="btn-tool"
                          onClick={() => handleSummarize(chap)}
                          disabled={isWorking}
                          title="Generate chapter summary with Gemini AI"
                        >
                          <svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
                            <path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z" />
                            <polyline points="14 2 14 8 20 8" />
                            <line x1="16" y1="13" x2="8" y2="13" />
                            <line x1="16" y1="17" x2="8" y2="17" />
                          </svg>
                          <span>Summarize</span>
                        </button>

                        {/* Translate */}
                        <button
                          type="button"
                          className="btn-tool"
                          onClick={() => handleOpenTranslate(chap)}
                          disabled={isWorking}
                          title="Translate chapter text"
                        >
                          <svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
                            <circle cx="12" cy="12" r="10" />
                            <line x1="2" y1="12" x2="22" y2="12" />
                            <path d="M12 2a15.3 15.3 0 0 1 4 10 15.3 15.3 0 0 1-4 10 15.3 15.3 0 0 1-4-10 15.3 15.3 0 0 1 4-10z" />
                          </svg>
                          <span>Translate</span>
                        </button>

                        {/* View Mode Toggle */}
                        <button
                          type="button"
                          className="btn-tool"
                          onClick={() => toggleViewMode(chap.id)}
                          title="Switch between original extracted text and cleaned narration text"
                        >
                          <svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
                            <path d="M1 12s4-8 11-8 11 8 11 8-4 8-11 8-11-8-11-8z" />
                            <circle cx="12" cy="12" r="3" />
                          </svg>
                          <span>{currentMode === 'original' ? 'Show Cleaned Text' : 'Show Original Text'}</span>
                        </button>
                      </div>
                    </div>

                    <div className="chapter-card-body">
                      {isWorking && (
                        <div className="chapter-working-bar" role="status" aria-live="polite">
                          <LoadingSpinner size="sm" showLabel={false} />
                          <span>Processing AI request...</span>
                        </div>
                      )}
                      <div className="chapter-text-content">
                        {displayText || 'No text extracted for this chapter.'}
                      </div>
                    </div>
                  </article>
                );
              })}
            </div>
          )}
        </section>
      </div>

      {/* Voice Selection & Audiobook Launch Modal */}
      <Modal
        isOpen={voiceModalOpen}
        onClose={() => setVoiceModalOpen(false)}
        title="Generate Full Audiobook"
        footer={
          <div className="modal-footer-actions">
            <Button variant="secondary" onClick={() => setVoiceModalOpen(false)}>
              Cancel
            </Button>
            <Button variant="primary" onClick={handleStartAudiobookGeneration}>
              Start Generation (Chapter 1 Priority)
            </Button>
          </div>
        }
      >
        <div>
          <p className="modal-lead">
            Generate high-fidelity audio for all <strong>{totalCount}</strong> chapters using{' '}
            <strong>Microsoft Azure AI Speech</strong>. The first chapter is synthesized first so you can begin listening immediately.
          </p>

          <label htmlFor="audiobook-voice-select" className="modal-field-label">
            Select Narration Voice ({doc.source_language?.toUpperCase()}):
          </label>
          <select
            id="audiobook-voice-select"
            value={selectedVoice}
            onChange={(e) => setSelectedVoice(e.target.value)}
            className="form-select"
          >
            {availableVoices.length > 0 ? (
              availableVoices.map((v) => (
                <option key={v.name} value={v.name}>
                  {v.label} ({v.gender})
                </option>
              ))
            ) : (
              <option value="en-US-JennyNeural">Jenny (en-US Neural Default)</option>
            )}
          </select>

          <div className="modal-info-box">
            <p><strong>Narration Engine:</strong> Microsoft Azure AI Speech (Primary) with Google Gemini / gTTS fallback.</p>
            <p><strong>Format:</strong> Studio-quality MP3 (24kHz 160kbps mono) compatible with all modern browsers.</p>
          </div>
        </div>
      </Modal>

      {/* Chapter Summary Modal */}
      <Modal
        isOpen={summaryModal.open}
        onClose={() => setSummaryModal({ open: false, title: '', content: '' })}
        title={summaryModal.title}
      >
        <div className="modal-summary-body">
          {summaryModal.content}
        </div>
      </Modal>

      {/* Translation Modal */}
      <Modal
        isOpen={translateModal.open}
        onClose={() => setTranslateModal({ open: false, chapter: null, targetLang: 'ta' })}
        title={`Translate Chapter #${translateModal.chapter?.chapter_number}`}
        footer={
          <div className="modal-footer-actions">
            <Button
              variant="secondary"
              onClick={() => setTranslateModal({ open: false, chapter: null, targetLang: 'ta' })}
              disabled={actionLoading}
            >
              Cancel
            </Button>
            <Button
              variant="primary"
              onClick={handleExecuteTranslate}
              loading={actionLoading}
              disabled={actionLoading}
            >
              Translate Chapter
            </Button>
          </div>
        }
      >
        <div>
          <label htmlFor="translate-target-select" className="modal-field-label">
            Select Target Language:
          </label>
          <select
            id="translate-target-select"
            value={translateModal.targetLang}
            onChange={(e) =>
              setTranslateModal((prev) => ({ ...prev, targetLang: e.target.value }))
            }
            className="form-select"
          >
            <option value="en">English (English)</option>
            <option value="ta">Tamil (தமிழ்)</option>
            <option value="si">Sinhala (සිංහල)</option>
          </select>
          <p className="modal-helper-note">
            Translation is powered by Google Gemini AI with high preservation of linguistic nuance and natural audiobook phrasing.
          </p>
        </div>
      </Modal>
    </div>
  );
}

export default DocumentDetailScreen;
