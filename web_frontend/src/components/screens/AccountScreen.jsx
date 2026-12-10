import { useState } from 'react';
import Button from '../common/Button/Button';
import Modal from '../common/Modal/Modal';
import Alert from '../common/Alert/Alert';
import { getBaseUrl } from '../../api/apiClient';
import useTheme from '../../context/useTheme';
import './Screens.css';

const THEME_MODES = [
  {
    id: 'light',
    title: 'Light Mode',
    description: 'Clean white pages with Dark Navy Blue primary accents.',
  },
  {
    id: 'dark',
    title: 'Dark Mode',
    description: 'Deep Dark Navy surfaces designed for comfortable low-light reading.',
  },
  {
    id: 'system',
    title: 'System Default',
    description: 'Automatically matches your operating system theme preference.',
  },
];

function ThemeModeIcon({ mode }) {
  if (mode === 'light') {
    return (
      <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
        <circle cx="12" cy="12" r="4" />
        <path d="M12 2v2M12 20v2M4.93 4.93l1.41 1.41M17.66 17.66l1.41 1.41M2 12h2M20 12h2M6.34 17.66l-1.41 1.41M19.07 4.93l-1.41 1.41" />
      </svg>
    );
  }
  if (mode === 'dark') {
    return (
      <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
        <path d="M21 12.79A9 9 0 1 1 11.21 3 7 7 0 0 0 21 12.79z" />
      </svg>
    );
  }
  return (
    <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
      <rect x="2" y="3" width="20" height="14" rx="2" />
      <line x1="8" y1="21" x2="16" y2="21" />
      <line x1="12" y1="17" x2="12" y2="21" />
    </svg>
  );
}

/**
 * Page to Voice - Account & Settings Screen Component
 *
 * @param {Object} props
 * @param {Object|null} props.user - Active authenticated user object
 * @param {Function} props.onLogout - Logout handler callback
 * @param {Function} props.onNavigateToLogin - Navigation callback
 * @param {Function} props.onNavigateToRegister - Navigation callback
 * @param {boolean} props.isLoading - Action loading state
 */
