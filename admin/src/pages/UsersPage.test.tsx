import { screen, waitFor, within } from '@testing-library/react';
import { beforeEach, describe, expect, it } from 'vitest';

import { apiError, fakeApi, never, openIncidentsNone, page, renderApp, signIn, users } from '../test/support';

describe('A01 — Utilisateurs', () => {
  beforeEach(signIn);

  it('lists the accounts with their roles and status, the admin cannot be changed', async () => {
    fakeApi({ 'GET /admin/users': page([users.admin, users.amine, users.hamza, users.imane], 57), ...openIncidentsNone });
    renderApp('/utilisateurs');

    expect(await screen.findByText('57 comptes')).toBeInTheDocument();
    const rows = screen.getAllByRole('row');
    expect(within(rows[1]!).getByText('Non modifiable')).toBeInTheDocument();
    expect(within(rows[1]!).queryByRole('button')).toBeNull();
    expect(within(rows[3]!).getByText('Membre, livreur')).toBeInTheDocument();
    expect(within(rows[3]!).getByText('+212 662 845 120')).toBeInTheDocument();
    expect(within(rows[4]!).getByText('Suspendu')).toBeInTheDocument();
    expect(within(rows[4]!).getByRole('button', { name: 'Réactiver Imane Chraibi' })).toBeInTheDocument();
    expect(screen.getByText('1–4 sur 57')).toBeInTheDocument();
  });

  it('shows grey rows while loading', () => {
    fakeApi({ 'GET /admin/users': never, ...openIncidentsNone });
    const { container } = renderApp('/utilisateurs');

    expect(screen.getByText('Chargement…')).toBeInTheDocument();
    expect(container.querySelectorAll('.skel').length).toBeGreaterThan(0);
  });

  it('filters by status in the address and says when the list is empty', async () => {
    const calls = fakeApi({ 'GET /admin/users': page([], 0), ...openIncidentsNone });
    const { user, router } = renderApp('/utilisateurs');

    await user.click(await screen.findByRole('button', { name: 'Suspendus' }));

    expect(await screen.findByText('Aucun compte suspendu.')).toBeInTheDocument();
    expect(screen.getByText('0 compte suspendu')).toBeInTheDocument();
    expect(router.state.location.search).toBe('?statut=SUSPENDED');
    expect(calls.filter((call) => call.path === '/admin/users').at(-1)?.search).toBe('?status=SUSPENDED&page=0&size=20');
  });

  it('shows an error with « Réessayer », which loads again', async () => {
    let fail = true;
    fakeApi({
      'GET /admin/users': () => (fail ? 'network' : page([users.amine])),
      ...openIncidentsNone,
    });
    const { user } = renderApp('/utilisateurs');

    expect(await screen.findByText(/Impossible de charger les comptes/)).toBeInTheDocument();
    expect(screen.getByText('Comptes indisponibles')).toBeInTheDocument();
    fail = false;
    await user.click(screen.getByRole('button', { name: 'Réessayer' }));

    expect(await screen.findByText('Amine Tazi')).toBeInTheDocument();
  });

  it('suspends an account after the confirmation, then shows its new status', async () => {
    let suspended = false;
    const calls = fakeApi({
      'GET /admin/users': () => page([{ ...users.amine, status: suspended ? 'SUSPENDED' : 'ACTIVE' }]),
      'PATCH /admin/users/u-amine/status': () => {
        suspended = true;
        return { body: { ...users.amine, status: 'SUSPENDED' } };
      },
      ...openIncidentsNone,
    });
    const { user } = renderApp('/utilisateurs');

    await user.click(await screen.findByRole('button', { name: 'Suspendre Amine Tazi' }));
    const dialog = screen.getByRole('dialog', { name: /Suspendre le compte d'Amine Tazi/ });
    expect(dialog).toHaveTextContent('il pourra terminer cette mission');
    await user.click(within(dialog).getByRole('button', { name: 'Suspendre le compte' }));

    await waitFor(() => expect(screen.queryByRole('dialog')).toBeNull());
    expect(await screen.findByText('Suspendu')).toBeInTheDocument();
    expect(calls.find((call) => call.method === 'PATCH')?.body).toEqual({ status: 'SUSPENDED' });
  });

  it('cancels a suspension without sending anything', async () => {
    const calls = fakeApi({ 'GET /admin/users': page([users.amine]), ...openIncidentsNone });
    const { user } = renderApp('/utilisateurs');

    await user.click(await screen.findByRole('button', { name: 'Suspendre Amine Tazi' }));
    await user.click(within(screen.getByRole('dialog')).getByRole('button', { name: 'Annuler' }));

    expect(screen.queryByRole('dialog')).toBeNull();
    expect(calls.some((call) => call.method === 'PATCH')).toBe(false);
  });

  it('keeps the dialog open with the message of a refusal', async () => {
    fakeApi({
      'GET /admin/users': page([users.amine]),
      'PATCH /admin/users/u-amine/status': apiError(409, 'INVALID_ACCOUNT_STATE', 'Un compte administrateur ne peut pas être suspendu.'),
      ...openIncidentsNone,
    });
    const { user } = renderApp('/utilisateurs');

    await user.click(await screen.findByRole('button', { name: 'Suspendre Amine Tazi' }));
    await user.click(within(screen.getByRole('dialog')).getByRole('button', { name: 'Suspendre le compte' }));

    expect(await within(screen.getByRole('dialog')).findByRole('alert')).toHaveTextContent(
      'Un compte administrateur ne peut pas être suspendu.',
    );
  });

  it('reactivates a suspended account at once', async () => {
    const calls = fakeApi({
      'GET /admin/users': page([users.imane]),
      'PATCH /admin/users/u-imane/status': { body: { ...users.imane, status: 'ACTIVE' } },
      ...openIncidentsNone,
    });
    const { user } = renderApp('/utilisateurs');

    await user.click(await screen.findByRole('button', { name: 'Réactiver Imane Chraibi' }));

    await waitFor(() => expect(calls.find((call) => call.method === 'PATCH')?.body).toEqual({ status: 'ACTIVE' }));
    expect(screen.queryByRole('dialog')).toBeNull();
  });
});
