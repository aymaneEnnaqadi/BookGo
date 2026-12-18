import { screen } from '@testing-library/react';
import { beforeEach, describe, expect, it } from 'vitest';

import { apiError, fakeApi, never, openIncidentsNone, renderApp, signIn } from '../test/support';

const pricing = { minimumPrice: '10.00', currency: 'MAD', updatedAt: '2026-12-01T09:00:00Z' };

describe('A04 — Tarification', () => {
  beforeEach(signIn);

  it('shows the current price and its date', async () => {
    fakeApi({ 'GET /pricing': { body: pricing }, ...openIncidentsNone });
    renderApp('/tarification');

    expect(await screen.findByText('10,00 MAD')).toBeInTheDocument();
    expect(screen.getByText('Modifié le 1 déc. 2026')).toBeInTheDocument();
    expect(screen.getByText(/Les missions déjà confirmées gardent leur prix/)).toBeInTheDocument();
  });

  it('saves a new price as a string with two decimals, then shows it', async () => {
    const calls = fakeApi({
      'GET /pricing': { body: pricing },
      'PUT /admin/pricing': { body: { minimumPrice: '12.50', currency: 'MAD', updatedAt: new Date().toISOString() } },
      ...openIncidentsNone,
    });
    const { user } = renderApp('/tarification');

    await user.type(await screen.findByLabelText('Nouveau prix minimum'), '12,5');
    await user.click(screen.getByRole('button', { name: 'Enregistrer le prix' }));

    expect(await screen.findByText('Nouveau prix minimum enregistré.')).toBeInTheDocument();
    expect(screen.getByText('12,50 MAD')).toBeInTheDocument();
    expect(screen.getByText("Modifié aujourd'hui")).toBeInTheDocument();
    expect(screen.getByLabelText('Nouveau prix minimum')).toHaveValue('');
    expect(calls.find((call) => call.method === 'PUT')?.body).toEqual({ minimumPrice: '12.50' });
  });

  it('refuses a negative amount before sending', async () => {
    const calls = fakeApi({ 'GET /pricing': { body: pricing }, ...openIncidentsNone });
    const { user } = renderApp('/tarification');

    await user.type(await screen.findByLabelText('Nouveau prix minimum'), '-5');
    await user.click(screen.getByRole('button', { name: 'Enregistrer le prix' }));

    expect(screen.getByRole('alert')).toHaveTextContent('Saisissez un montant positif, avec deux décimales au plus.');
    expect(screen.getByLabelText('Nouveau prix minimum')).toHaveAttribute('aria-invalid', 'true');
    expect(calls.some((call) => call.method === 'PUT')).toBe(false);
  });

  it('shows the field error of the server under the field', async () => {
    fakeApi({
      'GET /pricing': { body: pricing },
      'PUT /admin/pricing': apiError(400, 'VALIDATION_ERROR', 'Données invalides.', [
        { field: 'minimumPrice', message: 'Le prix doit avoir deux décimales au maximum.' },
      ]),
      ...openIncidentsNone,
    });
    const { user } = renderApp('/tarification');

    await user.type(await screen.findByLabelText('Nouveau prix minimum'), '12');
    await user.click(screen.getByRole('button', { name: 'Enregistrer le prix' }));

    expect(await screen.findByRole('alert')).toHaveTextContent('Le prix doit avoir deux décimales au maximum.');
  });

  it('disables the button while saving', async () => {
    fakeApi({ 'GET /pricing': { body: pricing }, 'PUT /admin/pricing': never, ...openIncidentsNone });
    const { user } = renderApp('/tarification');

    await user.type(await screen.findByLabelText('Nouveau prix minimum'), '12');
    await user.click(screen.getByRole('button', { name: 'Enregistrer le prix' }));

    expect(await screen.findByRole('button', { name: 'Enregistrement' })).toBeDisabled();
  });

  it('shows the loading and error states', async () => {
    let fail = false;
    fakeApi({ 'GET /pricing': () => (fail ? 'network' : never()), ...openIncidentsNone });
    const first = renderApp('/tarification');
    expect(screen.getByLabelText('Chargement du prix')).toBeInTheDocument();
    first.unmount();

    fail = true;
    renderApp('/tarification');
    expect(await screen.findByText(/Impossible de charger le prix minimum/)).toBeInTheDocument();
  });
});
