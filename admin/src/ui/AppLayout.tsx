import { NavLink, Navigate, Outlet, useLocation } from 'react-router';
import useSWR from 'swr';

import { keys } from '../api/admin';
import type { AdminIncident, Page } from '../api/types';
import logo from '../assets/bookgo-logo.svg';
import { signOut } from '../session/signOut';
import { useSession } from '../session/session';
import { Icon, type IconName } from './Icon';

const LINKS: { to: string; icon: IconName; label: string }[] = [
  { to: '/utilisateurs', icon: 'group_rounded', label: 'Utilisateurs' },
  { to: '/livreurs', icon: 'two_wheeler_rounded', label: 'Livreurs' },
  { to: '/supervision', icon: 'fact_check_rounded', label: 'Supervision' },
  { to: '/tarification', icon: 'sell_rounded', label: 'Tarification' },
  { to: '/signalements', icon: 'flag_rounded', label: 'Signalements' },
];

/** The menu on the left and the page on the right. Only a session opens it; the login checked ADMIN. */
export function AppLayout() {
  const session = useSession();
  const location = useLocation();
  if (!session) return <Navigate to="/connexion" replace state={{ from: location.pathname + location.search }} />;

  return (
    <div className="screen">
      <aside className="side">
        <img className="logo" src={logo} alt="BookGo" />
        <nav className="nav" aria-label="Administration">
          {LINKS.map((link) => (
            <NavLink key={link.to} to={link.to}>
              <Icon name={link.icon} />
              <span className="grow">{link.label}</span>
              {link.to === '/signalements' ? <OpenIncidents /> : null}
            </NavLink>
          ))}
        </nav>
        <div className="me">
          <span className="label">{session.fullName}</span>
          <span className="supporting">{session.email}</span>
          <div className="nav">
            <button type="button" onClick={signOut}>
              <Icon name="logout_rounded" />
              <span className="grow">Se déconnecter</span>
            </button>
          </div>
        </div>
      </aside>
      <main className="page">
        <Outlet />
      </main>
    </div>
  );
}

/** The number of open reports, beside « Signalements »; nothing while it loads or when there is none. */
function OpenIncidents() {
  const { data } = useSWR<Page<AdminIncident>>(keys.openIncidents());
  const total = data?.totalElements ?? 0;
  if (total === 0) return null;
  return (
    <span className="count" aria-label={`${total} ${total > 1 ? 'ouverts' : 'ouvert'}`}>
      {total}
    </span>
  );
}
