import { screen, waitFor, within } from '@testing-library/react';
import { beforeEach, describe, expect, it } from 'vitest';

import { apiError, fakeApi, never, page, renderApp, signIn } from '../test/support';

const delay = {
  id: 'i-delay',
  borrowingId: 'b-1',
  deliveryId: 'dl-1',
  category: 'DELAY',
  description: 'Le destinataire ne répond pas.',
  status: 'OPEN',
  resolution: null,
  createdAt: '2026-12-17T09:42:00Z',
  resolvedAt: null,
  reporterId: 'u-karim',
  reporterName: 'Karim Alaoui',
  reporterRole: 'DRIVER',
  bookTitle: 'Atomic Habits',
};
const payment = {
  ...delay,
  id: 'i-payment',
  borrowingId: 'b-2',
  deliveryId: 'dl-2',
  category: 'PAYMENT',
  description: "Le livreur demande 25,00 MAD alors que j'ai confirmé 18,00 MAD.",
  reporterId: 'u-youssef',
  reporterName: 'Youssef Amrani',
  reporterRole: 'BORROWER',
  bookTitle: 'Les Misérables',
};
const damaged = {
  ...delay,
  id: 'i-damaged',
  deliveryId: null,
  category: 'BOOK_DAMAGED',
  status: 'RESOLVED',
  resolution: 'Nous avons contacté le propriétaire.',
  resolvedAt: '2026-12-12T10:00:00Z',
  reporterName: 'Salma Bennani',
  reporterRole: 'OWNER',
};

const deliveries = {
  'GET /deliveries/dl-1': { body: { id: 'dl-1', type: 'OUTBOUND' } },
  'GET /deliveries/dl-2': { body: { id: 'dl-2', type: 'RETURN' } },
};

describe('A05 — Signalements', () => {
  beforeEach(signIn);

  it('lists the open reports and shows the first one', async () => {
    const calls = fakeApi({ 'GET /admin/incidents': page([delay, payment], 2), ...deliveries });
    renderApp('/signalements');

    expect(await screen.findByText('2 signalements ouverts')).toBeInTheDocument();
    const list = screen.getByRole('list', { name: 'Signalements' });
    expect(within(list).getAllByRole('button')).toHaveLength(2);
    expect(within(list).getByText('Karim Alaoui · Livreur · 17 déc. 2026, 09:42')).toBeInTheDocument();

    const detail = screen.getByRole('region', { name: 'Retard' });
    expect(within(detail).getByText('Karim Alaoui, livreur')).toBeInTheDocument();
    expect(await within(detail).findByText('La livraison aller')).toBeInTheDocument();
    expect(within(detail).getByText('Le destinataire ne répond pas.')).toBeInTheDocument();
    expect(within(detail).getByLabelText("Réponse à l'auteur")).toBeInTheDocument();
    expect(calls.some((call) => call.path === '/admin/incidents' && call.search === '?status=OPEN&page=0&size=20')).toBe(true);
  });

  it('opens another report from the list', async () => {
    fakeApi({ 'GET /admin/incidents': page([delay, payment], 2), ...deliveries });
    const { user, router } = renderApp('/signalements');

    await user.click(await screen.findByRole('button', { name: /Problème de paiement/ }));

    const detail = screen.getByRole('region', { name: 'Problème de paiement' });
    expect(within(detail).getByText('Youssef Amrani, emprunteur')).toBeInTheDocument();
    expect(await within(detail).findByText('Le retour')).toBeInTheDocument();
    expect(router.state.location.search).toBe('?id=i-payment');
    expect(screen.getByRole('button', { name: /Problème de paiement/ })).toHaveAttribute('aria-current', 'true');
  });

  it('asks for an answer before sending', async () => {
    const calls = fakeApi({ 'GET /admin/incidents': page([delay], 1), ...deliveries });
    const { user } = renderApp('/signalements');

    await user.click(await screen.findByRole('button', { name: 'Marquer comme traité' }));

    expect(screen.getByRole('alert')).toHaveTextContent('Écrivez une réponse.');
    expect(calls.some((call) => call.method === 'PATCH')).toBe(false);
  });

  it('resolves a report, then shows it under « Tous » with its answer', async () => {
    let resolved = false;
    const current = () =>
      resolved ? { ...delay, status: 'RESOLVED', resolution: 'Nous appelons le destinataire.', resolvedAt: '2026-12-17T10:00:00Z' } : delay;
    const calls = fakeApi({
      'GET /admin/incidents': ({ url }) =>
        url.searchParams.get('status') === 'OPEN' ? page(resolved ? [] : [delay], resolved ? 0 : 1) : page([current(), damaged]),
      'PATCH /admin/incidents/i-delay/resolve': () => {
        resolved = true;
        return { body: current() };
      },
      ...deliveries,
    });
    const { user, router } = renderApp('/signalements');

    await user.type(await screen.findByLabelText("Réponse à l'auteur"), ' Nous appelons le destinataire. ');
    await user.click(screen.getByRole('button', { name: 'Marquer comme traité' }));

    await waitFor(() => expect(router.state.location.search).toBe('?statut=ALL&id=i-delay'));
    const detail = await screen.findByRole('region', { name: 'Retard' });
    expect(await within(detail).findByText('Réponse envoyée le 17 déc. 2026')).toBeInTheDocument();
    expect(within(detail).getByText('Nous appelons le destinataire.')).toBeInTheDocument();
    expect(within(detail).queryByLabelText("Réponse à l'auteur")).toBeNull();
    expect(screen.getByText('0 signalement ouvert')).toBeInTheDocument();
    expect(calls.find((call) => call.method === 'PATCH')?.body).toEqual({ resolution: 'Nous appelons le destinataire.' });
  });

  it('says when another administrator answered first', async () => {
    fakeApi({
      'GET /admin/incidents': page([delay], 1),
      'PATCH /admin/incidents/i-delay/resolve': apiError(409, 'INVALID_INCIDENT_STATE', 'Ce signalement a déjà été traité.'),
      ...deliveries,
    });
    const { user } = renderApp('/signalements');

    await user.type(await screen.findByLabelText("Réponse à l'auteur"), 'Réponse');
    await user.click(screen.getByRole('button', { name: 'Marquer comme traité' }));

    expect(await screen.findByRole('alert')).toHaveTextContent('Ce signalement a déjà été traité.');
  });

  it('shows a report about the borrowing, without a mission', async () => {
    fakeApi({ 'GET /admin/incidents': page([damaged], 1) });
    renderApp('/signalements?statut=RESOLVED');

    const detail = await screen.findByRole('region', { name: 'Livre abîmé' });
    expect(within(detail).getByText("L'emprunt")).toBeInTheDocument();
    expect(within(detail).getByText('Nous avons contacté le propriétaire.')).toBeInTheDocument();
  });

  it('shows the loading, empty and error states', async () => {
    let reply: 'wait' | 'empty' | 'fail' = 'wait';
    fakeApi({
      'GET /admin/incidents': () => (reply === 'wait' ? never() : reply === 'fail' ? 'network' : page([], 0)),
    });
    const first = renderApp('/signalements');
    expect(screen.getByLabelText('Chargement des signalements')).toBeInTheDocument();
    first.unmount();

    reply = 'empty';
    const second = renderApp('/signalements');
    expect(await screen.findByText('Aucun signalement ouvert.')).toBeInTheDocument();
    expect(screen.getByText('0 signalement ouvert')).toBeInTheDocument();
    second.unmount();

    reply = 'fail';
    renderApp('/signalements');
    expect(await screen.findByText(/Impossible de charger les signalements/)).toBeInTheDocument();
  });
});
