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
                <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.2" strokeLinecap="round" strokeLinejoin="round">
                  <path d="M4 19.5A2.5 2.5 0 0 1 6.5 17H20" />
                  <path d="M6.5 2H20v20H6.5A2.5 2.5 0 0 1 4 19.5v-15A2.5 2.5 0 0 1 6.5 2z" />
                </svg>
              </span>
              <span className="auth-brand-name">Page to Voice</span>
            </div>
          </div>

          <div className="auth-brand-center">
            <h2 className="auth-brand-headline">
              Turn your documents into audiobooks.
            </h2>
            <p className="auth-brand-copy">
              Upload PDFs, Word docs, EPUBs, and more to generate full narrations or concise AI chapter summaries with synchronized reading.
            </p>
            <div className="auth-brand-pill">
              <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" aria-hidden="true">
                <path d="M12 3l1.912 5.813a2 2 0 0 0 1.275 1.275L21 12l-5.813 1.912a2 2 0 0 0-1.275 1.275L12 21l-1.912-5.813a2 2 0 0 0-1.275-1.275L3 12l5.813-1.912a2 2 0 0 0 1.275-1.275L12 3z" />
              </svg>
              <span>Natural, low-fatigue voice synthesis ready</span>
            </div>
          </div>

          <div className="auth-brand-footer">
            Page to Voice Audio Studio &bull; Synchronized Neural Speech
          </div>
        </aside>

        <section className="auth-form-panel">
          <div className="auth-form-card">
            <div className="auth-card-header">
              <div className="auth-mobile-brand">
                <span className="auth-mobile-brand-mark" aria-hidden="true">
                  <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.2" strokeLinecap="round" strokeLinejoin="round">
                    <path d="M4 19.5A2.5 2.5 0 0 1 6.5 17H20" />
                    <path d="M6.5 2H20v20H6.5A2.5 2.5 0 0 1 4 19.5v-15A2.5 2.5 0 0 1 6.5 2z" />
                  </svg>
                </span>
                <span className="auth-mobile-brand-text">Page to Voice</span>
              </div>

              <h1 className="auth-card-title">Welcome Back</h1>
              <p className="auth-card-subtitle">
                Sign in to access your audiobooks.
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
                {isLoading ? 'Signing In...' : 'Sign In \u2192'}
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
                Create Account
              </button>
            </div>
          </div>
        </section>
      </div>
    </div>
  );
}

export default LoginScreen;
