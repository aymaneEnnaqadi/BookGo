import { useCallback } from 'react';
import { useSWRConfig } from 'swr';

import { query, request } from './client';
import type {
  AdminDriver,
  AdminIncident,
  ApplicationStatus,
  Auth,
  BorrowingStatus,
  DeliveryStatus,
  DeliveryType,
  IncidentStatus,
  Pricing,
  User,
  UserStatus,
} from './types';

// Each key is the path of the request: SWR shares one request per key, and a change reloads every key of
// its resource with `useReload`.

export const PAGE_SIZE = 20;

export const keys = {
  users: (status: UserStatus | null, page: number) => '/admin/users' + query({ status, page, size: PAGE_SIZE }),
  drivers: (applicationStatus: ApplicationStatus | null, page: number) =>
    '/admin/drivers' + query({ applicationStatus, page, size: PAGE_SIZE }),
  pendingDrivers: () => '/admin/drivers' + query({ applicationStatus: 'PENDING', page: 0, size: 1 }),
  borrowings: (status: BorrowingStatus | null, page: number) =>
    '/admin/borrowings' + query({ status, page, size: PAGE_SIZE }),
  deliveries: (status: DeliveryStatus | null, type: DeliveryType | null, page: number) =>
    '/admin/deliveries' + query({ status, type, page, size: PAGE_SIZE }),
  delivery: (id: string) => '/deliveries/' + encodeURIComponent(id),
  pricing: () => '/pricing',
  incidents: (status: IncidentStatus | null, page: number) =>
    '/admin/incidents' + query({ status, page, size: PAGE_SIZE }),
  openIncidents: () => '/admin/incidents' + query({ status: 'OPEN', page: 0, size: 1 }),
};

/**
 * Reloads every list whose key starts with one of these paths, whatever its filters and page. It uses the
 * cache of the nearest SWRConfig, so that it reaches the lists on screen.
 */
export function useReload() {
  const { mutate } = useSWRConfig();
  return useCallback(
    (...paths: string[]) =>
      mutate(
        (key) => typeof key === 'string' && paths.some((path) => key === path || key.startsWith(path + '?')),
      ),
    [mutate],
  );
}

export function login(email: string, password: string) {
  return request<Auth>('/auth/login', { method: 'POST', body: { email, password }, auth: false });
}

export function changeUserStatus(id: string, status: UserStatus) {
  return request<User>(`/admin/users/${encodeURIComponent(id)}/status`, { method: 'PATCH', body: { status } });
}

export function reviewDriver(id: string, applicationStatus: 'APPROVED' | 'REJECTED', rejectionReason?: string) {
  return request<AdminDriver>(`/admin/drivers/${encodeURIComponent(id)}/status`, {
    method: 'PATCH',
    body: { applicationStatus, rejectionReason: rejectionReason || undefined },
  });
}

export function changeMinimumPrice(minimumPrice: string) {
  return request<Pricing>('/admin/pricing', { method: 'PUT', body: { minimumPrice } });
}

export function resolveIncident(id: string, resolution: string) {
  return request<AdminIncident>(`/admin/incidents/${encodeURIComponent(id)}/resolve`, {
    method: 'PATCH',
    body: { resolution },
  });
}
