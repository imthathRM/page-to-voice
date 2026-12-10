import useTheme from '../../context/useTheme';
import './Navbar.css';

const THEME_OPTIONS = [
  { id: 'light', label: 'Light', title: 'Light theme' },
  { id: 'dark', label: 'Dark', title: 'Dark theme' },
  { id: 'system', label: 'Auto', title: 'Follow system theme' },
];

function ThemeIcon({ mode }) {
  if (mode === 'light') {
    return (
      <svg className="theme-icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
        <circle cx="12" cy="12" r="4" />
        <path d="M12 2v2M12 20v2M4.93 4.93l1.41 1.41M17.66 17.66l1.41 1.41M2 12h2M20 12h2M6.34 17.66l-1.41 1.41M19.07 4.93l-1.41 1.41" />
      </svg>
    );
  }
  if (mode === 'dark') {
    return (
      <svg className="theme-icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
        <path d="M21 12.79A9 9 0 1 1 11.21 3 7 7 0 0 0 21 12.79z" />
      </svg>
    );
  }
  return (
    <svg className="theme-icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
      <rect x="2" y="3" width="20" height="14" rx="2" />
      <line x1="8" y1="21" x2="16" y2="21" />
      <line x1="12" y1="17" x2="12" y2="21" />
    </svg>
  );
}

/**
 * Page to Voice - Navigation Header Component
 *
 * @param {Object} props
 * @param {string} props.activeScreen
 * @param {Function} props.onNavigate
 * @param {Object|null} props.user
 */
export function Navbar({ activeScreen, onNavigate, user }) {
  const { themePreference, setTheme } = useTheme();
  const homeScreen = user ? 'dashboard' : 'login';

  return (
    <header className="navbar">
      <div className="navbar-inner">
        <button
          type="button"
          className="nav-brand"
          onClick={() => onNavigate(homeScreen)}
          aria-label="Page to Voice Home"
        >
          <span className="brand-mark" aria-hidden="true">
            <svg
              className="brand-icon"
              viewBox="0 0 24 24"
              fill="none"
              stroke="currentColor"
              strokeWidth="2.2"
              strokeLinecap="round"
              strokeLinejoin="round"
            >
              <path d="M12 3v18M17 6v12M7 8v8M21 10v4M3 10v4" />
            </svg>
          </span>
          <span className="brand-text">Page to Voice</span>
        </button>

        <div className="navbar-right">
          <nav className="navbar-nav" aria-label="Main Navigation">
            <ul className="nav-items">
              {!user ? (
                <>
                  <li>
                    <button
                      type="button"
                      className={`nav-link ${activeScreen === 'login' ? 'active' : ''}`}
                      onClick={() => onNavigate('login')}
                      aria-current={activeScreen === 'login' ? 'page' : undefined}
                    >
                      Sign In
                    </button>
                  </li>
                  <li>
                    <button
                      type="button"
                      className={`nav-link ${activeScreen === 'register' ? 'active' : ''}`}
                      onClick={() => onNavigate('register')}
                      aria-current={activeScreen === 'register' ? 'page' : undefined}
                    >
                      Create Account
                    </button>
                  </li>
                </>
              ) : (
                <>
                  <li>
                    <button
                      type="button"
                      className={`nav-link ${activeScreen === 'dashboard' ? 'active' : ''}`}
                      onClick={() => onNavigate('dashboard')}
                      aria-current={activeScreen === 'dashboard' ? 'page' : undefined}
                    >
                      Dashboard
                    </button>
                  </li>
                  <li>
                    <button
                      type="button"
                      className={`nav-link ${activeScreen === 'upload' ? 'active' : ''}`}
                      onClick={() => onNavigate('upload')}
                      aria-current={activeScreen === 'upload' ? 'page' : undefined}
                    >
                      Upload
                    </button>
                  </li>
                  <li>
                    <button
                      type="button"
                      className={`nav-link ${activeScreen === 'account' ? 'active' : ''}`}
                      onClick={() => onNavigate('account')}
                      aria-current={activeScreen === 'account' ? 'page' : undefined}
                    >
                      Account
                    </button>
                  </li>
                  <li>
                    <button
                      type="button"
                      className="nav-user-pill"
                      onClick={() => onNavigate('account')}
                      aria-label={`Account profile for ${user.name || user.username || user.email}`}
                    >
                      <span className="user-status-dot" aria-hidden="true" />
                      <span className="nav-user-name">{user.name || user.username || user.email}</span>
                    </button>
                  </li>
                </>
              )}
            </ul>
          </nav>

          <div className="theme-switcher" role="group" aria-label="Color theme">
            {THEME_OPTIONS.map((option) => {
              const isSelected = themePreference === option.id;
              return (
                <button
                  key={option.id}
                  type="button"
                  className={`theme-option-btn ${isSelected ? 'active' : ''}`}
                  onClick={() => setTheme(option.id)}
                  aria-pressed={isSelected}
                  aria-label={option.title}
                  title={option.title}
                >
                  <ThemeIcon mode={option.id} />
                  <span className="theme-option-label">{option.label}</span>
                </button>
              );
            })}
          </div>
        </div>
      </div>
    </header>
  );
}

export default Navbar;
