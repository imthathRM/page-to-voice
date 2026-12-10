import { useState, useEffect, useCallback } from 'react';
import AuthProvider from './context/AuthProvider';
import ThemeProvider from './context/ThemeProvider';
import useAuth from './context/useAuth';
import Navbar from './components/layout/Navbar';
import LoginScreen from './components/screens/LoginScreen';
import RegisterScreen from './components/screens/RegisterScreen';
import AccountScreen from './components/screens/AccountScreen';
import DashboardScreen from './components/screens/DashboardScreen';
import UploadScreen from './components/screens/UploadScreen';
import DocumentDetailScreen from './components/screens/DocumentDetailScreen';
import AudioPlayer from './components/audio/AudioPlayer';
import Alert from './components/common/Alert/Alert';
import LoadingSpinner from './components/common/LoadingSpinner/LoadingSpinner';
import { getBaseUrl } from './api/apiClient';
import './App.css';

const CURRENT_YEAR = new Date().getFullYear();

function AppContent() {
  const {
    user,
    isLoading,
    isInitializing,
    authError,
    successMessage,
    login,
    register,
    logout,
    clearError,
    clearSuccess,
  } = useAuth();

  const [navScreen, setNavScreen] = useState(null);
  const [navParams, setNavParams] = useState({});
  const [activeAudio, setActiveAudio] = useState(null);
  const [searchQuery, setSearchQuery] = useState('');

  const baseUrl = getBaseUrl() || 'http://localhost:8000';

  useEffect(() => {
    if (typeof window === 'undefined') return undefined;
    const handleUnauthorized = () => setActiveAudio(null);
    window.addEventListener('auth:unauthorized', handleUnauthorized);
    return () => window.removeEventListener('auth:unauthorized', handleUnauthorized);
  }, []);

  // Prevent login flash during initialization and protect authenticated routes on session loss
  const isProtectedScreen =
    navScreen === 'dashboard' || navScreen === 'upload' || navScreen === 'document-detail';
  const activeScreen = isInitializing
    ? null
    : !user && isProtectedScreen
      ? 'login'
      : (navScreen ?? (user ? 'dashboard' : 'login'));

  const handleNavigate = (screen, params = {}) => {
    clearError();
    clearSuccess();
    setNavScreen(screen);
    setNavParams(params);
    if (screen !== 'dashboard' && screen !== 'document-detail') {
      setSearchQuery('');
    }
  };

  const handleLoginSubmit = async (credentials) => {
    await login(credentials);
    setNavScreen('dashboard');
  };

  const handleRegisterSubmit = async (userData) => {
    await register(userData);
    setNavScreen('dashboard');
  };

  const handleLogoutSubmit = async () => {
    await logout();
    setActiveAudio(null);
    setNavScreen('login');
  };

  const handlePlayAudio = (audioData) => {
    setActiveAudio(audioData);
  };

  const handleSyncPlaylist = useCallback((docId, updatedChapters) => {
    if (!docId || !Array.isArray(updatedChapters)) return;
    setActiveAudio((prev) => {
      if (!prev || prev.documentId !== docId) return prev;
      return {
        ...prev,
        playlist: updatedChapters,
      };
    });
  }, []);

  const handleNextTrack = () => {
    if (!activeAudio || !activeAudio.playlist) return;
    const nextIdx = activeAudio.currentIndex + 1;
    if (nextIdx < activeAudio.playlist.length) {
      const nextChap = activeAudio.playlist[nextIdx];
      if (nextChap.audio_file_url) {
        setActiveAudio({
          documentId: activeAudio.documentId,
          title: nextChap.title,
          chapter_number: nextChap.chapter_number,
          audio_url: nextChap.audio_file_url,
          duration_seconds: nextChap.duration_seconds,
          documentTitle: activeAudio.documentTitle,
          text: nextChap.processed_text || nextChap.original_text,
          playlist: activeAudio.playlist,
          currentIndex: nextIdx,
        });
      }
    }
  };

  const handlePrevTrack = () => {
    if (!activeAudio || !activeAudio.playlist) return;
    const prevIdx = activeAudio.currentIndex - 1;
    if (prevIdx >= 0) {
      const prevChap = activeAudio.playlist[prevIdx];
      if (prevChap.audio_file_url) {
        setActiveAudio({
          documentId: activeAudio.documentId,
          title: prevChap.title,
          chapter_number: prevChap.chapter_number,
          audio_url: prevChap.audio_file_url,
          duration_seconds: prevChap.duration_seconds,
          documentTitle: activeAudio.documentTitle,
          text: prevChap.processed_text || prevChap.original_text,
          playlist: activeAudio.playlist,
          currentIndex: prevIdx,
        });
      }
    }
  };

  const hasNextChapter = Boolean(
    activeAudio?.playlist &&
    activeAudio.currentIndex < activeAudio.playlist.length - 1 &&
    activeAudio.playlist[activeAudio.currentIndex + 1]?.audio_file_url
  );

  const hasPrevChapter = Boolean(
    activeAudio?.playlist &&
    activeAudio.currentIndex > 0 &&
    activeAudio.playlist[activeAudio.currentIndex - 1]?.audio_file_url
  );


  const isAuthenticatedShell = Boolean(user) && !isInitializing;

  return (
    <div className={`app-wrapper ${isAuthenticatedShell ? 'app-wrapper-studio' : 'app-wrapper-auth'}`}>
      <Navbar
        activeScreen={activeScreen}
        navParams={navParams}
        onNavigate={handleNavigate}
        user={user}
        searchQuery={searchQuery}
        onSearchChange={setSearchQuery}
      />

      <div className={isAuthenticatedShell ? 'studio-workspace-shell' : 'auth-workspace-shell'}>
        <main className="main-content">
          {isInitializing ? (
            <div className="screen-container">
              <div className="dashboard-loading-box">
                <LoadingSpinner size="lg" label="Restoring session..." />
              </div>
            </div>
          ) : (
            <>
              {successMessage && (
                <div className="notification-container">
                  <Alert
                    type="success"
                    title="Success"
                    onClose={clearSuccess}
                  >
                    {successMessage}
                  </Alert>
                </div>
              )}

              {/* Public Screens */}
              {activeScreen === 'login' && (
                <LoginScreen
                  onLogin={handleLoginSubmit}
                  onNavigateToRegister={() => handleNavigate('register')}
                  isLoading={isLoading}
                  authError={authError}
                  onClearError={clearError}
                />
              )}

              {activeScreen === 'register' && (
                <RegisterScreen
                  onRegister={handleRegisterSubmit}
                  onNavigateToLogin={() => handleNavigate('login')}
                  isLoading={isLoading}
                  authError={authError}
                  onClearError={clearError}
                />
              )}

              {/* Authenticated Screens */}
              {activeScreen === 'dashboard' && (
                <DashboardScreen
                  user={user}
                  onNavigate={handleNavigate}
                  searchQuery={searchQuery}
                  viewMode={navParams.view || 'home'}
                />
              )}

              {activeScreen === 'upload' && (
                <UploadScreen
                  onNavigate={handleNavigate}
                  onUploadSuccess={(doc) => handleNavigate('document-detail', { documentId: doc.id })}
                />
              )}

              {activeScreen === 'document-detail' && (
                <DocumentDetailScreen
                  key={navParams.documentId}
                  documentId={navParams.documentId}
                  onNavigate={handleNavigate}
                  onPlayAudio={handlePlayAudio}
                  onSyncPlaylist={handleSyncPlaylist}
                  searchQuery={searchQuery}
                />
              )}

              {activeScreen === 'account' && (
                <AccountScreen
                  user={user}
                  onLogout={handleLogoutSubmit}
                  onNavigateToLogin={() => handleNavigate('login')}
                  onNavigateToRegister={() => handleNavigate('register')}
                  isLoading={isLoading}
                />
              )}
            </>
          )}
        </main>

        {/* Global Audio Player Bar */}
        {user && activeAudio && (
          <AudioPlayer
            audio={activeAudio}
            onClose={() => setActiveAudio(null)}
            onNextTrack={handleNextTrack}
            onPrevTrack={handlePrevTrack}
            hasNext={hasNextChapter}
            hasPrev={hasPrevChapter}
          />
        )}

        {isAuthenticatedShell && (
          <footer className="app-footer">
            <div>
              <span>&copy; {CURRENT_YEAR} Page to Voice Audio Studio.</span>
            </div>
            <div className="footer-contract-pill">
              Backend: {baseUrl}
            </div>
          </footer>
        )}
      </div>
    </div>
  );
}

export function App() {
  return (
    <ThemeProvider>
      <AuthProvider>
        <AppContent />
      </AuthProvider>
    </ThemeProvider>
  );
}

export default App;
