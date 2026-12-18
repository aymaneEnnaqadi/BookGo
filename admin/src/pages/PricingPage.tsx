import { useState, type FormEvent } from 'react';
import useSWR from 'swr';

import { changeMinimumPrice, keys } from '../api/admin';
import { ApiError } from '../api/client';
import type { Pricing } from '../api/types';
import { formatDate, formatMoney, isToday, parseAmount } from '../domain/format';
import { Icon } from '../ui/Icon';
import { ErrorText, LoadError, actionErrorText } from '../ui/ListStates';
import { SubmitButton } from '../ui/SubmitButton';

const INVALID = 'Saisissez un montant positif, avec deux décimales au plus.';

/** A04: the minimum price. Missions already confirmed keep theirs: the server froze it in each one. */
export function PricingPage() {
  const { data, error, mutate } = useSWR<Pricing>(keys.pricing());
  const [price, setPrice] = useState('');
  const [busy, setBusy] = useState(false);
  const [fieldError, setFieldError] = useState<string | null>(null);
  const [formError, setFormError] = useState<string | null>(null);
  const [saved, setSaved] = useState(false);

  async function submit(event: FormEvent) {
    event.preventDefault();
    if (busy) return;
    setSaved(false);
    setFormError(null);
    const amount = parseAmount(price);
    if (amount === null) {
      setFieldError(INVALID);
      return;
    }
    setFieldError(null);
    setBusy(true);
    try {
      const pricing = await changeMinimumPrice(amount);
      await mutate(pricing, { revalidate: false });
      setPrice('');
      setSaved(true);
    } catch (caught) {
      const field = caught instanceof ApiError ? caught.fieldErrors.find((item) => item.field === 'minimumPrice') : undefined;
      if (field) setFieldError(field.message);
      else setFormError(actionErrorText(caught));
    } finally {
      setBusy(false);
    }
  }

  return (
    <>
      <div className="page-head">
        <div className="tight">
          <h1 className="headline">Tarification</h1>
          <p className="supporting">Le prix minimum qu'un emprunteur doit proposer pour une livraison.</p>
        </div>
      </div>
      {error && !data ? (
        <LoadError
          error={error}
          what="le prix minimum"
          unavailable="Le prix minimum est indisponible. Réessayez dans un instant."
          onRetry={() => void mutate()} />
      ) : (
        <form className="narrow" onSubmit={submit} noValidate>
          <div className="card">
            {data ? (
              <div className="tight">
                <span className="supporting">Prix minimum actuel</span>
                <span className="headline">{formatMoney(data.minimumPrice, data.currency)}</span>
                <span className="supporting">
                  {isToday(data.updatedAt) ? "Modifié aujourd'hui" : `Modifié le ${formatDate(data.updatedAt)}`}
                </span>
              </div>
            ) : (
              <div className="tight" aria-label="Chargement du prix">
                <span className="skel" style={{ width: '40%' }} />
                <span className="skel" style={{ width: '30%', height: 36 }} />
                <span className="skel" style={{ width: '35%' }} />
              </div>
            )}
          </div>
          <div className="field">
            <label htmlFor="price">Nouveau prix minimum</label>
            <div className={fieldError ? 'input invalid' : 'input'}>
              <input
                id="price"
                inputMode="decimal"
                autoComplete="off"
                value={price}
                onChange={(event) => {
                  setPrice(event.target.value);
                  setSaved(false);
                }}
                aria-invalid={fieldError !== null}
                aria-describedby={fieldError ? 'price-error' : undefined}
              />
              <span className="supporting">MAD</span>
            </div>
            {fieldError ? <ErrorText id="price-error">{fieldError}</ErrorText> : null}
          </div>
          <p className="note">
            <Icon name="info_outline_rounded" />
            Les missions déjà confirmées gardent leur prix. Le nouveau minimum vaut pour les prochaines demandes.
          </p>
          {formError ? <ErrorText>{formError}</ErrorText> : null}
          {saved ? (
            <p className="done" role="status">
              <Icon name="check_circle_rounded" />
              Nouveau prix minimum enregistré.
            </p>
          ) : null}
          <SubmitButton className="btn btn-primary" busy={busy} busyLabel="Enregistrement">
            Enregistrer le prix
          </SubmitButton>
        </form>
      )}
    </>
  );
}
