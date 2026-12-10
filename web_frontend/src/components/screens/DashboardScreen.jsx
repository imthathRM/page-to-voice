import { useState, useEffect } from 'react';
import Button from '../common/Button/Button';
import LoadingSpinner from '../common/LoadingSpinner/LoadingSpinner';
import Alert from '../common/Alert/Alert';
import documentService from '../../api/documentService';
import './Screens.css';

export function DashboardScreen({ user, onNavigate }) {
  const [documents, setDocuments] = useState([]);
  const [isLoading, setIsLoading] = useState(true);
  const [errorMsg, setErrorMsg] = useState(null);

  const fetchDocuments = async () => {
    setIsLoading(true);
    setErrorMsg(null);
    try {
      const data = await documentService.getDocuments();
      setDocuments(data);
    } catch (err) {
      setErrorMsg(err.message || 'Failed to load documents.');
    } finally {
      setIsLoading(false);
    }
  };

  useEffect(() => {
    let isMounted = true;
    documentService
      .getDocuments()
      .then((data) => {
        if (isMounted) setDocuments(data);
      })
      .catch((err) => {
        if (isMounted) setErrorMsg(err.message || 'Failed to load documents.');
      })
      .finally(() => {
        if (isMounted) setIsLoading(false);
      });
    return () => {
      isMounted = false;
    };
  }, []);

  const totalChapters = documents.reduce((acc, d) => acc + (d.chapter_count || 0), 0);
  const completedDocs = documents.filter((d) => d.status === 'completed').length;

  return (
    <div className="screen-container">
      <div className="dashboard-wrap">
        {/* Hero Banner */}
        <section className="dashboard-hero" aria-label="Welcome Banner">
          <div className="dashboard-hero-content">
            <span className="dashboard-eyebrow">Audiobook Library</span>
            <h1>Welcome back, {user?.name || user?.username || 'Reader'}!</h1>
            <p>
              Upload documents, books, or scripts in English, Tamil, or Sinhala to extract chapters and generate narrated audiobooks.
            </p>
          </div>
          <Button
            variant="primary"
            size="lg"
            onClick={() => onNavigate('upload')}
            className="dashboard-hero-cta"
          >
            <span className="btn-content-inline">
              <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.2" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
                <line x1="12" y1="5" x2="12" y2="19" />
                <line x1="5" y1="12" x2="19" y2="12" />
              </svg>
              <span>Upload Document</span>
            </span>
          </Button>
        </section>

        {/* Stats Row */}
        <section className="stats-grid" aria-label="Library Summary">
          <div className="stat-card">
            <div className="stat-icon" aria-hidden="true">
              <svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round">
                <path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z" />
                <polyline points="14 2 14 8 20 8" />
              </svg>
            </div>
            <div>
              <div className="stat-value">{documents.length}</div>
              <div className="stat-label">Total Documents</div>
            </div>
          </div>

          <div className="stat-card">
            <div className="stat-icon stat-icon-success" aria-hidden="true">
              <svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round">
                <path d="M4 19.5A2.5 2.5 0 0 1 6.5 17H20" />
                <path d="M6.5 2H20v20H6.5A2.5 2.5 0 0 1 4 19.5v-15A2.5 2.5 0 0 1 6.5 2z" />
              </svg>
            </div>
            <div>
              <div className="stat-value">{totalChapters}</div>
              <div className="stat-label">Extracted Chapters</div>
            </div>
          </div>

          <div className="stat-card">
            <div className="stat-icon stat-icon-info" aria-hidden="true">
              <svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round">
                <path d="M9 18V5l12-2v13" />
                <circle cx="6" cy="18" r="3" />
                <circle cx="18" cy="16" r="3" />
              </svg>
            </div>
            <div>
              <div className="stat-value">{completedDocs}</div>
              <div className="stat-label">Ready for Audio</div>
            </div>
          </div>
        </section>

        {/* Documents Section */}
        <section className="library-section" aria-label="Your Documents">
          <div className="section-header">
            <div className="section-title-group">
              <h2 className="section-title">Your Documents</h2>
              <span className="section-count-badge" aria-label={`${documents.length} documents`}>
                {documents.length}
              </span>
            </div>
            <Button variant="outline" size="sm" onClick={fetchDocuments} disabled={isLoading}>
              <span className="btn-content-inline">
                <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
                  <polyline points="23 4 23 10 17 10" />
                  <path d="M20.49 15a9 9 0 1 1-2.12-9.36L23 10" />
                </svg>
                <span>Refresh</span>
              </span>
            </Button>
          </div>

          {errorMsg && (
            <Alert type="error" title="Error" onClose={() => setErrorMsg(null)}>
              {errorMsg}
            </Alert>
          )}

          {isLoading ? (
            <div className="dashboard-loading-box">
              <LoadingSpinner size="lg" label="Loading your library..." />
            </div>
          ) : documents.length === 0 ? (
            <div className="empty-state-card">
              <div className="empty-state-icon" aria-hidden="true">
                <svg width="28" height="28" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round">
                  <path d="M4 19.5A2.5 2.5 0 0 1 6.5 17H20" />
                  <path d="M6.5 2H20v20H6.5A2.5 2.5 0 0 1 4 19.5v-15A2.5 2.5 0 0 1 6.5 2z" />
                </svg>
              </div>
              <h3 className="empty-state-title">No documents uploaded yet</h3>
              <p className="empty-state-description">
                Upload your first PDF, Word document, or text file to extract chapters and listen to narrated audio.
              </p>
              <Button variant="primary" onClick={() => onNavigate('upload')}>
                Upload a Document
              </Button>
            </div>
          ) : (
            <div className="docs-grid">
              {documents.map((doc) => (
                <article key={doc.id} className="doc-card">
                  <div>
                    <div className="doc-card-header">
                      <div className="doc-badge-group">
                        <span className="file-type-pill">{doc.file_type}</span>
                        <span className={`status-badge ${doc.status}`}>
                          {doc.status}
                        </span>
                      </div>
                      <span className="doc-lang-pill">
                        {doc.source_language?.toUpperCase() || 'EN'}
                      </span>
                    </div>

                    <div className="doc-card-body">
                      <h3 className="doc-card-title" title={doc.title}>
                        {doc.title}
                      </h3>
                      <div className="doc-meta-info">
                        <span className="doc-meta-item">
                          <svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" aria-hidden="true">
                            <line x1="8" y1="6" x2="21" y2="6" />
                            <line x1="8" y1="12" x2="21" y2="12" />
                            <line x1="8" y1="18" x2="21" y2="18" />
                            <line x1="3" y1="6" x2="3.01" y2="6" />
                            <line x1="3" y1="12" x2="3.01" y2="12" />
                            <line x1="3" y1="18" x2="3.01" y2="18" />
                          </svg>
                          <span>{doc.chapter_count || 0} chapters</span>
                        </span>
                        <span className="doc-meta-item">
                          <svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" aria-hidden="true">
                            <rect x="3" y="4" width="18" height="18" rx="2" ry="2" />
                            <line x1="16" y1="2" x2="16" y2="6" />
                            <line x1="8" y1="2" x2="8" y2="6" />
                            <line x1="3" y1="10" x2="21" y2="10" />
                          </svg>
                          <span>{new Date(doc.created_at).toLocaleDateString()}</span>
                        </span>
                      </div>
                    </div>
                  </div>

                  <div className="doc-card-actions">
                    <Button
                      variant="primary"
                      size="sm"
                      fullWidth
                      onClick={() => onNavigate('document-detail', { documentId: doc.id })}
                    >
                      {doc.status === 'completed' ? 'Open & Listen' : 'Process Chapters'}
                    </Button>
                  </div>
                </article>
              ))}
            </div>
          )}
        </section>
      </div>
    </div>
  );
}

export default DashboardScreen;
