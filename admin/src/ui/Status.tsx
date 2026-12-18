import type { StatusText } from '../domain/labels';

/** A status with its colored dot: the color is never the only sign, the text says it too. */
export function Status({ value }: { value: StatusText }) {
  return <span className={`status s-${value.tone}`}>{value.label}</span>;
}
