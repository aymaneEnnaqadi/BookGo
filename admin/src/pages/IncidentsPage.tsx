import { useState, type FormEvent } from 'react';
import useSWR from 'swr';

import { PAGE_SIZE, keys, resolveIncident, useReload } from '../api/admin';
import { ApiError } from '../api/client';
import type { AdminIncident, Delivery, IncidentStatus, Page } from '../api/types';
import { count, formatDate, formatDateTime } from '../domain/format';
import { capitalize, incidentCategory, incidentStatus, reporterRole } from '../domain/labels';
import { FilterChips } from '../ui/FilterChips';
import { Icon } from '../ui/Icon';
import { EmptyMessage, ErrorText, LoadError, actionErrorText } from '../ui/ListStates';
import { Pager } from '../ui/Pager';
import { Status } from '../ui/Status';
import { SubmitButton } from '../ui/SubmitButton';
import { useListParams } from '../ui/useListParams';

type Filter = IncidentStatus | 'ALL';

// « Ouverts » first, and by default: an administrator comes here to answer.
const FILTERS = [
  { value: 'OPEN', label: 'Ouverts' },
  { value: 'RESOLVED', label: 'Traités' },
  { value: 'ALL', label: 'Tous' },
] as const satisfies readonly { value: Filter; label: string }[];

const FILTER_VALUES: readonly Filter[] = ['OPEN', 'RESOLVED', 'ALL'];

const EMPTY: Record<Filter, string> = {
  OPEN: 'Aucun signalement ouvert.',
  RESOLVED: 'Aucun signalement traité.',
  ALL: 'Aucun signalement.',
};

const RESOLUTION_MAX = 1000;

/** A05: the reports, open ones first, and the selected one on the right with its answer. */
export function IncidentsPage() {
  const { value, page, setPage, params, update } = useListParams('statut', FILTER_VALUES);
  const filter: Filter = value ?? 'OPEN';
  const { data, error, isLoading, mutate } = useSWR<Page<AdminIncident>>(
    keys.incidents(filter === 'ALL' ? null : filter, page),
  );
  const openCount = useSWR<Page<AdminIncident>>(keys.openIncidents());

  // The selected report is in the address; without one, the first of the list.
  const selectedId = params.get('id');
  const selected = data?.content.find((incident) => incident.id === selectedId) ?? data?.content[0] ?? null;

  const openTotal = openCount.data?.totalElements;

  return (
    <>
      <div className="page-head">
        <div className="tight">
          <h1 className="headline">Signalements</h1>
          <p className="supporting">
            {openTotal === undefined
              ? openCount.error
                ? 'Signalements indisponibles'
                : 'Chargement…'
              : count(openTotal, 'signalement ouvert', 'signalements ouverts')}
          </p>
        </div>
      </div>
      <FilterChips
        label="Statut du signalement"
        choices={FILTERS}
        value={filter}
        onChange={(next) => update({ statut: next === 'OPEN' ? null : next, page: null, id: null })}
      />
      {error && !data ? (
        <LoadError error={error} what="les signalements" onRetry={() => void mutate()} />
      ) : data && data.content.length === 0 ? (
        <EmptyMessage>{EMPTY[filter]}</EmptyMessage>
      ) : !data ? (
        <div className="split" aria-busy="true" aria-label="Chargement des signalements">
          <div className="reports">
            {[0, 1, 2].map((item) => (
              <div key={item} className="report">
                <span className="skel" style={{ width: '60%' }} />
                <span className="skel" style={{ width: '80%' }} />
                <span className="skel" style={{ width: '70%' }} />
              </div>
            ))}
          </div>
          <div className="detail">
            <span className="skel" style={{ width: '40%', height: 28 }} />
            <span className="skel" style={{ width: '70%' }} />
            <span className="skel" style={{ width: '90%' }} />
          </div>
        </div>
      ) : (
        <div className="split" aria-busy={isLoading}>
          <div className="stack">
            <ul className="reports" aria-label="Signalements">
              {data.content.map((incident) => (
                <li key={incident.id}>
                  <button
                    type="button"
                    className="report"
                    aria-current={incident.id === selected?.id ? 'true' : undefined}
                    onClick={() => update({ id: incident.id })}
                  >
                    <span className="row">
                      <span className="label">{incidentCategory[incident.category]}</span>
                      <Status value={incidentStatus[incident.status]} />
                    </span>
                    <span className="clamp-1" dir="auto">
                      {incident.bookTitle ?? 'Livre inconnu'}
                    </span>
                    <span className="supporting clamp-1">{byline(incident)}</span>
                  </button>
                </li>
              ))}
            </ul>
            <Pager page={page} size={PAGE_SIZE} shown={data.content.length} total={data.totalElements} onChange={setPage} />
          </div>
          {selected ? (
            <IncidentDetail
              key={selected.id}
              incident={selected}
              onResolved={(incident) => {
                // Under « Ouverts » the report would leave the list: show it under « Tous », still selected.
                if (filter === 'OPEN') update({ statut: 'ALL', page: null, id: incident.id });
              }}
            />
          ) : null}
        </div>
      )}
    </>
  );
}

