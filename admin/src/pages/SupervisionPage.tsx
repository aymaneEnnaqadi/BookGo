import { useSearchParams } from 'react-router';
import useSWR from 'swr';

import { PAGE_SIZE, keys } from '../api/admin';
import type { AdminBorrowing, BorrowingStatus, Delivery, DeliveryStatus, DeliveryType, Page } from '../api/types';
import { formatDate, formatMoney } from '../domain/format';
import { borrowingStatus, deliveryStatus, deliveryType, paymentStatus, type StatusText } from '../domain/labels';
import { FilterChips } from '../ui/FilterChips';
import { Icon } from '../ui/Icon';
import { EmptyMessage, LoadError, SkeletonRows } from '../ui/ListStates';
import { Pager } from '../ui/Pager';
import { Status } from '../ui/Status';
import { useListParams } from '../ui/useListParams';

const BORROWING_STATUSES = Object.keys(borrowingStatus) as BorrowingStatus[];
const DELIVERY_STATUSES = Object.keys(deliveryStatus) as DeliveryStatus[];
const DELIVERY_TYPES: readonly DeliveryType[] = ['OUTBOUND', 'RETURN'];

const TYPE_FILTERS = [
  { value: 'ALL', label: 'Tous les types' },
  { value: 'OUTBOUND', label: 'Livraisons' },
  { value: 'RETURN', label: 'Retours' },
] as const satisfies readonly { value: DeliveryType | 'ALL'; label: string }[];

/**
 * A03: borrowings and deliveries, read only. The delivery DTO of the admin route never holds a code, and
 * this screen has no place for one.
 */
export function SupervisionPage() {
  const [params, setParams] = useSearchParams();
  const view = params.get('vue') === 'livraisons' ? 'deliveries' : 'borrowings';

  return (
    <>
      <div className="page-head">
        <div className="tight">
          <h1 className="headline">Supervision</h1>
          <p className="supporting">Lecture seule. Les codes de vérification ne sont jamais affichés.</p>
        </div>
        <div className="segmented" role="group" aria-label="Vue">
          <button
            type="button"
            className="chip"
            aria-pressed={view === 'borrowings'}
            onClick={() => setParams({})}
          >
            Emprunts
          </button>
          <button
            type="button"
            className="chip"
            aria-pressed={view === 'deliveries'}
            onClick={() => setParams({ vue: 'livraisons' })}
          >
            Livraisons
          </button>
        </div>
      </div>
      {view === 'borrowings' ? <Borrowings /> : <Deliveries />}
    </>
  );
}

function StatusSelect<T extends string>({
  label,
  values,
  texts,
  value,
  onChange,
}: {
  label: string;
  values: readonly T[];
  texts: Record<T, StatusText>;
  value: T | null;
  onChange: (value: T | null) => void;
}) {
  return (
    <div className="input select">
      <select aria-label={label} value={value ?? ''} onChange={(event) => onChange((event.target.value || null) as T | null)}>
        <option value="">Tous les statuts</option>
        {values.map((item) => (
          <option key={item} value={item}>
            {texts[item].label}
          </option>
        ))}
      </select>
      <Icon name="expand_more_rounded" />
    </div>
  );
}

