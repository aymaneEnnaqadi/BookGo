import type { ReactNode } from 'react';

type Props = {
  className: string;
  busy: boolean;
  busyLabel: string;
  children: ReactNode;
};

/** While sending, the button is disabled and turns into a spinner and a text, so nothing is sent twice. */
export function SubmitButton({ className, busy, busyLabel, children }: Props) {
  return (
    <button type="submit" className={className} disabled={busy}>
      {busy ? (
        <>
          <i className="spinner" aria-hidden="true" />
          {busyLabel}
        </>
      ) : (
        children
      )}
    </button>
  );
}
