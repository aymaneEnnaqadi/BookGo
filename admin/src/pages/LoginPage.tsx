import { useState, type FormEvent } from 'react';
import { Navigate, useLocation, useNavigate } from 'react-router';

import { login } from '../api/admin';
import logo from '../assets/bookgo-logo.svg';
import { startSession, useSession } from '../session/session';
import { Icon } from '../ui/Icon';
import { ErrorText, actionErrorText } from '../ui/ListStates';
import { SubmitButton } from '../ui/SubmitButton';

const NOT_ADMIN = "Ce compte n'a pas accès à l'administration.";

/** Login, kept for the ADMIN role: a member or a driver is refused without opening a session. */
export function LoginPage() {
  const session = useSession();
  const navigate = useNavigate();
  const location = useLocation();
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [showPassword, setShowPassword] = useState(false);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const from = (location.state as { from?: string } | null)?.from ?? '/utilisateurs';
  if (session) return <Navigate to={from} replace />;

  async function submit(event: FormEvent) {
    event.preventDefault();
    if (busy) return;
    if (!email.trim() || !password) {
      setError('Saisissez votre email et votre mot de passe.');
      return;
    }
    setBusy(true);
    setError(null);
    try {
      const auth = await login(email.trim(), password);
      if (!auth.user.roles.includes('ADMIN')) {
        setError(NOT_ADMIN);
        setBusy(false);
        return;
      }
      startSession({
        token: auth.accessToken,
        expiresAt: Date.now() + auth.expiresInSeconds * 1000,
        fullName: auth.user.fullName,
        email: auth.user.email,
      });
      navigate(from, { replace: true });
    } catch (caught) {
      setError(actionErrorText(caught));
      setBusy(false);
    }
  }

  return (
    <div className="screen">
      <div className="login">
        <form onSubmit={submit} noValidate aria-describedby={error ? 'login-error' : undefined}>
          <img className="logo" src={logo} alt="BookGo" />
          <div className="tight">
            <h1 className="headline">Administration</h1>
            <p className="supporting">Réservé à l'équipe BookGo.</p>
          </div>
          <div className="field">
            <label htmlFor="email">Email</label>
            <div className="input">
              <input
                id="email"
                type="email"
                autoComplete="username"
                value={email}
                onChange={(event) => setEmail(event.target.value)}
                autoFocus
              />
            </div>
          </div>
          <div className="field">
            <label htmlFor="password">Mot de passe</label>
            <div className="input">
              <input
                id="password"
                type={showPassword ? 'text' : 'password'}
                autoComplete="current-password"
                value={password}
                onChange={(event) => setPassword(event.target.value)}
              />
              <button
                type="button"
                className="iconbtn"
                aria-label={showPassword ? 'Masquer le mot de passe' : 'Afficher le mot de passe'}
                onClick={() => setShowPassword((shown) => !shown)}
              >
                <Icon name={showPassword ? 'visibility_rounded' : 'visibility_off_rounded'} />
              </button>
            </div>
          </div>
          {error ? <ErrorText id="login-error">{error}</ErrorText> : null}
          <SubmitButton className="btn btn-primary" busy={busy} busyLabel="Connexion">
            Se connecter
          </SubmitButton>
        </form>
      </div>
    </div>
  );
}
