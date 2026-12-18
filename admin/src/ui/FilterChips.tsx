import { Icon } from './Icon';

export type Choice<T extends string> = { value: T; label: string };

type Props<T extends string> = {
  label: string;
  choices: readonly Choice<T>[];
  value: T;
  onChange: (value: T) => void;
};

/** Filters in pills, as on mobile: the chosen one has a check mark. */
export function FilterChips<T extends string>({ label, choices, value, onChange }: Props<T>) {
  return (
    <div className="filters" role="group" aria-label={label}>
      {choices.map((choice) => {
        const pressed = choice.value === value;
        return (
          <button
            key={choice.value}
            type="button"
            className="chip"
            aria-pressed={pressed}
            onClick={() => onChange(choice.value)}
          >
            {pressed ? <Icon name="check_rounded" /> : null}
            {choice.label}
          </button>
        );
      })}
    </div>
  );
}
