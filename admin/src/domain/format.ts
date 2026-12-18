// Dates in the time of Morocco, whatever the computer of the administrator says.
export const TIME_ZONE = 'Africa/Casablanca';

const NBSP = '\u00a0';

const dateFormat = new Intl.DateTimeFormat('fr-FR', {
  day: 'numeric',
  month: 'short',
  year: 'numeric',
  timeZone: TIME_ZONE,
});
const timeFormat = new Intl.DateTimeFormat('fr-FR', { hour: '2-digit', minute: '2-digit', timeZone: TIME_ZONE });
const dayKey = new Intl.DateTimeFormat('en-CA', { timeZone: TIME_ZONE });

/** « 16 déc. 2026 » */
export function formatDate(iso: string): string {
  return dateFormat.format(new Date(iso));
}

/** « 16 déc. 2026, 18:05 » */
export function formatDateTime(iso: string): string {
  return `${formatDate(iso)}, ${timeFormat.format(new Date(iso))}`;
}

export function isToday(iso: string, now: Date = new Date()): boolean {
  return dayKey.format(new Date(iso)) === dayKey.format(now);
}

/** « 15,00 MAD » from "15.00", without going through a binary number. */
export function formatMoney(amount: string, currency = 'MAD'): string {
  const [units = '0', cents = ''] = amount.split('.');
  return `${units},${cents.padEnd(2, '0').slice(0, 2)}${NBSP}${currency}`;
}

const AMOUNT = /^\d{1,8}(?:[.,]\d{1,2})?$/;

/**
 * The amount typed by the administrator, as the API wants it ("12.50"), or null when it is not a positive
 * amount with two decimals at most (the rules of PricingRequest).
 */
export function parseAmount(text: string): string | null {
  const value = text.trim().replace(/\s/g, '');
  if (!AMOUNT.test(value)) return null;
  const [units = '0', cents = ''] = value.replace(',', '.').split('.');
  return `${Number(units)}.${cents.padEnd(2, '0')}`;
}

/** « +212 661 234 567 » for a Moroccan mobile number; any other number as it is. */
export function formatPhone(phone: string): string {
  const match = /^\+212(\d)(\d{2})(\d{3})(\d{3})$/.exec(phone);
  if (!match) return phone;
  return `+212 ${match[1]}${match[2]} ${match[3]} ${match[4]}`;
}

/** « 0 compte », « 1 compte », « 57 comptes »: in French, 0 and 1 are singular. */
export function count(value: number, singular: string, plural: string): string {
  return `${value} ${value > 1 ? plural : singular}`;
}
