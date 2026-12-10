import { useState, useEffect, useMemo } from 'react';
import Button from '../common/Button/Button';
import LoadingSpinner from '../common/LoadingSpinner/LoadingSpinner';
import Alert from '../common/Alert/Alert';
import documentService from '../../api/documentService';
import './Screens.css';

export function DashboardScreen({ user, onNavigate, searchQuery = '', viewMode = 'home' }) {
  const [documents, setDocuments] = useState([]);
  const [isLoading, setIsLoading] = useState(true);
  const [errorMsg, setErrorMsg] = useState(null);
  const [statusFilter, setStatusFilter] = useState('all');
  const [localFilter, setLocalFilter] = useState('');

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
  const pendingDocs = documents.filter((d) => d.status !== 'completed').length;

  const activeQuery = (localFilter || searchQuery || '').trim().toLowerCase();

  const filteredDocuments = useMemo(() => {
    return documents.filter((doc) => {
      if (statusFilter === 'completed' && doc.status !== 'completed') return false;
      if (statusFilter === 'pending' && doc.status === 'completed') return false;
      if (!activeQuery) return true;
      const titleMatch = (doc.title || '').toLowerCase().includes(activeQuery);
      const typeMatch = (doc.file_type || '').toLowerCase().includes(activeQuery);
      const langMatch = (doc.source_language || '').toLowerCase().includes(activeQuery);
      return titleMatch || typeMatch || langMatch;
    });
  }, [documents, statusFilter, activeQuery]);

  const featuredDoc = useMemo(() => {
    return documents.find((d) => d.status === 'completed') || documents[0] || null;
  }, [documents]);

  const recentDocs = filteredDocuments.slice(0, 5);
  const displayName = user?.name || user?.username || 'Reader';

  const renderStatusPill = (statusVal) => {
    const labelMap = {
      completed: 'Completed',
      processing: 'Processing',
      failed: 'Failed',
      pending: 'Pending',
      uploaded: 'Uploaded',
    };
    return (
      <span className={`status-badge ${statusVal || 'pending'}`}>
        {labelMap[statusVal] || statusVal || 'Pending'}
      </span>
    );
  };

  return (
    <div className="screen-container">
      <div className="dashboard-wrap">
        {errorMsg && (
          <Alert type="error" title="Error" onClose={() => setErrorMsg(null)}>
            {errorMsg}
          </Alert>
        )}

        {viewMode !== 'library' && (
          <>
            {/* Top Grid: Hero Banner + KPIs & Tip */}
            <section className="studio-home-top-grid" aria-label="Studio Overview">
              <div className="dashboard-hero">
                <div className="dashboard-hero-content">
                  <span className="dashboard-eyebrow">Hello, {displayName}!</span>
                  <h1>Import New Document</h1>
                  <p>
                    Upload PDF, Word, Text, RTF, EPUB, MOBI, ODT, or Presentation files to synthesize natural speech and AI chapter summaries.
                  </p>
                </div>
                <div className="dashboard-hero-footer">
                  <button
                    type="button"
                    onClick={() => onNavigate('upload')}
                    className="dashboard-hero-pill-cta"
                  >
                    <span>Choose File to Import</span>
                    <span aria-hidden="true">&rarr;</span>
                  </button>
                  <span className="dashboard-hero-formats-note">
                    Supports 13 document types up to 50 MB
                  </span>
                </div>
              </div>

              <div className="studio-kpi-stack">
                <div className="studio-kpi-pair">
                  <div className="stat-card">
                    <div className="stat-card-top">
                      <span className="stat-label-upper">LIBRARY</span>
                      <span className="stat-icon" aria-hidden="true">
                        <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round">
                          <path d="M4 19.5A2.5 2.5 0 0 1 6.5 17H20" />
                          <path d="M6.5 2H20v20H6.5A2.5 2.5 0 0 1 4 19.5v-15A2.5 2.5 0 0 1 6.5 2z" />
                        </svg>
                      </span>
                    </div>
                    <div className="stat-value">{documents.length}</div>
                    <div className="stat-sublabel">{totalChapters} extracted chapters</div>
                  </div>

                  <div className="stat-card">
                    <div className="stat-card-top">
                      <span className="stat-label-upper">READY</span>
                      <span className="stat-icon stat-icon-info" aria-hidden="true">
                        <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round">
                          <polygon points="11 5 6 9 2 9 2 15 6 15 11 19 11 5" />
                          <path d="M15.54 8.46a5 5 0 0 1 0 7.07" />
                        </svg>
                      </span>
                    </div>
                    <div className="stat-value">{completedDocs}</div>
                    <div className="stat-sublabel">Processed audiobooks</div>
                  </div>
                </div>

                <div className="studio-tip-banner" role="note">
                  <span className="studio-tip-icon" aria-hidden="true">
                    <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round">
                      <circle cx="12" cy="12" r="10" />
                      <line x1="12" y1="16" x2="12" y2="12" />
                      <line x1="12" y1="8" x2="12.01" y2="8" />
                    </svg>
                  </span>
                  <p>
                    <strong>Tip:</strong> Open any document to detect chapters, clean narration with AI, translate across English, Tamil &amp; Sinhala, or stream audio.
                  </p>
                </div>
              </div>
            </section>

            {/* Bottom Grid: Featured / Continue Listening + Recent Audiobooks */}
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
                  Upload your first PDF, Word document, EPUB, ODT, RTF, or presentation to extract chapters and listen to narrated audio.
                </p>
                <Button variant="primary" onClick={() => onNavigate('upload')}>
                  Import Your First Document
                </Button>
              </div>
            ) : (
              <section className="studio-home-bottom-grid" aria-label="Listening and Recent Documents">
                {/* Continue Listening / Featured Card */}
                {featuredDoc && (
                  <div className="studio-card">
                    <div className="studio-card-header">
                      <div className="studio-card-title-row">
                        <h2 className="studio-card-title">Continue Listening</h2>
                        <span className="studio-pill-soft">
                          {featuredDoc.status === 'completed' ? 'Ready' : 'Pending'}
                        </span>
                      </div>
                      <button
                        type="button"
                        className="studio-link-btn"
                        onClick={() => onNavigate('dashboard', { view: 'library' })}
                      >
                        View All
                      </button>
                    </div>

                    <div className="featured-book-row">
                      <div className="featured-book-cover" aria-hidden="true">
                        <span className="featured-cover-ext">{featuredDoc.file_type?.toUpperCase()}</span>
                        <svg width="26" height="26" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.8">
                          <path d="M4 19.5A2.5 2.5 0 0 1 6.5 17H20" />
                          <path d="M6.5 2H20v20H6.5A2.5 2.5 0 0 1 4 19.5v-15A2.5 2.5 0 0 1 6.5 2z" />
                        </svg>
                      </div>
                      <div className="featured-book-meta">
                        <span className="featured-book-badge">
                          {featuredDoc.source_language?.toUpperCase() || 'EN'} &bull; {featuredDoc.chapter_count || 0} chapters
                        </span>
                        <h3 className="featured-book-title" title={featuredDoc.title}>
                          {featuredDoc.title}
                        </h3>
                        <p className="featured-book-sub">
                          Uploaded {new Date(featuredDoc.created_at).toLocaleDateString()}
                        </p>
                      </div>
                    </div>

                    <div className="featured-book-actions">
                      <button
                        type="button"
                        className="studio-link-btn"
                        onClick={() => onNavigate('document-detail', { documentId: featuredDoc.id })}
                      >
                        View Chapters
                      </button>
                      <Button
                        variant="primary"
                        size="sm"
                        onClick={() => onNavigate('document-detail', { documentId: featuredDoc.id })}
                      >
                        {featuredDoc.status === 'completed' ? '\u25B6 Open & Listen' : 'Process Chapters'}
                      </Button>
                    </div>
                  </div>
                )}

                {/* Recent Audiobooks Table Card */}
                <div className="studio-card">
                  <div className="studio-card-header">
                    <h2 className="studio-card-title">Recent Audiobooks</h2>
                    <Button variant="outline" size="sm" onClick={fetchDocuments} disabled={isLoading}>
                      Refresh
                    </Button>
                  </div>

                  {recentDocs.length === 0 ? (
                    <p className="studio-empty-filter">No documents match your search.</p>
                  ) : (
                    <div className="studio-table-wrap">
                      <table className="studio-table">
                        <thead>
                          <tr>
                            <th>Document</th>
                            <th>Format</th>
                            <th>Status</th>
                            <th className="text-right">Action</th>
                          </tr>
                        </thead>
                        <tbody>
                          {recentDocs.map((doc) => (
                            <tr key={doc.id}>
                              <td>
                                <div className="table-doc-cell">
                                  <span className="table-doc-thumb" aria-hidden="true">
                                    {(doc.file_type || 'DOC').slice(0, 4).toUpperCase()}
                                  </span>
                                  <div className="table-doc-info">
                                    <div className="table-doc-title" title={doc.title}>{doc.title}</div>
                                    <div className="table-doc-sub">
                                      {doc.chapter_count || 0} chapters &bull; {doc.source_language?.toUpperCase() || 'EN'}
                                    </div>
                                  </div>
                                </div>
                              </td>
                              <td>
                                <span className="file-type-pill">{doc.file_type}</span>
                              </td>
                              <td>{renderStatusPill(doc.status)}</td>
                              <td className="text-right">
                                <button
                                  type="button"
                                  className="table-circle-action-btn"
                                  onClick={() => onNavigate('document-detail', { documentId: doc.id })}
                                  title={doc.status === 'completed' ? 'Open & Listen' : 'Process Chapters'}
                                  aria-label={`Open ${doc.title}`}
                                >
                                  &#9654;
                                </button>
                              </td>
                            </tr>
                          ))}
                        </tbody>
                      </table>
                    </div>
                  )}
                </div>
              </section>
            )}
          </>
        )}

        {/* Books Library View (Full Table matching Figma Books Library) */}
        {viewMode === 'library' && (
          <section className="studio-card" aria-label="All Your Audiobooks">
            <div className="library-header-row">
              <div>
                <h1 className="library-page-title">All Your Audiobooks</h1>
                <p className="library-page-subtitle">
                  Filter by status, format, or search your uploaded documents.
                </p>
              </div>
              <div className="library-filter-pills" role="group" aria-label="Filter documents by status">
                <button
                  type="button"
                  className={`library-filter-pill ${statusFilter === 'all' ? 'active' : ''}`}
                  onClick={() => setStatusFilter('all')}
                >
                  All Books ({documents.length})
                </button>
                <button
                  type="button"
                  className={`library-filter-pill ${statusFilter === 'completed' ? 'active' : ''}`}
                  onClick={() => setStatusFilter('completed')}
                >
                  Completed ({completedDocs})
                </button>
                <button
                  type="button"
                  className={`library-filter-pill ${statusFilter === 'pending' ? 'active' : ''}`}
                  onClick={() => setStatusFilter('pending')}
                >
                  Pending ({pendingDocs})
                </button>
              </div>
            </div>

            <div className="library-toolbar-row">
              <div className="library-search-box">
                <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" aria-hidden="true">
                  <circle cx="11" cy="11" r="8" />
                  <line x1="21" y1="21" x2="16.65" y2="16.65" />
                </svg>
                <input
                  type="search"
                  placeholder="Filter library by title, format, or language..."
                  value={localFilter}
                  onChange={(e) => setLocalFilter(e.target.value)}
                  aria-label="Filter library"
                />
              </div>
              <Button variant="outline" size="sm" onClick={fetchDocuments} disabled={isLoading}>
                Refresh
              </Button>
            </div>

            {isLoading ? (
              <div className="dashboard-loading-box">
                <LoadingSpinner size="lg" label="Loading your library..." />
              </div>
            ) : filteredDocuments.length === 0 ? (
              <div className="empty-state-card">
                <h3 className="empty-state-title">
                  {documents.length === 0 ? 'No documents uploaded yet' : 'No matching documents'}
                </h3>
                <p className="empty-state-description">
                  {documents.length === 0
                    ? 'Upload your first document to extract chapters and listen to narrated audio.'
                    : 'Try clearing your filter or search query.'}
                </p>
                {documents.length === 0 && (
                  <Button variant="primary" onClick={() => onNavigate('upload')}>
                    Import Document
                  </Button>
                )}
              </div>
            ) : (
              <div className="studio-table-wrap">
                <table className="studio-table">
                  <thead>
                    <tr>
                      <th>Audiobook &amp; Metadata</th>
                      <th>Format</th>
                      <th>Chapters</th>
                      <th>Status</th>
                      <th className="text-right">Actions</th>
                    </tr>
                  </thead>
                  <tbody>
                    {filteredDocuments.map((doc) => (
                      <tr key={doc.id}>
                        <td>
                          <div className="table-doc-cell">
                            <span className="table-doc-thumb" aria-hidden="true">
                              {(doc.file_type || 'DOC').slice(0, 4).toUpperCase()}
                            </span>
                            <div className="table-doc-info">
                              <div className="table-doc-title" title={doc.title}>{doc.title}</div>
                              <div className="table-doc-sub">
                                Uploaded {new Date(doc.created_at).toLocaleDateString()} &bull; {doc.source_language?.toUpperCase() || 'EN'}
                              </div>
                            </div>
                          </div>
                        </td>
                        <td>
                          <span className="file-type-pill">{doc.file_type}</span>
                        </td>
                        <td>
                          <span className="table-chapters-count">{doc.chapter_count || 0} Chapters</span>
                        </td>
                        <td>{renderStatusPill(doc.status)}</td>
                        <td className="text-right">
                          <Button
                            variant={doc.status === 'completed' ? 'primary' : 'secondary'}
                            size="sm"
                            onClick={() => onNavigate('document-detail', { documentId: doc.id })}
                          >
                            {doc.status === 'completed' ? 'Open & Listen' : 'Process'}
                          </Button>
                        </td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>
            )}
          </section>
        )}
      </div>
    </div>
  );
}

export default DashboardScreen;
