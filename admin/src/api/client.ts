import { getSession } from '../session/session';
import { signOut } from '../session/signOut';

export const API_BASE = '/api/v1';

export type FieldError = { field: string; message: string };

/** An answer of the API that is not a success, or no answer at all (status 0). */
export class ApiError extends Error {
  readonly status: number;
  readonly code: string;
  readonly fieldErrors: FieldError[];

  constructor(status: number, code: string, message: string, fieldErrors: FieldError[] = []) {
    super(message);
    this.name = 'ApiError';
    this.status = status;
    this.code = code;
    this.fieldErrors = fieldErrors;
  }

  /** The service behind the Gateway did not answer: worth trying again in a moment. */
  get unavailable(): boolean {
    return this.status === 0 || this.status === 502 || this.status === 503 || this.status === 504;
  }
}

type Options = {
  method?: 'GET' | 'POST' | 'PUT' | 'PATCH';
  body?: unknown;
  /** false for the login, which has no token yet and whose 401 does not end a session. */
  auth?: boolean;
};

export async function request<T>(path: string, { method = 'GET', body, auth = true }: Options = {}): Promise<T> {
  const headers: Record<string, string> = { Accept: 'application/json' };
  if (body !== undefined) headers['Content-Type'] = 'application/json';
  const session = auth ? getSession() : null;
  if (session) headers.Authorization = `Bearer ${session.token}`;

  let response: Response;
  try {
    response = await fetch(API_BASE + path, {
      method,
      headers,
      body: body === undefined ? undefined : JSON.stringify(body),
    });
  } catch {
    throw new ApiError(0, 'NETWORK', 'Le serveur ne répond pas. Vérifiez la connexion, puis réessayez.');
  }

  if (response.ok) {
    return (response.status === 204 ? undefined : await response.json()) as T;
  }

  const error = await readError(response);
  // An expired or refused token: back to the login, as AuthInterceptor does on mobile.
  if (auth && response.status === 401) signOut();
  throw error;
}

async function readError(response: Response): Promise<ApiError> {
  try {
    const value = (await response.json()) as { code?: string; message?: string; fieldErrors?: FieldError[] };
    if (value.code && value.message) {
      return new ApiError(response.status, value.code, value.message, value.fieldErrors ?? []);
    }
  } catch {
    // Not the common error format: the Gateway or a proxy answered.
  }
  return new ApiError(response.status, 'HTTP_' + response.status, 'Le service ne répond pas. Réessayez dans un instant.');
}

/** A query string from its values, leaving out the empty ones; an array repeats the parameter. */
export function query(params: Record<string, string | number | readonly string[] | null | undefined>): string {
  const search = new URLSearchParams();
  for (const [name, value] of Object.entries(params)) {
    if (value === null || value === undefined || value === '') continue;
    if (Array.isArray(value)) value.forEach((item) => search.append(name, item));
    else search.append(name, String(value));
  }
  const text = search.toString();
  return text ? '?' + text : '';
}
