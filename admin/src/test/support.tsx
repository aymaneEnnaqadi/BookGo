import { render } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { RouterProvider, createMemoryRouter } from 'react-router';
import { vi } from 'vitest';

import { DataProvider, routes } from '../App';
import { resetSessionForTests, startSession } from '../session/session';

export type Reply = { status?: number; body?: unknown } | 'network';
export type Handler = (request: { url: URL; method: string; body: unknown }) => Reply | Promise<Reply>;

export type Call = { method: string; path: string; search: string; body: unknown; headers: Record<string, string> };

/**
 * A fake Gateway: each route is « METHOD /path » (without /api/v1 or the query string). An unknown route
 * fails the test. Returns the calls, to check what was sent.
 */
export function fakeApi(routesByName: Record<string, Reply | Handler>) {
  const calls: Call[] = [];
  vi.stubGlobal(
    'fetch',
    vi.fn(async (input: string, init: RequestInit = {}) => {
      const url = new URL(input, 'http://localhost');
      const method = init.method ?? 'GET';
      const path = url.pathname.replace(/^\/api\/v1/, '');
      const body = typeof init.body === 'string' ? JSON.parse(init.body) : undefined;
      calls.push({ method, path, search: url.search, body, headers: (init.headers ?? {}) as Record<string, string> });
      const route = routesByName[`${method} ${path}`];
      if (route === undefined) throw new Error(`No fake route for ${method} ${path}${url.search}`);
      const reply = typeof route === 'function' ? await route({ url, method, body }) : route;
      if (reply === 'network') throw new TypeError('Failed to fetch');
      const status = reply.status ?? 200;
      return new Response(status === 204 ? null : JSON.stringify(reply.body ?? {}), {
        status,
        headers: { 'Content-Type': 'application/json' },
      });
    }),
  );
  return calls;
}

/** A reply that never comes, to see the loading state. */
export function never(): Promise<Reply> {
  return new Promise(() => {});
}

export function page<T>(content: T[], totalElements = content.length, pageNumber = 0) {
  return { body: { content, page: pageNumber, size: 20, totalElements } };
}

export function apiError(status: number, code: string, message: string, fieldErrors: unknown[] = []) {
  return { status, body: { code, message, fieldErrors, traceId: 'test' } };
}

export function signIn() {
  resetSessionForTests();
  startSession({
    token: 'admin-token',
    expiresAt: Date.now() + 3 * 3600 * 1000,
    fullName: 'Administrateur',
    email: 'admin.bookgo@example.com',
  });
}

export function signedOut() {
  resetSessionForTests();
  sessionStorage.clear();
}

/** The whole app at this address, with an empty SWR cache of its own. */
export function renderApp(path: string) {
  const router = createMemoryRouter(routes, { initialEntries: [path] });
  const user = userEvent.setup();
  const view = render(
    <DataProvider provider={() => new Map()}>
      <RouterProvider router={router} />
    </DataProvider>,
  );
  return { ...view, router, user };
}

// The side menu asks for the number of open reports on every page.
export const openIncidentsNone = { 'GET /admin/incidents': page([], 0) };

export const users = {
  admin: {
    id: 'u-admin',
    fullName: 'Administrateur',
    email: 'admin.bookgo@example.com',
    phone: '+212600000000',
    roles: ['ADMIN'],
    status: 'ACTIVE',
  },
  amine: {
    id: 'u-amine',
    fullName: 'Amine Tazi',
    email: 'amine.tazi@example.com',
    phone: '+212661234567',
    roles: ['MEMBER'],
    status: 'ACTIVE',
  },
  hamza: {
    id: 'u-hamza',
    fullName: 'Hamza Berrada',
    email: 'hamza.berrada@example.com',
    phone: '+212662845120',
    roles: ['DRIVER', 'MEMBER'],
    status: 'ACTIVE',
  },
  imane: {
    id: 'u-imane',
    fullName: 'Imane Chraibi',
    email: 'imane.chraibi@example.com',
    phone: '+212670112908',
    roles: ['MEMBER'],
    status: 'SUSPENDED',
  },
} as const;
