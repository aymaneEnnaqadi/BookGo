import { mutate } from 'swr';

import { endSession } from './session';

/** Ends the session and forgets every list read with it, so that the next account starts empty. */
export function signOut() {
  endSession();
  void mutate(() => true, undefined, { revalidate: false });
}
