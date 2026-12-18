import { useState } from 'react';
import useSWR from 'swr';

import { PAGE_SIZE, changeUserStatus, keys, useReload } from '../api/admin';
import type { Page, User, UserStatus } from '../api/types';
import { count, formatPhone } from '../domain/format';
import { of, roles, userStatus } from '../domain/labels';
import { ConfirmDialog } from '../ui/Dialog';
import { FilterChips } from '../ui/FilterChips';
import { EmptyMessage, ErrorText, LoadError, SkeletonRows, actionErrorText } from '../ui/ListStates';
import { Pager } from '../ui/Pager';
import { Status } from '../ui/Status';
import { useListParams } from '../ui/useListParams';

type Filter = UserStatus | 'ALL';

const FILTERS = [
  { value: 'ALL', label: 'Tous' },
  { value: 'ACTIVE', label: 'Actifs' },
  { value: 'SUSPENDED', label: 'Suspendus' },
] as const satisfies readonly { value: Filter; label: string }[];

const STATUSES: readonly UserStatus[] = ['ACTIVE', 'SUSPENDED'];

function subtitle(total: number, status: UserStatus | null): string {
  if (status === 'ACTIVE') return count(total, 'compte actif', 'comptes actifs');
  if (status === 'SUSPENDED') return count(total, 'compte suspendu', 'comptes suspendus');
  return count(total, 'compte', 'comptes');
}

const EMPTY: Record<Filter, string> = {
  ALL: 'Aucun compte.',
  ACTIVE: 'Aucun compte actif.',
  SUSPENDED: 'Aucun compte suspendu.',
};

/** A01: every account, with suspension and reactivation. An ADMIN account cannot be changed. */
export function UsersPage() {
  const { value: status, page, setValue, setPage } = useListParams('statut', STATUSES);
  const { data, error, isLoading, mutate } = useSWR<Page<User>>(keys.users(status, page));
  const [suspending, setSuspending] = useState<User | null>(null);
  const [busyId, setBusyId] = useState<string | null>(null);
  const [actionError, setActionError] = useState<string | null>(null);
  const reload = useReload();

  const filter: Filter = status ?? 'ALL';

  async function change(user: User, next: UserStatus) {
    setBusyId(user.id);
    setActionError(null);
    try {
      await changeUserStatus(user.id, next);
      await reload('/admin/users');
      setSuspending(null);
    } catch (caught) {
      setActionError(actionErrorText(caught));
    } finally {
      setBusyId(null);
    }
  }

  return (
    <>
      <div className="page-head">
        <div className="tight">
          <h1 className="headline">Utilisateurs</h1>
          <p className="supporting">
            {error && !data ? 'Comptes indisponibles' : data ? subtitle(data.totalElements, status) : 'Chargement…'}
          </p>
        </div>
      </div>
      <FilterChips
        label="Statut du compte"
        choices={FILTERS}
        value={filter}
        onChange={(next) => setValue(next === 'ALL' ? null : next)}
      />
      {actionError && !suspending ? <ErrorText>{actionError}</ErrorText> : null}
      {error && !data ? (
        <LoadError error={error} what="les comptes" onRetry={() => void mutate()} />
      ) : data && data.content.length === 0 ? (
        <EmptyMessage>{EMPTY[filter]}</EmptyMessage>
      ) : (
        <>
          <table className="table" aria-busy={isLoading}>
            <thead>
              <tr>
                <th>Nom</th>
                <th>Téléphone</th>
                <th>Rôles</th>
                <th>Statut</th>
                <th>
                  <span className="visually-hidden">Action</span>
                </th>
              </tr>
            </thead>
            {!data ? (
              <SkeletonRows columns={5} />
            ) : (
              <tbody>
                {data.content.map((user) => (
                  <UserRow
                    key={user.id}
                    user={user}
                    busy={busyId === user.id}
                    onSuspend={() => {
                      setActionError(null);
                      setSuspending(user);
                    }}
                    onReactivate={() => void change(user, 'ACTIVE')}
                  />
                ))}
              </tbody>
            )}
          </table>
          {data ? (
            <Pager page={page} size={PAGE_SIZE} shown={data.content.length} total={data.totalElements} onChange={setPage} />
          ) : null}
        </>
      )}
      {suspending ? (
        <ConfirmDialog
          title={`Suspendre le compte ${of(suspending.fullName)}\u00a0?`}
          confirm="Suspendre le compte"
          busy={busyId === suspending.id}
          error={actionError}
          onConfirm={() => void change(suspending, 'SUSPENDED')}
          onClose={() => {
            setSuspending(null);
            setActionError(null);
          }}
        >
          <p className="body">
            Ce compte ne pourra plus se connecter ni publier, emprunter ou accepter de mission. S'il transporte un livre,
            il pourra terminer cette mission. Vous pourrez le réactiver à tout moment.
          </p>
        </ConfirmDialog>
      ) : null}
    </>
  );
}

type RowProps = { user: User; busy: boolean; onSuspend: () => void; onReactivate: () => void };

function UserRow({ user, busy, onSuspend, onReactivate }: RowProps) {
  return (
    <tr>
      <td>
        <div className="tight">
          <span className="clamp-1">{user.fullName}</span>
          <span className="supporting clamp-1">{user.email}</span>
        </div>
      </td>
      <td>
        <span className="nowrap">{formatPhone(user.phone)}</span>
      </td>
      <td>{roles(user.roles)}</td>
      <td>
        <Status value={userStatus[user.status]} />
      </td>
      <td className="actions">
        {user.roles.includes('ADMIN') ? (
          <span className="supporting">Non modifiable</span>
        ) : (
          <div className="row">
            {user.status === 'ACTIVE' ? (
              <button type="button" className="btn btn-danger" onClick={onSuspend} aria-label={`Suspendre ${user.fullName}`}>
                Suspendre
              </button>
            ) : (
              <button
                type="button"
                className="btn btn-secondary"
                onClick={onReactivate}
                disabled={busy}
                aria-label={`Réactiver ${user.fullName}`}
              >
                {busy ? <i className="spinner" aria-hidden="true" /> : null}
                Réactiver
              </button>
            )}
          </div>
        )}
      </td>
    </tr>
  );
}
