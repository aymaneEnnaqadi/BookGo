import { useState } from 'react';
import useSWR from 'swr';

import { PAGE_SIZE, keys, reviewDriver, useReload } from '../api/admin';
import type { AdminDriver, ApplicationStatus, Page } from '../api/types';
import { count, formatPhone } from '../domain/format';
import { applicationStatus, of, vehicleType } from '../domain/labels';
import { ConfirmDialog } from '../ui/Dialog';
import { FilterChips } from '../ui/FilterChips';
import { EmptyMessage, ErrorText, LoadError, SkeletonRows, actionErrorText } from '../ui/ListStates';
import { Pager } from '../ui/Pager';
import { Status } from '../ui/Status';
import { useListParams } from '../ui/useListParams';

type Filter = ApplicationStatus | 'ALL';

const FILTERS = [
  { value: 'ALL', label: 'Tous' },
  { value: 'PENDING', label: 'En attente' },
  { value: 'APPROVED', label: 'Approuvés' },
  { value: 'REJECTED', label: 'Refusés' },
] as const satisfies readonly { value: Filter; label: string }[];

const STATUSES: readonly ApplicationStatus[] = ['PENDING', 'APPROVED', 'REJECTED'];

const EMPTY: Record<Filter, string> = {
  ALL: 'Aucune candidature.',
  PENDING: 'Aucune candidature en attente.',
  APPROVED: 'Aucun livreur approuvé.',
  REJECTED: 'Aucune candidature refusée.',
};

const REASON_MAX = 500;

/** A02: the driver applications, the pending ones first. Approve at once; refuse with an optional reason. */
export function DriversPage() {
  const { value: status, page, setValue, setPage } = useListParams('statut', STATUSES);
  const { data, error, isLoading, mutate } = useSWR<Page<AdminDriver>>(keys.drivers(status, page));
  const pending = useSWR<Page<AdminDriver>>(keys.pendingDrivers());
  const [refusing, setRefusing] = useState<AdminDriver | null>(null);
  const [reason, setReason] = useState('');
  const [busyId, setBusyId] = useState<string | null>(null);
  const [actionError, setActionError] = useState<string | null>(null);
  const reload = useReload();

  const filter: Filter = status ?? 'ALL';
  const pendingTotal = pending.data?.totalElements;
  const reasonTooLong = reason.trim().length > REASON_MAX;

  async function review(driver: AdminDriver, decision: 'APPROVED' | 'REJECTED') {
    if (decision === 'REJECTED' && reasonTooLong) return;
    setBusyId(driver.id);
    setActionError(null);
    try {
      await reviewDriver(driver.id, decision, decision === 'REJECTED' ? reason.trim() : undefined);
      // An approval adds DRIVER to the account: the roles of A01 change too.
      await reload('/admin/drivers', '/admin/users');
      setRefusing(null);
    } catch (caught) {
      setActionError(actionErrorText(caught));
      // Another administrator may have answered first: show the list as it is now.
      void mutate();
    } finally {
      setBusyId(null);
    }
  }

  return (
    <>
      <div className="page-head">
        <div className="tight">
          <h1 className="headline">Livreurs</h1>
          <p className="supporting">
            {pendingTotal === undefined
              ? pending.error
                ? 'Candidatures indisponibles'
                : 'Chargement…'
              : count(pendingTotal, 'candidature à traiter', 'candidatures à traiter')}
          </p>
        </div>
      </div>
      <FilterChips
        label="Statut de la candidature"
        choices={FILTERS}
        value={filter}
        onChange={(next) => setValue(next === 'ALL' ? null : next)}
      />
      {actionError && !refusing ? <ErrorText>{actionError}</ErrorText> : null}
      {error && !data ? (
        <LoadError error={error} what="les candidatures" onRetry={() => void mutate()} />
      ) : data && data.content.length === 0 ? (
        <EmptyMessage>{EMPTY[filter]}</EmptyMessage>
      ) : (
        <>
          <table className="table" aria-busy={isLoading}>
            <thead>
              <tr>
                <th>Candidat</th>
                <th>Téléphone</th>
                <th>Véhicule</th>
                <th>Statut</th>
                <th>
                  <span className="visually-hidden">Actions</span>
                </th>
              </tr>
            </thead>
            {!data ? (
              <SkeletonRows columns={5} />
            ) : (
              <tbody>
                {data.content.map((driver) => (
                  <DriverRow
                    key={driver.id}
                    driver={driver}
                    busy={busyId === driver.id}
                    onApprove={() => void review(driver, 'APPROVED')}
                    onRefuse={() => {
                      setActionError(null);
                      setReason('');
                      setRefusing(driver);
                    }}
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
      {refusing ? (
        <ConfirmDialog
          title={`Refuser la candidature ${of(refusing.fullName)}\u00a0?`}
          confirm="Refuser la candidature"
          busy={busyId === refusing.id}
          error={actionError}
          onConfirm={() => void review(refusing, 'REJECTED')}
          onClose={() => {
            setRefusing(null);
            setActionError(null);
          }}
        >
          <div className="field">
            <label htmlFor="reason">Motif (facultatif)</label>
            <div className={reasonTooLong ? 'input invalid' : 'input'}>
              <textarea
                id="reason"
                rows={3}
                value={reason}
                onChange={(event) => setReason(event.target.value)}
                aria-invalid={reasonTooLong}
                aria-describedby="reason-help"
              />
            </div>
            {reasonTooLong ? (
              <ErrorText id="reason-help">{`Le motif dépasse ${REASON_MAX} caractères.`}</ErrorText>
            ) : (
              <p className="supporting" id="reason-help">
                Le candidat lit ce motif dans l'application. {REASON_MAX} caractères au plus.
              </p>
            )}
          </div>
        </ConfirmDialog>
      ) : null}
    </>
  );
}

type RowProps = { driver: AdminDriver; busy: boolean; onApprove: () => void; onRefuse: () => void };

function DriverRow({ driver, busy, onApprove, onRefuse }: RowProps) {
  return (
    <tr>
      <td>
        <div className="tight">
          <span className="clamp-1">{driver.fullName}</span>
          <span className="supporting clamp-1">{driver.email}</span>
        </div>
      </td>
      <td>
        <span className="nowrap">{formatPhone(driver.phone)}</span>
      </td>
      <td>{vehicleType[driver.vehicleType]}</td>
      <td>
        <div className="tight">
          <Status value={applicationStatus[driver.applicationStatus]} />
          {driver.applicationStatus === 'REJECTED' && driver.rejectionReason ? (
            <p className="supporting">{driver.rejectionReason}</p>
          ) : null}
        </div>
      </td>
      <td className="actions">
        {driver.applicationStatus === 'PENDING' ? (
          <div className="row">
            <button
              type="button"
              className="btn btn-danger"
              onClick={onRefuse}
              disabled={busy}
              aria-label={`Refuser ${driver.fullName}`}
            >
              Refuser
            </button>
            <button
              type="button"
              className="btn btn-secondary"
              onClick={onApprove}
              disabled={busy}
              aria-label={`Approuver ${driver.fullName}`}
            >
              {busy ? <i className="spinner" aria-hidden="true" /> : null}
              Approuver
            </button>
          </div>
        ) : null}
      </td>
    </tr>
  );
}
