import { useState, useRef } from 'react';
import Button from '../common/Button/Button';
import Alert from '../common/Alert/Alert';
import documentService from '../../api/documentService';
import './Screens.css';

const MAX_SIZE_BYTES = 50 * 1024 * 1024; // 50 MB
const ALLOWED_EXTENSIONS = [
  '.pdf',
  '.docx',
  '.doc',
  '.txt',
  '.rtf',
  '.epub',
  '.mobi',
  '.odt',
  '.pptx',
  '.ppt',
];
const ACCEPT_ATTRIBUTE = ALLOWED_EXTENSIONS.join(',');

export function UploadScreen({ onNavigate, onUploadSuccess }) {
  const fileInputRef = useRef(null);
  const [dragActive, setDragActive] = useState(false);
  const [selectedFile, setSelectedFile] = useState(null);
  const [isUploading, setIsUploading] = useState(false);
  const [uploadProgress, setUploadProgress] = useState(0);
  const [errorMsg, setErrorMsg] = useState(null);
  const [successDoc, setSuccessDoc] = useState(null);

  const validateFile = (file) => {
    if (!file) return false;
    const dotIdx = file.name.lastIndexOf('.');
    const ext = dotIdx > 0 ? file.name.slice(dotIdx).toLowerCase() : '';
    if (!ALLOWED_EXTENSIONS.includes(ext)) {
      setErrorMsg(
        `Unsupported file type (${ext || 'unknown'}). Allowed formats: PDF, DOCX, DOC, TXT, RTF, EPUB, MOBI, ODT, PPTX, PPT.`
      );
      return false;
    }
    if (file.size === 0) {
      setErrorMsg('Selected file is empty (0 bytes). Please choose a valid document.');
      return false;
    }
    if (file.size > MAX_SIZE_BYTES) {
      setErrorMsg('File exceeds 50 MB limit.');
      return false;
    }
    setErrorMsg(null);
    return true;
  };

  const handleFileChange = (e) => {
    const file = e.target.files?.[0];
    if (file && validateFile(file)) {
      setSelectedFile(file);
      setSuccessDoc(null);
    }
  };

  const handleDrag = (e) => {
    e.preventDefault();
    e.stopPropagation();
    if (isUploading) return;
    if (e.type === 'dragenter' || e.type === 'dragover') {
      setDragActive(true);
    } else if (e.type === 'dragleave') {
      setDragActive(false);
    }
  };

  const handleDrop = (e) => {
    e.preventDefault();
    e.stopPropagation();
    setDragActive(false);
    if (isUploading) return;
    const file = e.dataTransfer.files?.[0];
    if (file && validateFile(file)) {
      setSelectedFile(file);
      setSuccessDoc(null);
    }
  };

  const handleDropzoneClick = () => {
    if (!isUploading) {
      fileInputRef.current?.click();
    }
  };

  const handleDropzoneKeyDown = (e) => {
    if ((e.key === 'Enter' || e.key === ' ') && !isUploading) {
      e.preventDefault();
      fileInputRef.current?.click();
    }
  };

  const formatFileSize = (bytes) => {
    if (!bytes) return '0 B';
    const k = 1024;
    const sizes = ['B', 'KB', 'MB', 'GB'];
    const i = Math.floor(Math.log(bytes) / Math.log(k));
    return parseFloat((bytes / Math.pow(k, i)).toFixed(2)) + ' ' + sizes[i];
  };

  const handleUpload = async () => {
    if (!selectedFile) return;
    setIsUploading(true);
    setUploadProgress(0);
    setErrorMsg(null);

    try {
      const result = await documentService.uploadDocument(selectedFile, (percent) => {
        setUploadProgress(percent);
      });
      setSuccessDoc(result);
      setSelectedFile(null);
      if (onUploadSuccess) {
        onUploadSuccess(result);
      }
    } catch (err) {
      setErrorMsg(err.message || 'Failed to upload document.');
    } finally {
      setIsUploading(false);
    }
  };

  return (
    <div className="screen-container">
      <div className="upload-page-wrap">
        <div className="upload-topbar">
          <Button
            variant="outline"
            size="sm"
            onClick={() => onNavigate('dashboard')}
            disabled={isUploading}
          >
            <span className="btn-content-inline">
              <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
                <line x1="19" y1="12" x2="5" y2="12" />
                <polyline points="12 19 5 12 12 5" />
              </svg>
              <span>Back to Dashboard</span>
            </span>
          </Button>
        </div>

        <section className="upload-card" aria-label="Upload Document">
          <div className="auth-card-header auth-card-header-centered">
            <h1 className="auth-card-title">Upload Document</h1>
            <p className="auth-card-subtitle">
              Upload a PDF (digital, scanned, mixed, or image-based), Word, Text, RTF, Ebook, ODT, or Presentation file to extract chapters and generate narrated audiobooks.
            </p>
          </div>

          {errorMsg && (
            <Alert type="error" title="Upload Failed" onClose={() => setErrorMsg(null)}>
              {errorMsg}
            </Alert>
          )}

          {successDoc && (
            <Alert type="success" title="Upload Complete">
              <strong>{successDoc.title}</strong> has been uploaded successfully.
              <div className="upload-success-actions">
                <Button
                  variant="primary"
                  size="sm"
                  onClick={() => onNavigate('document-detail', { documentId: successDoc.id })}
                >
                  Open &amp; Process Chapters
                </Button>
                <Button
                  variant="outline"
                  size="sm"
                  onClick={() => onNavigate('dashboard')}
                >
                  View in Dashboard
                </Button>
              </div>
            </Alert>
          )}

          {/* Hidden native input */}
          <input
            ref={fileInputRef}
            type="file"
            accept={ACCEPT_ATTRIBUTE}
            className="upload-hidden-input"
            onChange={handleFileChange}
            disabled={isUploading}
          />

          {/* Drag and Drop Zone */}
          <div
            className={`dropzone ${dragActive ? 'drag-active' : ''} ${isUploading ? 'dropzone-disabled' : ''}`}
            onDragEnter={handleDrag}
            onDragLeave={handleDrag}
            onDragOver={handleDrag}
            onDrop={handleDrop}
            onClick={handleDropzoneClick}
            onKeyDown={handleDropzoneKeyDown}
            role="button"
            tabIndex={isUploading ? -1 : 0}
            aria-label="Choose or drag and drop a supported document to upload"
            aria-disabled={isUploading}
          >
            <div className="dropzone-icon" aria-hidden="true">
              <svg width="26" height="26" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round">
                <path d="M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4" />
                <polyline points="17 8 12 3 7 8" />
                <line x1="12" y1="3" x2="12" y2="15" />
              </svg>
            </div>
            <div>
              <p className="dropzone-title">
                Click to browse or drag and drop your document
              </p>
              <p className="dropzone-subtitle">
                Maximum file size: 50 MB
              </p>
            </div>
            <div className="format-pills">
              <span className="format-pill">PDF (Digital / Scanned / Mixed / Image)</span>
              <span className="format-pill">Word (.docx / .doc)</span>
              <span className="format-pill">Text &amp; RTF (.txt / .rtf)</span>
              <span className="format-pill">Ebooks (.epub / .mobi)</span>
              <span className="format-pill">OpenDocument (.odt)</span>
              <span className="format-pill">Presentations (.pptx / .ppt)</span>
            </div>
          </div>

          {/* Selected file preview */}
          {selectedFile && (
            <div className="selected-file-box">
              <div className="selected-file-details">
                <div className="selected-file-icon" aria-hidden="true">
                  <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round">
                    <path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z" />
                    <polyline points="14 2 14 8 20 8" />
                  </svg>
                </div>
                <div className="selected-file-text">
                  <div className="file-name">{selectedFile.name}</div>
                  <div className="file-size">{formatFileSize(selectedFile.size)}</div>
                </div>
              </div>
              <button
                type="button"
                className="remove-file-btn"
                onClick={() => setSelectedFile(null)}
                disabled={isUploading}
                aria-label="Remove selected file"
                title="Remove file"
              >
                &times;
              </button>
            </div>
          )}

          {/* Progress bar */}
          {isUploading && (
            <div className="progress-container" role="status" aria-live="polite">
              <div className="progress-bar-bg">
                <div className="progress-bar-fill" style={{ width: `${uploadProgress}%` }} />
              </div>
              <div className="progress-label">
                <span>Uploading to server...</span>
                <span>{uploadProgress}%</span>
              </div>
            </div>
          )}

          {/* Action buttons */}
          <div className="upload-actions">
            <Button variant="secondary" onClick={() => onNavigate('dashboard')} disabled={isUploading}>
              Cancel
            </Button>
            <Button
              variant="primary"
              onClick={handleUpload}
              loading={isUploading}
              disabled={!selectedFile || isUploading}
            >
              {isUploading ? `Uploading (${uploadProgress}%)` : 'Upload File'}
            </Button>
          </div>
        </section>
      </div>
    </div>
  );
}

export default UploadScreen;
