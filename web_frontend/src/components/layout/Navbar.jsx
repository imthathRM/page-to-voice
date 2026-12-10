import { useState } from 'react';
import './Navbar.css';

function NavIcon({ name }) {
  if (name === 'home') {
    return (
      <svg className="sidebar-nav-icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
        <path d="M3 9l9-7 9 7v11a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z" />
        <polyline points="9 22 9 12 15 12 15 22" />
      </svg>
    );
  }
  if (name === 'books') {
    return (
      <svg className="sidebar-nav-icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
        <path d="M4 19.5A2.5 2.5 0 0 1 6.5 17H20" />
        <path d="M6.5 2H20v20H6.5A2.5 2.5 0 0 1 4 19.5v-15A2.5 2.5 0 0 1 6.5 2z" />
      </svg>
    );
  }
  if (name === 'upload') {
    return (
      <svg className="sidebar-nav-icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
        <path d="M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4" />
        <polyline points="17 8 12 3 7 8" />
        <line x1="12" y1="3" x2="12" y2="15" />
      </svg>
    );
  }
  return (
    <svg className="sidebar-nav-icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
      <circle cx="12" cy="12" r="3" />
      <path d="M19.4 15a1.65 1.65 0 0 0 .33 1.82l.06.06a2 2 0 0 1 0 2.83 2 2 0 0 1-2.83 0l-.06-.06a1.65 1.65 0 0 0-1.82-.33 1.65 1.65 0 0 0-1 1.51V21a2 2 0 0 1-2 2 2 2 0 0 1-2-2v-.09A1.65 1.65 0 0 0 9 19.4a1.65 1.65 0 0 0-1.82.33l-.06.06a2 2 0 0 1-2.83 0 2 2 0 0 1 0-2.83l.06-.06a1.65 1.65 0 0 0 .33-1.82 1.65 1.65 0 0 0-1.51-1H3a2 2 0 0 1-2-2 2 2 0 0 1 2-2h.09A1.65 1.65 0 0 0 4.6 9a1.65 1.65 0 0 0-.33-1.82l-.06-.06a2 2 0 0 1 0-2.83 2 2 0 0 1 2.83 0l.06.06a1.65 1.65 0 0 0 1.82.33H9a1.65 1.65 0 0 0 1-1.51V3a2 2 0 0 1 2-2 2 2 0 0 1 2 2v.09a1.65 1.65 0 0 0 1 1.51 1.65 1.65 0 0 0 1.82-.33l.06-.06a2 2 0 0 1 2.83 0 2 2 0 0 1 0 2.83l-.06.06a1.65 1.65 0 0 0-.33 1.82V9a1.65 1.65 0 0 0 1.51 1H21a2 2 0 0 1 2 2 2 2 0 0 1-2 2h-.09a1.65 1.65 0 0 0-1.51 1z" />
    </svg>
  );
}

const SCREEN_TITLES = {
  dashboard: { title: 'Home', badge: 'Sync Ready' },
  library: { title: 'My Library', badge: 'Audiobooks' },
  upload: { title: 'Import Document', badge: '13 Formats' },
  'document-detail': { title: 'Book Details', badge: 'Audio Studio' },
  account: { title: 'Settings', badge: 'Account' },
};

/**
 * Page to Voice - Figma Audio Studio Sidebar & Top Utility Header
 */