function byline(incident: AdminIncident): string {
  const parts = [
    incident.reporterName ?? 'Auteur inconnu',
    incident.reporterRole ? capitalize(reporterRole[incident.reporterRole]) : null,
    formatDateTime(incident.createdAt),
  ];
  return parts.filter(Boolean).join(' · ');
}

function author(incident: AdminIncident): string {
  const name = incident.reporterName ?? 'Auteur inconnu';
  return incident.reporterRole ? `${name}, ${reporterRole[incident.reporterRole]}` : name;
}

function IncidentDetail({ incident, onResolved }: { incident: AdminIncident; onResolved: (incident: AdminIncident) => void }) {
  const [answer, setAnswer] = useState('');
  const [busy, setBusy] = useState(false);
  const [fieldError, setFieldError] = useState<string | null>(null);
  const [formError, setFormError] = useState<string | null>(null);
  const reload = useReload();

  async function submit(event: FormEvent) {
    event.preventDefault();
    if (busy) return;
    const text = answer.trim();
    if (!text) {
      setFieldError('Écrivez une réponse.');
      return;
    }
    if (text.length > RESOLUTION_MAX) {
      setFieldError(`La réponse dépasse ${RESOLUTION_MAX} caractères.`);
      return;
    }
    setFieldError(null);
    setFormError(null);
    setBusy(true);
    try {
      const resolved = await resolveIncident(incident.id, text);
      await reload('/admin/incidents');
      onResolved(resolved);
    } catch (caught) {
      const field = caught instanceof ApiError ? caught.fieldErrors.find((item) => item.field === 'resolution') : undefined;
      if (field) setFieldError(field.message);
      else setFormError(actionErrorText(caught));
      // Already answered by another administrator: the reload shows that answer.
      if (caught instanceof ApiError && caught.code === 'INVALID_INCIDENT_STATE') {
        void reload('/admin/incidents');
      }
      setBusy(false);
    }
  }

  return (
    <section className="detail" aria-label={incidentCategory[incident.category]}>
      <div className="tight">
        <h2 className="title">{incidentCategory[incident.category]}</h2>
        <Status value={incidentStatus[incident.status]} />
      </div>
      <dl className="facts">
        <dt>Auteur</dt>
        <dd>{author(incident)}</dd>
        <dt>Livre</dt>
        <dd dir="auto">{incident.bookTitle ?? 'Livre inconnu'}</dd>
        <dt>Concerne</dt>
        <dd>{incident.deliveryId ? <Concerned deliveryId={incident.deliveryId} /> : "L'emprunt"}</dd>
        <dt>Envoyé le</dt>
        <dd>{formatDateTime(incident.createdAt)}</dd>
      </dl>
      <div className="tight">
        <span className="label">Description</span>
        <p className="body pre-line" dir="auto">
          {incident.description}
        </p>
      </div>
      {incident.status === 'RESOLVED' ? (
        <div className="answer">
          <span className="label">
            {incident.resolvedAt ? `Réponse envoyée le ${formatDate(incident.resolvedAt)}` : 'Réponse envoyée'}
          </span>
          <p className="body pre-line" dir="auto">
            {incident.resolution}
          </p>
        </div>
      ) : (
        <form className="stack" onSubmit={submit} noValidate>
          <div className="field">
            <label htmlFor="answer">Réponse à l'auteur</label>
            <div className={fieldError ? 'input invalid' : 'input'}>
              <textarea
                id="answer"
                rows={4}
                value={answer}
                onChange={(event) => setAnswer(event.target.value)}
                aria-invalid={fieldError !== null}
                aria-describedby="answer-help"
              />
            </div>
            {fieldError ? (
              <ErrorText id="answer-help">{fieldError}</ErrorText>
            ) : (
              <p className="supporting" id="answer-help">
                L'auteur lit cette réponse dans l'application. 1&nbsp;000 caractères au plus.
              </p>
            )}
          </div>
          <p className="note">
            <Icon name="info_outline_rounded" />
            Traiter le signalement ne change ni la mission ni l'emprunt.
          </p>
          {formError ? <ErrorText>{formError}</ErrorText> : null}
          <div className="actions-end">
            <SubmitButton className="btn btn-primary" busy={busy} busyLabel="Envoi en cours">
              Marquer comme traité
            </SubmitButton>
          </div>
        </form>
      )}
    </section>
  );
}

/** « La livraison aller » or « Le retour »: the type is read from the mission, which ADMIN may open. */
function Concerned({ deliveryId }: { deliveryId: string }) {
  const { data, error } = useSWR<Delivery>(keys.delivery(deliveryId));
  if (data) return <>{data.type === 'RETURN' ? 'Le retour' : 'La livraison aller'}</>;
  if (error) return <>Une livraison</>;
  return <span className="skel" style={{ width: 160, display: 'inline-block' }} aria-label="Chargement" />;
}