function Borrowings() {
  const { value: status, page, setValue, setPage } = useListParams('statut', BORROWING_STATUSES);
  const { data, error, isLoading, mutate } = useSWR<Page<AdminBorrowing>>(keys.borrowings(status, page));

  return (
    <>
      <div className="filters">
        <StatusSelect
          label="Statut de l'emprunt"
          values={BORROWING_STATUSES}
          texts={borrowingStatus}
          value={status}
          onChange={setValue}
        />
      </div>
      {error && !data ? (
        <LoadError error={error} what="les emprunts" onRetry={() => void mutate()} />
      ) : data && data.content.length === 0 ? (
        <EmptyMessage>{status ? 'Aucun emprunt avec ce statut.' : 'Aucun emprunt.'}</EmptyMessage>
      ) : (
        <>
          <table className="table" aria-busy={isLoading}>
            <thead>
              <tr>
                <th>Livre</th>
                <th>Propriétaire</th>
                <th>Emprunteur</th>
                <th>Statut</th>
                <th>Demande</th>
              </tr>
            </thead>
            {!data ? (
              <SkeletonRows columns={5} />
            ) : (
              <tbody>
                {data.content.map((borrowing) => (
                  <tr key={borrowing.id}>
                    <td>
                      <span className="clamp-2" dir="auto">
                        {borrowing.bookTitle}
                      </span>
                    </td>
                    <td>
                      <span className="nowrap">{borrowing.ownerName}</span>
                    </td>
                    <td>
                      <span className="nowrap">{borrowing.borrowerName}</span>
                    </td>
                    <td>
                      <Status value={borrowingStatus[borrowing.status]} />
                    </td>
                    <td>
                      <span className="nowrap">{formatDate(borrowing.createdAt)}</span>
                    </td>
                  </tr>
                ))}
              </tbody>
            )}
          </table>
          {data ? (
            <Pager page={page} size={PAGE_SIZE} shown={data.content.length} total={data.totalElements} onChange={setPage} />
          ) : null}
        </>
      )}
    </>
  );
}

function Deliveries() {
  const { value: status, page, setValue, setPage, params, update } = useListParams('statut', DELIVERY_STATUSES);
  const rawType = params.get('type');
  const type = DELIVERY_TYPES.find((item) => item === rawType) ?? null;
  const { data, error, isLoading, mutate } = useSWR<Page<Delivery>>(keys.deliveries(status, type, page));

  return (
    <>
      <div className="filters">
        <StatusSelect
          label="Statut de la livraison"
          values={DELIVERY_STATUSES}
          texts={deliveryStatus}
          value={status}
          onChange={setValue}
        />
        <FilterChips
          label="Type de livraison"
          choices={TYPE_FILTERS}
          value={type ?? 'ALL'}
          onChange={(next) => update({ type: next === 'ALL' ? null : next, page: null })}
        />
      </div>
      {error && !data ? (
        <LoadError error={error} what="les livraisons" onRetry={() => void mutate()} />
      ) : data && data.content.length === 0 ? (
        <EmptyMessage>{status || type ? 'Aucune livraison avec ces filtres.' : 'Aucune livraison.'}</EmptyMessage>
      ) : (
        <>
          <table className="table" aria-busy={isLoading}>
            <thead>
              <tr>
                <th>Livre</th>
                <th>Trajet</th>
                <th>Livreur</th>
                <th>Prix</th>
                <th>Statut</th>
                <th>Création</th>
              </tr>
            </thead>
            {!data ? (
              <SkeletonRows columns={6} />
            ) : (
              <tbody>
                {data.content.map((delivery) => (
                  <tr key={delivery.id}>
                    <td>
                      <div className="tight">
                        <span className="clamp-1" dir="auto">
                          {delivery.bookTitle}
                        </span>
                        <span className="supporting">{deliveryType[delivery.type]}</span>
                      </div>
                    </td>
                    <td>
                      <div className="tight">
                        <span className="supporting clamp-1">De {delivery.pickupAddress}</span>
                        <span className="supporting clamp-1">À {delivery.destinationAddress}</span>
                      </div>
                    </td>
                    <td>
                      <span className="nowrap">{delivery.driverName ?? '—'}</span>
                    </td>
                    <td>
                      <div className="tight">
                        <span className="nowrap">{formatMoney(delivery.proposedPrice, delivery.currency)}</span>
                        <span className="supporting">{paymentStatus[delivery.paymentStatus]}</span>
                      </div>
                    </td>
                    <td>
                      <Status value={deliveryStatus[delivery.status]} />
                    </td>
                    <td>
                      <span className="nowrap">{formatDate(delivery.createdAt)}</span>
                    </td>
                  </tr>
                ))}
              </tbody>
            )}
          </table>
          {data ? (
            <Pager page={page} size={PAGE_SIZE} shown={data.content.length} total={data.totalElements} onChange={setPage} />
          ) : null}
        </>
      )}
    </>
  );
}
