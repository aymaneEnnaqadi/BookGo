import { Navigate, type RouteObject } from 'react-router';
import { SWRConfig, type SWRConfiguration } from 'swr';
import type { ReactNode } from 'react';

import { request } from './api/client';
import { DriversPage } from './pages/DriversPage';
import { IncidentsPage } from './pages/IncidentsPage';
import { LoginPage } from './pages/LoginPage';
import { PricingPage } from './pages/PricingPage';
import { SupervisionPage } from './pages/SupervisionPage';
import { UsersPage } from './pages/UsersPage';
import { AppLayout } from './ui/AppLayout';

export const routes: RouteObject[] = [
  { path: '/connexion', element: <LoginPage /> },
  {
    element: <AppLayout />,
    children: [
      { path: '/utilisateurs', element: <UsersPage /> },
      { path: '/livreurs', element: <DriversPage /> },
      { path: '/supervision', element: <SupervisionPage /> },
      { path: '/tarification', element: <PricingPage /> },
      { path: '/signalements', element: <IncidentsPage /> },
    ],
  },
  { path: '*', element: <Navigate to="/utilisateurs" replace /> },
];

// The key of every query is its path; the previous page stays on screen while the next one loads.
const swr: SWRConfiguration = {
  fetcher: (path: string) => request(path),
  keepPreviousData: true,
  shouldRetryOnError: false,
};

/** `provider` gives the tests a cache of their own; the app uses SWR's global cache. */
export function DataProvider({ children, provider }: { children: ReactNode; provider?: SWRConfiguration['provider'] }) {
  return <SWRConfig value={provider ? { ...swr, provider } : swr}>{children}</SWRConfig>;
}
