import { useState } from 'react';
import TextInput from '../common/Input/TextInput';
import PasswordInput from '../common/Input/PasswordInput';
import Button from '../common/Button/Button';
import Alert from '../common/Alert/Alert';
import './Screens.css';

/**
 * Page to Voice - Registration Screen Component
 *
 * Integrated with FastAPI /auth/register endpoint:
 * requires username, email, and strong password.
 *
 * @param {Object} props
 * @param {Function} props.onRegister - Async handler to submit registration
 * @param {Function} props.onNavigateToLogin - Navigation callback
 * @param {boolean} props.isLoading - Loading state from auth controller
 * @param {string|null} props.authError - Global auth error message
 * @param {Function} props.onClearError - Clear error callback
 */
export function RegisterScreen({
  onRegister,
  onNavigateToLogin,
  isLoading = false,
  authError = null,
  onClearError,
}) {
  const [formData, setFormData] = useState({
    username: '',
    email: '',
    password: '',
    confirmPassword: '',
  });

  const [fieldErrors, setFieldErrors] = useState({});

  const validate = () => {
    const errors = {};
    const usernameTrimmed = formData.username.trim();
    const emailTrimmed = formData.email.trim();
    const pwd = formData.password;

    if (!usernameTrimmed) {
      errors.username = 'Username is required.';
    } else if (usernameTrimmed.length < 3 || usernameTrimmed.length > 50) {
      errors.username = 'Username must be between 3 and 50 characters.';
    } else if (!/^[a-zA-Z0-9_-]+$/.test(usernameTrimmed)) {
      errors.username = 'Username can only contain letters, numbers, underscores, and hyphens.';
    }

    if (!emailTrimmed) {
      errors.email = 'Email address is required.';
    } else if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(emailTrimmed)) {
      errors.email = 'Please enter a valid email address.';
    }

    if (!pwd) {
      errors.password = 'Password is required.';
    } else if (pwd.length < 8) {
      errors.password = 'Password must be at least 8 characters long.';
    } else if (!/\d/.test(pwd)) {
      errors.password = 'Password must contain at least one digit.';
    } else if (!/[a-zA-Z]/.test(pwd)) {
      errors.password = 'Password must contain at least one letter.';
    } else if (!/[!@#$%^&*()_+\-=[\]{};':"\\|,.<>/?]/.test(pwd)) {
      errors.password = 'Password must contain at least one special character (!@#$%^&*).';
    } else if (/\s/.test(pwd)) {
      errors.password = 'Password must not contain spaces.';
    }

    if (!formData.confirmPassword) {
      errors.confirmPassword = 'Confirming your password is required.';
    } else if (pwd !== formData.confirmPassword) {
      errors.confirmPassword = 'Passwords do not match.';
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
      await onRegister({
        username: formData.username.trim(),
        email: formData.email.trim(),
        password: formData.password,
      });
    } catch {
      // Errors handled by parent auth state
    }
  };

  const pwd = formData.password;
  const hasMinLen = pwd.length >= 8;
  const hasMatch = Boolean(pwd && formData.confirmPassword && pwd === formData.confirmPassword);
  const hasComplexity = /\d/.test(pwd) && /[a-zA-Z]/.test(pwd) && /[!@#$%^&*()_+\-=[\]{};':"\\|,.<>/?]/.test(pwd);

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
            <div className="auth-brand-tier-pill">FREE STUDIO TIER</div>
            <h2 className="auth-brand-headline">
              Create Your Account
            </h2>
            <p className="auth-brand-copy">
              Start listening to your documents with lifelike neural speech synthesis and smart chapter summaries.
            </p>
          </div>

          <div className="auth-brand-footer">
            Page to Voice Audio Studio &bull; Synchronized Neural Speech
          </div>
        </aside>

        <section className="auth-form-panel">
          <div className="auth-form-card auth-form-card-wide">
            <div className="auth-card-header auth-card-header-split">
              <div>
                <div className="auth-mobile-brand">
                  <span className="auth-mobile-brand-mark" aria-hidden="true">
                    <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.2" strokeLinecap="round" strokeLinejoin="round">
                      <path d="M4 19.5A2.5 2.5 0 0 1 6.5 17H20" />
                      <path d="M6.5 2H20v20H6.5A2.5 2.5 0 0 1 4 19.5v-15A2.5 2.5 0 0 1 6.5 2z" />
                    </svg>
                  </span>
                  <span className="auth-mobile-brand-text">Page to Voice</span>
                </div>

                <h1 className="auth-card-title">Get Started</h1>
                <p className="auth-card-subtitle">
                  Create your personal Page to Voice studio workspace.
                </p>
              </div>
              <button
                type="button"
                className="auth-back-circle-btn"
                onClick={onNavigateToLogin}
                disabled={isLoading}
                aria-label="Back to Sign In"
                title="Back to Sign In"
              >
                &larr;
              </button>
            </div>

            {authError && (
              <Alert
                type="error"
                title="Registration Error"
                onClose={onClearError}
              >
                {authError}
              </Alert>
            )}

            <form onSubmit={handleSubmit} noValidate>
              <div className="auth-register-grid">
                <TextInput
                  id="username"
                  label="Username"
                  placeholder="e.g. alex_reader"
                  value={formData.username}
                  onChange={handleChange}
                  error={fieldErrors.username}
                  required
                  disabled={isLoading}
                  autoComplete="username"
                />

                <TextInput
                  id="email"
                  type="email"
                  label="Email Address"
                  placeholder="name@example.com"
                  value={formData.email}
                  onChange={handleChange}
                  error={fieldErrors.email}
                  required
                  disabled={isLoading}
                  autoComplete="email"
                />

                <PasswordInput
                  id="password"
                  label="Password"
                  placeholder="Create a strong password"
                  value={formData.password}
                  onChange={handleChange}
                  error={fieldErrors.password}
                  required
                  disabled={isLoading}
                  autoComplete="new-password"
                />

                <PasswordInput
                  id="confirmPassword"
                  label="Confirm Password"
                  placeholder="Re-enter your password"
                  value={formData.confirmPassword}
                  onChange={handleChange}
                  error={fieldErrors.confirmPassword}
                  required
                  disabled={isLoading}
                  autoComplete="new-password"
                />
              </div>

              <div className="auth-validation-pills" aria-label="Password requirements">
                <span className={`auth-val-pill ${hasMinLen ? 'met' : ''}`}>&#10003; 8+ characters</span>
                <span className={`auth-val-pill ${hasMatch ? 'met' : ''}`}>&#10003; Matching passwords</span>
                <span className={`auth-val-pill ${hasComplexity ? 'met' : ''}`}>&#10003; 1 letter, number &amp; symbol</span>
              </div>

              <Button
                type="submit"
                variant="primary"
                size="lg"
                fullWidth
                loading={isLoading}
                disabled={isLoading}
                className="auth-submit-btn"
              >
                {isLoading ? 'Creating Account...' : 'Create Account \u2192'}
              </Button>
            </form>

            <div className="auth-card-footer">
              <span>Already have an account? </span>
              <button
                type="button"
                className="auth-link-btn"
                onClick={onNavigateToLogin}
                disabled={isLoading}
              >
                Sign In
              </button>
            </div>
          </div>
        </section>
      </div>
    </div>
  );
}

export default RegisterScreen;
