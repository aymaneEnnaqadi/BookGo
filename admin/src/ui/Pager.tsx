import { Icon } from './Icon';

type Props = {
  page: number;
  size: number;
  shown: number;
  total: number;
  onChange: (page: number) => void;
};

/** « 1–20 sur 57 », then the previous and next pages. */
export function Pager({ page, size, shown, total, onChange }: Props) {
  const first = total === 0 ? 0 : page * size + 1;
  const last = page * size + shown;
  return (
    <div className="pager">
      <span className="supporting">
        {first}–{last} sur {total}
      </span>
      <button
        type="button"
        className="iconbtn"
        aria-label="Page précédente"
        disabled={page === 0}
        onClick={() => onChange(page - 1)}
      >
        <Icon name="chevron_left_rounded" />
      </button>
      <button
        type="button"
        className="iconbtn"
        aria-label="Page suivante"
        disabled={last >= total}
        onClick={() => onChange(page + 1)}
      >
        <Icon name="chevron_right_rounded" />
      </button>
    </div>
  );
}
