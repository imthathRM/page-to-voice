import { useState } from 'react';
import TextInput from '../common/Input/TextInput';
import PasswordInput from '../common/Input/PasswordInput';
import Button from '../common/Button/Button';
import Alert from '../common/Alert/Alert';
import './Screens.css';

/**
 * Page to Voice - Login Screen Component
 *
 * Supports login by either Email or Username, integrated with FastAPI /auth/login.
 *
 * @param {Object} props
 * @param {Function} props.onLogin - Async handler to submit login
 * @param {Function} props.onNavigateToRegister - Navigation callback
 * @param {boolean} props.isLoading - Loading state from auth controller
 * @param {string|null} props.authError - Global auth error message
 * @param {Function} props.onClearError - Clear error callback
 */
export function LoginScreen({
  onLogin,
  onNavigateToRegister,
  isLoading = false,
  authError = null,
  onClearError,
}) {
  const [formData, setFormData] = useState({
    identifier: '',
    password: '',
  });

  const [fieldErrors, setFieldErrors] = useState({});

  const validate = () => {
    const errors = {};
    const trimmed = formData.identifier.trim();

    if (!trimmed) {
      errors.identifier = 'Email or username is required.';
    } else if (trimmed.includes('@')) {
      if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(trimmed)) {
        errors.identifier = 'Please enter a valid email address.';
      }
    } else if (trimmed.length < 3) {
      errors.identifier = 'Username must be at least 3 characters.';
    }

    if (!formData.password) {
      errors.password = 'Password is required.';
    } else if (formData.password.length < 4) {
      errors.password = 'Password must be at least 4 characters.';
    }

    setFieldErrors(errors);
    return Object.keys(errors).length === 0;
  };

  const handleChange = (e) => {
    const { id, value } = e.target;
    setFormData((prev) => ({ ...prev, [id]: value }));

    if (fieldErrors[id]) {
      setFieldErrors((prev) => ({ ...prev, [id]: '' }));
    }
    if (authError && onClearError) {
      onClearError();
    }
  };

  const handleSubmit = async (e) => {
    e.preventDefault();
    if (!validate()) return;

    try {
      await onLogin({
        email: formData.identifier.trim(),
        password: formData.password,
      });
    } catch {
      // Errors handled by parent auth state
    }
  };

  return (
    <div className="screen-container screen-container-auth">
      <div className="auth-shell">
        <aside className="auth-brand-panel" aria-label="Page to Voice Overview">
          <div className="auth-brand-top">
            <div className="auth-brand-lockup">
              <span className="auth-brand-icon-box" aria-hidden="true">
                <svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.2" strokeLinecap="round" strokeLinejoin="round">
                  <path d="M12 3v18M17 6v12M7 8v8M21 10v4M3 10v4" />
                </svg>
              </span>
              <span className="auth-brand-name">Page to Voice</span>
            </div>

            <h2 className="auth-brand-headline">
              Turn every document into clear, natural audio.
            </h2>
            <p className="auth-brand-copy">
              Upload books, articles, and study materials to detect chapters, refine narration text, and listen across devices.
            </p>
          </div>

          <ul className="auth-feature-list">
            <li className="auth-feature-item">
              <span className="auth-feature-icon" aria-hidden="true">
                <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2">
                  <path d="M4 19.5A2.5 2.5 0 0 1 6.5 17H20" />
                  <path d="M6.5 2H20v20H6.5A2.5 2.5 0 0 1 4 19.5v-15A2.5 2.5 0 0 1 6.5 2z" />
                </svg>
              </span>
              <span>Structured chapter parsing for PDF, DOCX &amp; TXT</span>
            </li>
            <li className="auth-feature-item">
              <span className="auth-feature-icon" aria-hidden="true">
                <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2">
                  <polygon points="11 5 6 9 2 9 2 15 6 15 11 19 11 5" />
                  <path d="M19.07 4.93a10 10 0 0 1 0 14.14" />
                </svg>
              </span>
              <span>Neural voice narration in English, Tamil &amp; Sinhala</span>
            </li>
            <li className="auth-feature-item">
              <span className="auth-feature-icon" aria-hidden="true">
                <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2">
                  <path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z" />
                  <polyline points="14 2 14 8 20 8" />
                </svg>
              </span>
              <span>AI-assisted summaries, cleaning &amp; translation</span>
            </li>
          </ul>
        </aside>

        <section className="auth-form-panel">
          <div className="auth-card-header">
            <div className="auth-mobile-brand">
              <span className="auth-mobile-brand-mark" aria-hidden="true">
                <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.2" strokeLinecap="round" strokeLinejoin="round">
                  <path d="M12 3v18M17 6v12M7 8v8M21 10v4M3 10v4" />
                </svg>
              </span>
              <span className="auth-mobile-brand-text">Page to Voice</span>
            </div>

            <h1 className="auth-card-title">Welcome back</h1>
            <p className="auth-card-subtitle">
              Sign in with your email or username to access your audiobook library.
            </p>
          </div>

          {authError && (
            <Alert
              type="error"
              title="Authentication Error"
              onClose={onClearError}
            >
              {authError}
            </Alert>
          )}

          <form onSubmit={handleSubmit} noValidate autoComplete="off">
            {/* Hidden inputs to absorb aggressive browser credential autofill */}
            <input
              type="text"
              name="prevent_autofill_username"
              tabIndex={-1}
              aria-hidden="true"
              className="auth-autofill-trap"
              autoComplete="off"
            />
            <input
              type="password"
              name="prevent_autofill_password"
              tabIndex={-1}
              aria-hidden="true"
              className="auth-autofill-trap"
              autoComplete="off"
            />

            <TextInput
              id="identifier"
              name="login_account_identifier"
              type="text"
              label="Email or Username"
              placeholder="Enter your email or username"
              value={formData.identifier}
              onChange={handleChange}
              error={fieldErrors.identifier}
              required
              disabled={isLoading}
              autoComplete="off"
            />

            <PasswordInput
              id="password"
              name="login_account_secret"
              label="Password"
              placeholder="Enter your password"
              value={formData.password}
              onChange={handleChange}
              error={fieldErrors.password}
              required
              disabled={isLoading}
              autoComplete="new-password"
            />

            <Button
              type="submit"
              variant="primary"
              size="lg"
              fullWidth
              loading={isLoading}
              disabled={isLoading}
              className="auth-submit-btn"
            >
              {isLoading ? 'Signing In...' : 'Sign In'}
            </Button>
          </form>

          <div className="auth-card-footer">
            <span>Don&apos;t have an account? </span>
            <button
              type="button"
              className="auth-link-btn"
              onClick={onNavigateToRegister}
              disabled={isLoading}
            >
              Create an account
            </button>
          </div>
        </section>
      </div>
    </div>
  );
}

export default LoginScreen;
