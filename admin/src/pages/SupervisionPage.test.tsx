import { screen, within } from '@testing-library/react';
import { beforeEach, describe, expect, it } from 'vitest';

import { apiError, fakeApi, never, openIncidentsNone, page, renderApp, signIn } from '../test/support';

const borrowing = {
  id: 'b-1',
  bookId: 'book-1',
  bookTitle: 'Atomic Habits',
  bookAuthor: 'James Clear',
  bookCoverUrl: null,
  bookStatus: 'BORROWED',
  ownerId: 'u-salma',
  ownerName: 'Salma Bennani',
  borrowerId: 'u-youssef',
  borrowerName: 'Youssef Amrani',
  status: 'RETURNING',
  createdAt: '2026-12-16T10:00:00Z',
};

const delivery = {
  id: 'dl-1',
  borrowingId: 'b-1',
  type: 'RETURN',
  bookTitle: 'Atomic Habits',
  senderId: 'u-youssef',
  senderName: 'Youssef Amrani',
  recipientId: 'u-salma',
  recipientName: 'Salma Bennani',
  payerId: 'u-youssef',
  driverId: null,
  driverName: null,
  pickupAddress: 'Agdal, Rabat',
  destinationAddress: '12, rue Ibn Batouta, Fès',
  minimumPrice: '10.00',
  proposedPrice: '15.00',
  currency: 'MAD',
  status: 'PENDING',
  paymentStatus: 'PENDING',
  createdAt: '2026-12-16T10:00:00Z',
};

describe('A03 — Supervision', () => {
  beforeEach(signIn);

  it('shows the borrowings, read only', async () => {
    fakeApi({ 'GET /admin/borrowings': page([borrowing], 42), ...openIncidentsNone });
    renderApp('/supervision');

    const row = (await screen.findByText('Atomic Habits')).closest('tr')!;
    expect(within(row).getByText('Salma Bennani')).toBeInTheDocument();
    expect(within(row).getByText('Youssef Amrani')).toBeInTheDocument();
    expect(within(row).getByText('Retour en cours')).toBeInTheDocument();
    expect(within(row).getByText('16 déc. 2026')).toBeInTheDocument();
    expect(within(row).queryByRole('button')).toBeNull();
    expect(screen.getByText('1–1 sur 42')).toBeInTheDocument();
  });

  it('filters the borrowings by status', async () => {
    const calls = fakeApi({ 'GET /admin/borrowings': page([], 0), ...openIncidentsNone });
    const { user } = renderApp('/supervision');

    await user.selectOptions(await screen.findByLabelText("Statut de l'emprunt"), 'Livre emprunté');

    expect(await screen.findByText('Aucun emprunt avec ce statut.')).toBeInTheDocument();
    expect(calls.filter((call) => call.path === '/admin/borrowings').at(-1)?.search).toBe(
      '?status=BORROWED&page=0&size=20',
    );
  });

  it('shows the deliveries with their route, price and payment, and never a code', async () => {
    // Even if a code were sent by mistake, this screen has no place to show it.
    fakeApi({
      'GET /admin/borrowings': page([]),
      'GET /admin/deliveries': page([{ ...delivery, pickupCode: '123456', deliveryCode: '654321' }]),
      ...openIncidentsNone,
    });
    const { user, container } = renderApp('/supervision');

    await user.click(screen.getByRole('button', { name: 'Livraisons' }));

    const row = (await screen.findByText('De Agdal, Rabat')).closest('tr')!;
    expect(within(row).getByText('Retour')).toBeInTheDocument();
    expect(within(row).getByText('À 12, rue Ibn Batouta, Fès')).toBeInTheDocument();
    expect(within(row).getByText('—')).toBeInTheDocument();
    expect(within(row).getByText('15,00 MAD')).toBeInTheDocument();
    expect(within(row).getByText('À payer')).toBeInTheDocument();
    expect(within(row).getByText("En attente d'un livreur")).toBeInTheDocument();
    expect(container.textContent).not.toMatch(/123456|654321/);
  });

  it('filters the deliveries by type', async () => {
    const calls = fakeApi({ 'GET /admin/deliveries': page([], 0), ...openIncidentsNone });
    const { user } = renderApp('/supervision?vue=livraisons');

    await user.click(await screen.findByRole('button', { name: 'Retours' }));

    expect(await screen.findByText('Aucune livraison avec ces filtres.')).toBeInTheDocument();
    expect(calls.filter((call) => call.path === '/admin/deliveries').at(-1)?.search).toBe(
      '?type=RETURN&page=0&size=20',
    );
  });

  it('shows the loading and error states', async () => {
    let fail = false;
    fakeApi({
      'GET /admin/deliveries': () => (fail ? apiError(503, 'SERVICE_UNAVAILABLE', 'x') : never()),
      ...openIncidentsNone,
    });
    const first = renderApp('/supervision?vue=livraisons');
    expect(first.container.querySelectorAll('.skel').length).toBeGreaterThan(0);
    first.unmount();

    fail = true;
    renderApp('/supervision?vue=livraisons');
    expect(await screen.findByText('Les livraisons ne répondent pas. Réessayez dans un instant.')).toBeInTheDocument();
    expect(screen.getByRole('button', { name: 'Réessayer' })).toBeInTheDocument();
  });
});
