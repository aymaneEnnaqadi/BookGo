import { useSyncExternalStore } from 'react';

/**
 * The only source of the login state, as SessionRepository in the mobile app. The token stays in
 * sessionStorage: it is gone when the tab closes, and it lasts 3 hours at most anyway.
 */
export type Session = {
  token: string;
  expiresAt: number;
  fullName: string;
  email: string;
};

// Versioned, so that a later change of shape does not read an old value.
const KEY = 'bookgo.admin.session.v1';

const listeners = new Set<() => void>();
let current: Session | null | undefined;

function load(): Session | null {
  try {
    const raw = sessionStorage.getItem(KEY);
    if (!raw) return null;
    const value = JSON.parse(raw) as Partial<Session>;
    if (typeof value.token !== 'string' || typeof value.expiresAt !== 'number') return null;
    return {
      token: value.token,
      expiresAt: value.expiresAt,
      fullName: value.fullName ?? '',
      email: value.email ?? '',
    };
  } catch {
    return null;
  }
}

function set(session: Session | null) {
  current = session;
  try {
    if (session) sessionStorage.setItem(KEY, JSON.stringify(session));
    else sessionStorage.removeItem(KEY);
  } catch {
    // Storage refused (private mode): the session lives in memory only.
  }
  listeners.forEach((listener) => listener());
}

export function getSession(): Session | null {
  if (current === undefined) current = load();
  if (current && current.expiresAt <= Date.now()) set(null);
  return current;
}

export function startSession(session: Session) {
  set(session);
}

export function endSession() {
  if (getSession() !== null) set(null);
}

function subscribe(listener: () => void) {
  listeners.add(listener);
  return () => {
    listeners.delete(listener);
  };
}

export function useSession(): Session | null {
  return useSyncExternalStore(subscribe, getSession);
}

/** For the tests: forget the cached value, so that the next read uses sessionStorage again. */
export function resetSessionForTests() {
  current = undefined;
}
