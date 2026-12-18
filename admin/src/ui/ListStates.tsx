import { ApiError } from '../api/client';
import { Icon } from './Icon';

const WIDTHS = ['70%', '60%', '50%', '40%', '30%', '30%'];
const ROWS = [0, 1, 2, 3, 4, 5];

/** Grey blocks in place of the rows while the list loads. */
export function SkeletonRows({ columns }: { columns: number }) {
  return (
    <tbody aria-hidden="true">
      {ROWS.map((row) => (
        <tr key={row}>
          {WIDTHS.slice(0, columns).map((width, column) => (
            <td key={column}>
              <span className="skel" style={{ width }} />
            </td>
          ))}
        </tr>
      ))}
    </tbody>
  );
}

export function EmptyMessage({ children }: { children: string }) {
  return (
    <div className="message">
      <p className="body">{children}</p>
    </div>
  );
}

/**
 * What went wrong, then « Réessayer ». `what` names the list, as in « les comptes » or « Les livraisons ».
 */
export function LoadError({
  error,
  what,
  unavailable,
  onRetry,
}: {
  error: unknown;
  what: string;
  /** The text when the service does not answer; by default « Les comptes ne répondent pas. … ». */
  unavailable?: string;
  onRetry: () => void;
}) {
  return (
    <div className="message">
      <ErrorText>{loadErrorText(error, what, unavailable)}</ErrorText>
      <button type="button" className="btn btn-secondary" onClick={onRetry}>
        <Icon name="refresh_rounded" />
        Réessayer
      </button>
    </div>
  );
}

export function loadErrorText(error: unknown, what: string, unavailable?: string): string {
  if (error instanceof ApiError && error.status === 0) {
    return `Impossible de charger ${what}. Vérifiez la connexion, puis réessayez.`;
  }
  if (error instanceof ApiError && error.unavailable) {
    if (unavailable) return unavailable;
    return `${what.charAt(0).toUpperCase()}${what.slice(1)} ne répondent pas. Réessayez dans un instant.`;
  }
  if (error instanceof ApiError && error.status < 500) return error.message;
  return `Impossible de charger ${what}. Réessayez dans un instant.`;
}

export function ErrorText({ children, id }: { children: string; id?: string }) {
  return (
    <p className="error" id={id} role="alert">
      <Icon name="error_outline_rounded" />
      {children}
    </p>
  );
}

/** The message of a refused action: the API's own text when it gave one. */
export function actionErrorText(error: unknown): string {
  if (error instanceof ApiError && error.status !== 0 && !error.unavailable && error.status < 500) {
    return error.message;
  }
  if (error instanceof ApiError && error.status === 0) return error.message;
  return 'Le service ne répond pas. Réessayez dans un instant.';
}
