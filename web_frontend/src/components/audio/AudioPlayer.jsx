import { useState, useRef, useEffect } from 'react';
import { resolveMediaUrl } from '../../api/documentService';
import './AudioPlayer.css';

/**
 * Global audio player component for listening to generated chapter audio.
 *
 * @param {Object} props
 * @param {Object} props.audio - { title, audio_url, chapter_number, text, duration_seconds, documentTitle, isStreaming }
 * @param {Function} props.onClose - Callback to close player
 * @param {Function} [props.onNextTrack] - Callback for next chapter
 * @param {Function} [props.onPrevTrack] - Callback for previous chapter
 * @param {boolean} [props.hasNext=false]
 * @param {boolean} [props.hasPrev=false]
 */
export function AudioPlayer({ audio, onClose, onNextTrack, onPrevTrack, hasNext = false, hasPrev = false }) {
  const audioRef = useRef(null);
  const [isPlaying, setIsPlaying] = useState(false);
  const [currentTime, setCurrentTime] = useState(0);
  const fallbackDuration = Number.isFinite(audio?.duration_seconds) ? audio.duration_seconds : 0;
  const [duration, setDuration] = useState(fallbackDuration);
  const [isTextOpen, setIsTextOpen] = useState(false);
  const [playbackRate, setPlaybackRate] = useState(1);
  const [errorMsg, setErrorMsg] = useState(null);
  const resolvedAudioUrl = resolveMediaUrl(audio?.audio_url);
  const fallbackDurationRef = useRef(fallbackDuration);

  useEffect(() => {
    fallbackDurationRef.current = fallbackDuration;
  }, [fallbackDuration]);

  useEffect(() => {
    if (audioRef.current && resolvedAudioUrl) {
      setCurrentTime(0);
      setDuration(fallbackDurationRef.current);
      setErrorMsg(null);
      audioRef.current.load();
      audioRef.current
        .play()
        .then(() => setIsPlaying(true))
        .catch(() => setIsPlaying(false));
    }
  }, [resolvedAudioUrl]);

  const handleEnded = () => {
    setIsPlaying(false);
    if (onNextTrack && hasNext) {
      onNextTrack();
    }
  };

  const togglePlay = () => {
    if (!audioRef.current) return;
    if (isPlaying) {
      audioRef.current.pause();
      setIsPlaying(false);
    } else {
      audioRef.current
        .play()
        .then(() => setIsPlaying(true))
        .catch(() => {
          setErrorMsg('Failed to play audio. Please check network connectivity.');
          setIsPlaying(false);
        });
    }
  };

  const handleTimeUpdate = () => {
    if (audioRef.current) {
      setCurrentTime(audioRef.current.currentTime);
    }
  };

  const handleLoadedMetadata = () => {
    if (audioRef.current) {
      const metaDuration = audioRef.current.duration;
      if (Number.isFinite(metaDuration) && metaDuration > 0) {
        setDuration(metaDuration);
      } else {
        setDuration(fallbackDurationRef.current);
      }
    }
  };

  const handleSeek = (e) => {
    const targetTime = parseFloat(e.target.value);
    setCurrentTime(targetTime);
    if (audioRef.current) {
      audioRef.current.currentTime = targetTime;
    }
  };

  const handleRateChange = () => {
    const nextRate = playbackRate === 1 ? 1.25 : playbackRate === 1.25 ? 1.5 : playbackRate === 1.5 ? 2 : 1;
    setPlaybackRate(nextRate);
    if (audioRef.current) {
      audioRef.current.playbackRate = nextRate;
    }
  };

  const formatTime = (secs) => {
    if (!secs || !Number.isFinite(secs) || secs < 0) return '00:00';
    const m = Math.floor(secs / 60);
    const s = Math.floor(secs % 60);
    return `${m.toString().padStart(2, '0')}:${s.toString().padStart(2, '0')}`;
  };

  if (!audio || !resolvedAudioUrl) return null;

  const trackTitle = audio.title || `Chapter ${audio.chapter_number}`;
  const validDuration = Number.isFinite(duration) && duration > 0 ? duration : 0;
  const maxSliderValue = validDuration > 0 ? validDuration : Math.max(100, currentTime);
  const progressPercent = validDuration > 0
    ? Math.min(100, Math.max(0, (currentTime / validDuration) * 100))
    : 0;

  return (
    <div className="audio-player-bar" role="region" aria-label="Audiobook Player">
      <audio
        ref={audioRef}
        src={resolvedAudioUrl}
        onTimeUpdate={handleTimeUpdate}
        onLoadedMetadata={handleLoadedMetadata}
        onDurationChange={handleLoadedMetadata}
        onEnded={handleEnded}
        onError={() => setErrorMsg('Error loading audio stream.')}
      />

      <div className="audio-player-inner">
        {isTextOpen && audio.text && (
          <div className="audio-text-drawer" role="region" aria-label="Chapter narration text">
            <div className="audio-text-drawer-header">
              <div className="audio-drawer-title-group">
                <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" aria-hidden="true">
                  <path d="M4 19.5A2.5 2.5 0 0 1 6.5 17H20" />
                  <path d="M6.5 2H20v20H6.5A2.5 2.5 0 0 1 4 19.5v-15A2.5 2.5 0 0 1 6.5 2z" />
                </svg>
                <span>Narration Script &bull; {trackTitle}</span>
              </div>
              <span className="audio-word-count">
                Word Count: {audio.text.split(/\s+/).filter(Boolean).length}
              </span>
            </div>
            <div className="audio-text-drawer-body">{audio.text}</div>
          </div>
        )}

        <div className="audio-player-top">
          {/* Track Metadata */}
          <div className="audio-track-info">
            <div className={`audio-track-icon ${isPlaying ? 'playing' : ''}`} aria-hidden="true">
              <svg width="19" height="19" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round">
                <path d="M9 18V5l12-2v13" />
                <circle cx="6" cy="18" r="3" />
                <circle cx="18" cy="16" r="3" />
              </svg>
            </div>
            <div className="audio-track-text">
              <div className="audio-track-eyebrow">
                {audio.chapter_number ? <span>Chapter {audio.chapter_number}</span> : null}
                {audio.isStreaming && <span className="audio-stream-badge">Live Stream</span>}
                {isPlaying && <span className="audio-playing-badge">Playing</span>}
              </div>
              <h4 title={trackTitle}>{trackTitle}</h4>
              <p title={audio.documentTitle || 'Audiobook Playback'}>
                {audio.documentTitle || 'Audiobook Playback'}
              </p>
            </div>
          </div>

          {/* Transport Controls */}
          <div className="audio-transport-controls">
            <button
              type="button"
              className="skip-track-btn"
              onClick={onPrevTrack}
              disabled={!hasPrev}
              aria-label="Previous Chapter"
              title="Previous Chapter"
            >
              <svg width="14" height="14" viewBox="0 0 24 24" fill="currentColor" aria-hidden="true">
                <path d="M6 6h2v12H6zm3.5 6l8.5 6V6z" />
              </svg>
            </button>

            <button
              type="button"
              className="play-pause-btn"
              onClick={togglePlay}
              aria-label={isPlaying ? 'Pause audio' : 'Play audio'}
              aria-pressed={isPlaying}
              title={isPlaying ? 'Pause' : 'Play'}
            >
              {isPlaying ? (
                <svg width="18" height="18" viewBox="0 0 24 24" fill="currentColor" aria-hidden="true">
                  <rect x="6" y="4" width="4" height="16" rx="1" />
                  <rect x="14" y="4" width="4" height="16" rx="1" />
                </svg>
              ) : (
                <svg width="18" height="18" viewBox="0 0 24 24" fill="currentColor" aria-hidden="true">
                  <path d="M5 3l14 9-14 9V3z" />
                </svg>
              )}
            </button>

            <button
              type="button"
              className="skip-track-btn"
              onClick={onNextTrack}
              disabled={!hasNext}
              aria-label="Next Chapter"
              title="Next Chapter"
            >
              <svg width="14" height="14" viewBox="0 0 24 24" fill="currentColor" aria-hidden="true">
                <path d="M6 18l8.5-6L6 6v12zM16 6v12h2V6h-2z" />
              </svg>
            </button>
          </div>

          {/* Progress Timeline */}
          <div className="audio-timeline-wrap">
            <span className="audio-time" aria-label="Current playback time">
              {formatTime(currentTime)}
            </span>
            <input
              type="range"
              min="0"
              max={maxSliderValue}
              step="0.1"
              value={currentTime}
              onChange={handleSeek}
              className="audio-progress-slider"
              style={{ '--seek-progress': `${progressPercent}%` }}
              aria-label="Seek track position"
              aria-valuetext={`${formatTime(currentTime)} of ${formatTime(validDuration)}`}
            />
            <span className="audio-time audio-time-total" aria-label="Total duration">
              {formatTime(validDuration)}
            </span>
          </div>

          {/* Speed, Reading Drawer & Close Actions */}
          <div className="audio-actions-extra">
            <button
              type="button"
              className="player-action-btn player-speed-btn"
              onClick={handleRateChange}
              title="Change playback speed"
              aria-label={`Playback speed ${playbackRate}x`}
            >
              {playbackRate}x
            </button>

            {audio.text && (
              <button
                type="button"
                className={`player-action-btn ${isTextOpen ? 'active' : ''}`}
                onClick={() => setIsTextOpen((prev) => !prev)}
                aria-expanded={isTextOpen}
                aria-label={isTextOpen ? 'Hide narration text' : 'View narration text'}
                title={isTextOpen ? 'Hide Text' : 'View Text'}
              >
                <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" aria-hidden="true">
                  <path d="M4 19.5A2.5 2.5 0 0 1 6.5 17H20" />
                  <path d="M6.5 2H20v20H6.5A2.5 2.5 0 0 1 4 19.5v-15A2.5 2.5 0 0 1 6.5 2z" />
                </svg>
                <span className="player-action-label">{isTextOpen ? 'Hide Text' : 'View Text'}</span>
              </button>
            )}

            <button
              type="button"
              className="close-player-btn"
              onClick={onClose}
              aria-label="Close audio player"
              title="Close audio player"
            >
              <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.2" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
                <line x1="18" y1="6" x2="6" y2="18" />
                <line x1="6" y1="6" x2="18" y2="18" />
              </svg>
            </button>
          </div>
        </div>

        {errorMsg && (
          <div className="audio-player-error" role="alert">
            {errorMsg}
          </div>
        )}
      </div>
    </div>
  );
}

export default AudioPlayer;
