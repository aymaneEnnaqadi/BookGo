import { useEffect, useRef, type FormEvent, type ReactNode } from 'react';

import { ErrorText } from './ListStates';
import { SubmitButton } from './SubmitButton';

type Props = {
  title: string;
  confirm: string;
  busy: boolean;
  error: string | null;
  onConfirm: () => void;
  onClose: () => void;
  children: ReactNode;
};

/**
 * The confirmation of a red action (DESIGN.md, section 12): centered, 480 px, « Annuler » then the action.
 * A native <dialog>, so that focus stays inside and Escape closes it. It cannot be closed while sending.
 */
export function ConfirmDialog({ title, confirm, busy, error, onConfirm, onClose, children }: Props) {
  const ref = useRef<HTMLDialogElement>(null);

  useEffect(() => {
    const dialog = ref.current;
    if (dialog && !dialog.open) dialog.showModal();
    return () => dialog?.close();
  }, []);

  function submit(event: FormEvent) {
    event.preventDefault();
    if (!busy) onConfirm();
  }

  return (
    <dialog
      ref={ref}
      className="dialog"
      aria-label={title}
      onCancel={(event) => {
        event.preventDefault();
        if (!busy) onClose();
      }}
    >
      <form onSubmit={submit} noValidate>
        <h2 className="title">{title}</h2>
        {children}
        {error ? <ErrorText>{error}</ErrorText> : null}
        <div className="buttons">
          <button type="button" className="btn btn-secondary" onClick={onClose} disabled={busy}>
            Annuler
          </button>
          <SubmitButton className="btn btn-danger" busy={busy} busyLabel="Envoi en cours">
            {confirm}
          </SubmitButton>
        </div>
      </form>
    </dialog>
  );
}