export function Navbar({
  activeScreen,
  navParams = {},
  onNavigate,
  user,
  searchQuery = '',
  onSearchChange,
}) {
  const [mobileMenuOpen, setMobileMenuOpen] = useState(false);

  if (!user) {
    return null;
  }

  const isLibraryTab = activeScreen === 'dashboard' && navParams?.view === 'library';
  const isHomeTab = activeScreen === 'dashboard' && !isLibraryTab;
  const headerKey = isLibraryTab ? 'library' : activeScreen;
  const headerInfo = SCREEN_TITLES[headerKey] || { title: 'Page to Voice', badge: 'Studio' };

  const userInitials = (user.username || user.name || user.email || 'U').slice(0, 2).toUpperCase();
  const displayName = user.username || user.name || user.email;
  const roleLabel = user.role === 'admin' ? 'Administrator' : 'Studio Member';

  const handleNavClick = (screen, params = {}) => {
    setMobileMenuOpen(false);
    onNavigate(screen, params);
  };

  return (
    <>
      {/* Mobile Sidebar Backdrop */}
      {mobileMenuOpen && (
        <div
          className="sidebar-backdrop"
          onClick={() => setMobileMenuOpen(false)}
          aria-hidden="true"
        />
      )}

      {/* Left Fixed Sidebar */}
      <aside className={`studio-sidebar ${mobileMenuOpen ? 'open' : ''}`} aria-label="Primary Navigation">
        <div className="sidebar-brand-row">
          <button
            type="button"
            className="sidebar-brand-btn"
            onClick={() => handleNavClick('dashboard')}
            aria-label="Page to Voice Home"
          >
            <span className="sidebar-brand-mark" aria-hidden="true">
              <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.2" strokeLinecap="round" strokeLinejoin="round">
                <path d="M4 19.5A2.5 2.5 0 0 1 6.5 17H20" />
                <path d="M6.5 2H20v20H6.5A2.5 2.5 0 0 1 4 19.5v-15A2.5 2.5 0 0 1 6.5 2z" />
              </svg>
            </span>
            <span className="sidebar-brand-copy">
              <span className="sidebar-brand-name">Page to Voice</span>
              <span className="sidebar-brand-sub">Audio Studio</span>
            </span>
          </button>
        </div>

        <nav className="sidebar-nav" aria-label="Workspace Sections">
          <ul className="sidebar-nav-list">
            <li>
              <button
                type="button"
                className={`sidebar-nav-item ${isHomeTab ? 'active' : ''}`}
                onClick={() => handleNavClick('dashboard')}
                aria-current={isHomeTab ? 'page' : undefined}
              >
                <NavIcon name="home" />
                <span>Home</span>
              </button>
            </li>
            <li>
              <button
                type="button"
                className={`sidebar-nav-item ${isLibraryTab || activeScreen === 'document-detail' ? 'active' : ''}`}
                onClick={() => handleNavClick('dashboard', { view: 'library' })}
                aria-current={isLibraryTab ? 'page' : undefined}
              >
                <NavIcon name="books" />
                <span>Books</span>
              </button>
            </li>
            <li>
              <button
                type="button"
                className={`sidebar-nav-item ${activeScreen === 'upload' ? 'active' : ''}`}
                onClick={() => handleNavClick('upload')}
                aria-current={activeScreen === 'upload' ? 'page' : undefined}
              >
                <NavIcon name="upload" />
                <span>Import</span>
              </button>
            </li>
            <li>
              <button
                type="button"
                className={`sidebar-nav-item ${activeScreen === 'account' ? 'active' : ''}`}
                onClick={() => handleNavClick('account')}
                aria-current={activeScreen === 'account' ? 'page' : undefined}
              >
                <NavIcon name="settings" />
                <span>Settings</span>
              </button>
            </li>
          </ul>
        </nav>

        <div className="sidebar-footer">
          <button
            type="button"
            className="sidebar-user-card"
            onClick={() => handleNavClick('account')}
            aria-label={`Open settings for ${displayName}`}
          >
            <span className="sidebar-user-avatar" aria-hidden="true">{userInitials}</span>
            <span className="sidebar-user-meta">
              <span className="sidebar-user-name">{displayName}</span>
              <span className="sidebar-user-role">{roleLabel}</span>
            </span>
          </button>
        </div>
      </aside>

      {/* Top Utility Header Bar */}
      <header className="studio-topbar">
        <div className="topbar-left">
          <button
            type="button"
            className="topbar-menu-btn"
            onClick={() => setMobileMenuOpen((prev) => !prev)}
            aria-label="Toggle navigation menu"
            aria-expanded={mobileMenuOpen}
          >
            <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round">
              <line x1="3" y1="6" x2="21" y2="6" />
              <line x1="3" y1="12" x2="21" y2="12" />
              <line x1="3" y1="18" x2="21" y2="18" />
            </svg>
          </button>
          <h2 className="topbar-title">{headerInfo.title}</h2>
          <span className="topbar-status-pill">
            <span className="topbar-status-dot" aria-hidden="true" />
            <span>{headerInfo.badge}</span>
          </span>
        </div>

        <div className="topbar-search-wrap">
          <svg className="topbar-search-icon" width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
            <circle cx="11" cy="11" r="8" />
            <line x1="21" y1="21" x2="16.65" y2="16.65" />
          </svg>
          <input
            type="search"
            className="topbar-search-input"
            placeholder="Search audiobooks, titles, or chapters..."
            value={searchQuery}
            onChange={(e) => onSearchChange?.(e.target.value)}
            aria-label="Search audiobooks, titles, or chapters"
          />
        </div>

        <div className="topbar-actions">
          <button
            type="button"
            className="topbar-import-btn"
            onClick={() => handleNavClick('upload')}
          >
            <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
              <path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z" />
              <polyline points="14 2 14 8 20 8" />
              <line x1="12" y1="18" x2="12" y2="12" />
              <line x1="9" y1="15" x2="15" y2="15" />
            </svg>
            <span>Import Document</span>
          </button>

          <button
            type="button"
            className="topbar-avatar-btn"
            onClick={() => handleNavClick('account')}
            title="Account & Settings"
            aria-label="Account & Settings"
          >
            {userInitials}
          </button>
        </div>
      </header>
    </>
  );
}

export default Navbar;