export function AccountScreen({
  user,
  onLogout,
  onNavigateToLogin,
  onNavigateToRegister,
  isLoading = false,
}) {
  const [isLogoutModalOpen, setIsLogoutModalOpen] = useState(false);
  const { theme, themePreference, setTheme } = useTheme();
  const backendBaseUrl = getBaseUrl() || 'http://localhost:8000';

  const handleConfirmLogout = async () => {
    setIsLogoutModalOpen(false);
    await onLogout();
  };

  if (!user) {
    return (
      <div className="screen-container">
        <div className="account-page-wrap">
          <div className="account-card account-guest-card">
            <Alert type="warning" title="No Active Session">
              You are not currently signed in. Please sign in or create an account to view your account details.
            </Alert>
            <div className="account-guest-actions">
              <Button variant="primary" onClick={onNavigateToLogin}>
                Sign In
              </Button>
              <Button variant="outline" onClick={onNavigateToRegister}>
                Create Account
              </Button>
            </div>
          </div>
        </div>
      </div>
    );
  }

  const userInitials = (user.username || user.name || user.email || 'U')
    .slice(0, 2)
    .toUpperCase();

  const isPreview = Boolean(user.isLocalPreview);

  return (
    <div className="screen-container">
      <div className="account-page-wrap">
        <header className="account-page-header">
          <span className="detail-eyebrow">Profile &amp; Preferences</span>
          <h1 className="account-page-title">Account &amp; Settings</h1>
          <p className="account-page-subtitle">
            View your active account details, choose your appearance theme, and manage your session.
          </p>
        </header>

        {isPreview && (
          <Alert type="warning" title="Local Development Preview">
            This session is a local development simulation (VITE_ENABLE_AUTH_PREVIEW=true).
          </Alert>
        )}

        {/* Account Overview Card */}
        <section className="account-card" aria-label="Account Overview">
          <div className="account-header">
            <div className="account-user-info">
              <div className="account-avatar" aria-hidden="true">
                {userInitials}
              </div>
              <div className="account-user-meta">
                <h2 className="account-display-name">
                  {user.username || user.name || 'Account User'}
                </h2>
                <p className="account-display-email">{user.email}</p>
              </div>
            </div>

            <div className="account-badge-cluster">
              <span className="account-role-pill">
                {user.role || 'user'}
              </span>
              <span className={`account-status-badge ${isPreview ? 'account-status-badge-preview' : ''}`}>
                <span className="status-indicator" aria-hidden="true" />
                <span>{isPreview ? 'Preview Mode' : (user.status || 'Active')}</span>
              </span>
            </div>
          </div>

          <div className="account-details-list">
            <div className="detail-item">
              <span className="detail-label">Account Identifier</span>
              <span className="detail-value">
                {user.id !== null && user.id !== undefined ? `#${user.id}` : 'None'}
              </span>
            </div>
            <div className="detail-item">
              <span className="detail-label">Username</span>
              <span className="detail-value">{user.username || user.name || 'N/A'}</span>
            </div>
            <div className="detail-item">
              <span className="detail-label">Email Address</span>
              <span className="detail-value">{user.email || 'N/A'}</span>
            </div>
            <div className="detail-item">
              <span className="detail-label">Account Role</span>
              <span className="detail-value detail-value-capitalize">
                {user.role || 'user'}
              </span>
            </div>
            <div className="detail-item">
              <span className="detail-label">Session Type</span>
              <span className="detail-value">
                {isPreview ? 'Local Simulation' : 'Authenticated JWT Session'}
              </span>
            </div>
            <div className="detail-item">
              <span className="detail-label">Backend Service</span>
              <span className="detail-value">{backendBaseUrl}</span>
            </div>
            {user.createdAt && (
              <div className="detail-item">
                <span className="detail-label">Member Since</span>
                <span className="detail-value">
                  {new Date(user.createdAt).toLocaleDateString()}
                </span>
              </div>
            )}
          </div>

          <div className="contract-note-box">
            <div className="contract-note-title">
              <svg
                width="16"
                height="16"
                fill="none"
                stroke="currentColor"
                strokeWidth="2"
                viewBox="0 0 24 24"
                aria-hidden="true"
              >
                <path d="M22 11.08V12a10 10 0 1 1-5.93-9.14" />
                <polyline points="22 4 12 14.01 9 11.01" />
              </svg>
              <span>Backend Integration Status</span>
            </div>
            <p className="contract-note-text">
              {`Connected to Page to Voice FastAPI service at ${backendBaseUrl}. Authenticated via JWT Bearer token.`}
            </p>
          </div>
        </section>

        {/* Appearance Settings Card */}
        <section className="account-card" aria-label="Appearance Settings">
          <div className="settings-section-header">
            <div>
              <h2 className="settings-section-title">Appearance</h2>
              <p className="settings-section-subtitle">
                Choose your preferred display theme. Syncs automatically with the navigation bar switcher.
              </p>
            </div>
            <span className="theme-active-pill">
              Active: {theme === 'dark' ? 'Dark' : 'Light'}
            </span>
          </div>

          <div className="theme-cards-grid" role="radiogroup" aria-label="Theme preference">
            {THEME_MODES.map((option) => {
              const isSelected = themePreference === option.id;
              return (
                <button
                  key={option.id}
                  type="button"
                  role="radio"
                  aria-checked={isSelected}
                  className={`theme-choice-card ${isSelected ? 'selected' : ''}`}
                  onClick={() => setTheme(option.id)}
                >
                  <div className="theme-choice-top">
                    <span className={`theme-swatch theme-swatch-${option.id}`} aria-hidden="true">
                      <span className="theme-swatch-bar" />
                    </span>
                    <span className="theme-choice-check" aria-hidden="true">
                      {isSelected && (
                        <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.5" strokeLinecap="round" strokeLinejoin="round">
                          <polyline points="20 6 9 17 4 12" />
                        </svg>
                      )}
                    </span>
                  </div>

                  <div className="theme-choice-body">
                    <div className="theme-choice-title-row">
                      <ThemeModeIcon mode={option.id} />
                      <span className="theme-choice-title">{option.title}</span>
                    </div>
                    <p className="theme-choice-desc">{option.description}</p>
                  </div>
                </button>
              );
            })}
          </div>
        </section>

        {/* Session Actions Card */}
        <section className="account-card account-session-card" aria-label="Session Actions">
          <div className="account-session-info">
            <h2 className="settings-section-title">Session Management</h2>
            <p className="settings-section-subtitle">
              Sign out of your Page to Voice account on this browser. You can sign back in anytime.
            </p>
          </div>
          <Button
            variant="danger"
            onClick={() => setIsLogoutModalOpen(true)}
            disabled={isLoading}
            className="account-logout-btn"
          >
            <span className="btn-content-inline">
              <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
                <path d="M9 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h4" />
                <polyline points="16 17 21 12 16 7" />
                <line x1="21" y1="12" x2="9" y2="12" />
              </svg>
              <span>Sign Out</span>
            </span>
          </Button>
        </section>
      </div>

      {/* Logout Confirmation Modal */}
      <Modal
        isOpen={isLogoutModalOpen}
        onClose={() => setIsLogoutModalOpen(false)}
        title="Confirm Sign Out"
        footer={
          <div className="modal-footer-actions">
            <Button
              variant="secondary"
              onClick={() => setIsLogoutModalOpen(false)}
            >
              Cancel
            </Button>
            <Button
              variant="danger"
              onClick={handleConfirmLogout}
              loading={isLoading}
            >
              Sign Out
            </Button>
          </div>
        }
      >
        <p className="modal-lead">
          Are you sure you want to sign out of your Page to Voice account? You will need to sign back in to access your library and profile.
        </p>
      </Modal>
    </div>
  );
}

export default AccountScreen;
