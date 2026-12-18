import { screen, waitFor } from '@testing-library/react';
import { beforeEach, describe, expect, it } from 'vitest';

import { getSession } from '../session/session';
import { apiError, fakeApi, openIncidentsNone, page, renderApp, signIn, signedOut, users } from '../test/support';

function auth(roles: string[]) {
  return {
    body: {
      accessToken: 'jwt',
      tokenType: 'Bearer',
      expiresInSeconds: 10800,
      user: { ...users.admin, roles },
    },
  };
}

describe('login', () => {
  beforeEach(signedOut);

  it('sends an unknown visitor to the login, then back where they wanted to go', async () => {
    const calls = fakeApi({
      'POST /auth/login': auth(['ADMIN']),
      'GET /admin/drivers': page([], 0),
      ...openIncidentsNone,
    });
    const { user, router } = renderApp('/livreurs');

    expect(await screen.findByRole('heading', { name: 'Administration' })).toBeInTheDocument();
    await user.type(screen.getByLabelText('Email'), 'admin.bookgo@example.com');
    await user.type(screen.getByLabelText('Mot de passe'), 'secret-password');
    await user.click(screen.getByRole('button', { name: 'Se connecter' }));

    expect(await screen.findByRole('heading', { name: 'Livreurs' })).toBeInTheDocument();
    expect(router.state.location.pathname).toBe('/livreurs');
    expect(calls[0]).toMatchObject({
      method: 'POST',
      path: '/auth/login',
      body: { email: 'admin.bookgo@example.com', password: 'secret-password' },
    });
    expect(calls[0]?.headers.Authorization).toBeUndefined();
    expect(getSession()?.token).toBe('jwt');
    // Later requests carry the token.
    await waitFor(() => expect(calls.at(-1)?.headers.Authorization).toBe('Bearer jwt'));
  });

  it('refuses a member or a driver without keeping their token', async () => {
    fakeApi({ 'POST /auth/login': auth(['MEMBER', 'DRIVER']) });
    const { user, router } = renderApp('/connexion');

    await user.type(screen.getByLabelText('Email'), 'salma.bennani@example.com');
    await user.type(screen.getByLabelText('Mot de passe'), 'motdepasse');
    await user.click(screen.getByRole('button', { name: 'Se connecter' }));

    expect(await screen.findByRole('alert')).toHaveTextContent("Ce compte n'a pas accès à l'administration.");
    expect(getSession()).toBeNull();
    expect(router.state.location.pathname).toBe('/connexion');
  });

  it('shows the message of the server for wrong credentials and keeps what was typed', async () => {
    fakeApi({ 'POST /auth/login': apiError(401, 'INVALID_CREDENTIALS', 'Email ou mot de passe incorrect.') });
    const { user } = renderApp('/connexion');

    await user.type(screen.getByLabelText('Email'), 'admin.bookgo@example.com');
    await user.type(screen.getByLabelText('Mot de passe'), 'wrong-password');
    await user.click(screen.getByRole('button', { name: 'Se connecter' }));

    expect(await screen.findByRole('alert')).toHaveTextContent('Email ou mot de passe incorrect.');
    expect(screen.getByLabelText('Email')).toHaveValue('admin.bookgo@example.com');
  });

  it('says when the server cannot be reached', async () => {
    fakeApi({ 'POST /auth/login': 'network' });
    const { user } = renderApp('/connexion');

    await user.type(screen.getByLabelText('Email'), 'admin.bookgo@example.com');
    await user.type(screen.getByLabelText('Mot de passe'), 'secret-password');
    await user.click(screen.getByRole('button', { name: 'Se connecter' }));

    expect(await screen.findByRole('alert')).toHaveTextContent('Le serveur ne répond pas.');
  });

  it('asks for both fields before sending anything', async () => {
    const calls = fakeApi({});
    const { user } = renderApp('/connexion');

    await user.click(screen.getByRole('button', { name: 'Se connecter' }));

    expect(screen.getByRole('alert')).toHaveTextContent('Saisissez votre email et votre mot de passe.');
    expect(calls).toHaveLength(0);
  });
});

describe('session', () => {
  it('goes back to the login when the server answers 401', async () => {
    signIn();
    fakeApi({ 'GET /admin/users': apiError(401, 'UNAUTHENTICATED', 'Session expirée.'), ...openIncidentsNone });
    const { router } = renderApp('/utilisateurs');

    await waitFor(() => expect(router.state.location.pathname).toBe('/connexion'));
    expect(getSession()).toBeNull();
  });

  it('logs out from the menu', async () => {
    signIn();
    fakeApi({ 'GET /admin/users': page([users.admin]), ...openIncidentsNone });
    const { user, router } = renderApp('/utilisateurs');

    expect(screen.getByText('admin.bookgo@example.com', { selector: '.me span' })).toBeInTheDocument();
    await user.click(screen.getByRole('button', { name: 'Se déconnecter' }));

    await waitFor(() => expect(router.state.location.pathname).toBe('/connexion'));
    expect(getSession()).toBeNull();
  });

  it('shows the number of open reports in the menu', async () => {
    signIn();
    fakeApi({ 'GET /admin/users': page([]), 'GET /admin/incidents': page([], 2) });
    renderApp('/utilisateurs');

    expect(await screen.findByLabelText('2 ouverts')).toHaveTextContent('2');
  });
});
