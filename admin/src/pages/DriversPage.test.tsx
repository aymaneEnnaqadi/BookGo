import { screen, waitFor, within } from '@testing-library/react';
import { beforeEach, describe, expect, it } from 'vitest';

import { apiError, fakeApi, never, openIncidentsNone, page, renderApp, signIn } from '../test/support';

const omar = {
  id: 'd-omar',
  userId: 'u-omar',
  vehicleType: 'MOTORCYCLE',
  applicationStatus: 'PENDING',
  available: false,
  rejectionReason: null,
  fullName: 'Omar Idrissi',
  email: 'omar.idrissi@example.com',
  phone: '+212664219870',
};
const karim = { ...omar, id: 'd-karim', fullName: 'Karim Alaoui', vehicleType: 'CAR', applicationStatus: 'APPROVED' };
const mehdi = {
  ...omar,
  id: 'd-mehdi',
  fullName: 'Mehdi Lahlou',
  applicationStatus: 'REJECTED',
  rejectionReason: 'Numéro injoignable.',
};

/** The list, and the count of pending applications asked with size=1. */
function drivers(list: unknown[], pending: number) {
  return ({ url }: { url: URL }) =>
    url.searchParams.get('size') === '1' ? page([], pending) : page(list);
}

describe('A02 — Livreurs', () => {
  beforeEach(signIn);

  it('lists the applications, with actions only for the pending ones', async () => {
    fakeApi({ 'GET /admin/drivers': drivers([omar, karim, mehdi], 1), ...openIncidentsNone });
    renderApp('/livreurs');

    expect(await screen.findByText('1 candidature à traiter')).toBeInTheDocument();
    const rows = screen.getAllByRole('row');
    expect(within(rows[1]!).getByText('Moto')).toBeInTheDocument();
    expect(within(rows[1]!).getByText('En attente de validation')).toBeInTheDocument();
    expect(within(rows[1]!).getAllByRole('button')).toHaveLength(2);
    expect(within(rows[2]!).getByText('Voiture')).toBeInTheDocument();
    expect(within(rows[2]!).queryByRole('button')).toBeNull();
    expect(within(rows[3]!).getByText('Candidature refusée')).toBeInTheDocument();
    expect(within(rows[3]!).getByText('Numéro injoignable.')).toBeInTheDocument();
  });

  it('shows the loading, empty and error states', async () => {
    let reply: 'wait' | 'empty' | 'fail' = 'wait';
    fakeApi({
      'GET /admin/drivers': () => (reply === 'wait' ? never() : reply === 'fail' ? apiError(503, 'SERVICE_UNAVAILABLE', 'x') : page([], 0)),
      ...openIncidentsNone,
    });
    const first = renderApp('/livreurs');
    expect(first.container.querySelectorAll('.skel').length).toBeGreaterThan(0);
    first.unmount();

    reply = 'empty';
    const second = renderApp('/livreurs?statut=PENDING');
    expect(await screen.findByText('Aucune candidature en attente.')).toBeInTheDocument();
    second.unmount();

    reply = 'fail';
    renderApp('/livreurs');
    expect(await screen.findByText('Les candidatures ne répondent pas. Réessayez dans un instant.')).toBeInTheDocument();
  });

  it('approves at once and reloads the list', async () => {
    let approved = false;
    const calls = fakeApi({
      'GET /admin/drivers': ({ url }) =>
        url.searchParams.get('size') === '1'
          ? page([], approved ? 0 : 1)
          : page([{ ...omar, applicationStatus: approved ? 'APPROVED' : 'PENDING' }]),
      'PATCH /admin/drivers/d-omar/status': () => {
        approved = true;
        return { body: { ...omar, applicationStatus: 'APPROVED' } };
      },
      ...openIncidentsNone,
    });
    const { user } = renderApp('/livreurs');

    await user.click(await screen.findByRole('button', { name: 'Approuver Omar Idrissi' }));

    expect(await screen.findByText('Livreur approuvé')).toBeInTheDocument();
    expect(screen.getByText('0 candidature à traiter')).toBeInTheDocument();
    expect(calls.find((call) => call.method === 'PATCH')?.body).toEqual({ applicationStatus: 'APPROVED' });
  });

  it('refuses with the reason typed in the dialog', async () => {
    const calls = fakeApi({
      'GET /admin/drivers': drivers([omar], 1),
      'PATCH /admin/drivers/d-omar/status': { body: { ...mehdi, id: 'd-omar' } },
      ...openIncidentsNone,
    });
    const { user } = renderApp('/livreurs');

    await user.click(await screen.findByRole('button', { name: 'Refuser Omar Idrissi' }));
    const dialog = screen.getByRole('dialog', { name: /Refuser la candidature d'Omar Idrissi/ });
    await user.type(within(dialog).getByLabelText('Motif (facultatif)'), '  Le numéro ne répond pas.  ');
    await user.click(within(dialog).getByRole('button', { name: 'Refuser la candidature' }));

    await waitFor(() => expect(screen.queryByRole('dialog')).toBeNull());
    expect(calls.find((call) => call.method === 'PATCH')?.body).toEqual({
      applicationStatus: 'REJECTED',
      rejectionReason: 'Le numéro ne répond pas.',
    });
  });

  it('refuses a reason of more than 500 characters before sending', async () => {
    const calls = fakeApi({ 'GET /admin/drivers': drivers([omar], 1), ...openIncidentsNone });
    const { user } = renderApp('/livreurs');

    await user.click(await screen.findByRole('button', { name: 'Refuser Omar Idrissi' }));
    const dialog = screen.getByRole('dialog');
    await user.click(within(dialog).getByLabelText('Motif (facultatif)'));
    await user.paste('x'.repeat(501));
    await user.click(within(dialog).getByRole('button', { name: 'Refuser la candidature' }));

    expect(within(dialog).getByRole('alert')).toHaveTextContent('Le motif dépasse 500 caractères.');
    expect(calls.some((call) => call.method === 'PATCH')).toBe(false);
  });

  it('shows why an answer was refused, then the list as it is now', async () => {
    fakeApi({
      'GET /admin/drivers': drivers([omar], 1),
      'PATCH /admin/drivers/d-omar/status': apiError(409, 'INVALID_APPLICATION_STATE', 'Cette candidature a déjà reçu une réponse.'),
      ...openIncidentsNone,
    });
    const { user } = renderApp('/livreurs');

    await user.click(await screen.findByRole('button', { name: 'Approuver Omar Idrissi' }));

    expect(await screen.findByRole('alert')).toHaveTextContent('Cette candidature a déjà reçu une réponse.');
  });
});
