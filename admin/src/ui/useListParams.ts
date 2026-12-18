import { useCallback } from 'react';
import { useSearchParams } from 'react-router';

/**
 * The filters and the page of a list live in the address (?statut=…&page=2), so that a reload or a shared
 * link shows the same list. Changing a filter goes back to the first page. Pages count from 1 in the address
 * and from 0 in the API.
 */
export function useListParams<T extends string>(name: string, allowed: readonly T[]) {
  const [params, setParams] = useSearchParams();
  const raw = params.get(name);
  const value = raw !== null && (allowed as readonly string[]).includes(raw) ? (raw as T) : null;
  const pageText = Number(params.get('page'));
  const page = Number.isInteger(pageText) && pageText > 1 ? pageText - 1 : 0;

  const update = useCallback(
    (changes: Record<string, string | null>) => {
      setParams((current) => {
        const next = new URLSearchParams(current);
        for (const [key, text] of Object.entries(changes)) {
          if (text === null) next.delete(key);
          else next.set(key, text);
        }
        return next;
      });
    },
    [setParams],
  );

  const setValue = useCallback((next: T | null) => update({ [name]: next, page: null }), [name, update]);
  const setPage = useCallback((next: number) => update({ page: next > 0 ? String(next + 1) : null }), [update]);

  return { value, page, setValue, setPage, params, update };
}
