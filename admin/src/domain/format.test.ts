import { describe, expect, it } from 'vitest';

import { count, formatDate, formatDateTime, formatMoney, formatPhone, isToday, parseAmount } from './format';
import { of, roles } from './labels';

describe('format', () => {
  it('writes amounts in French without a binary number', () => {
    expect(formatMoney('15.00')).toBe('15,00\u00a0MAD');
    expect(formatMoney('0.1')).toBe('0,10\u00a0MAD');
    expect(formatMoney('12345678.99')).toBe('12345678,99\u00a0MAD');
  });

  it('reads a typed amount as the API wants it, or refuses it', () => {
    expect(parseAmount('12')).toBe('12.00');
    expect(parseAmount(' 12,5 ')).toBe('12.50');
    expect(parseAmount('0')).toBe('0.00');
    expect(parseAmount('007.25')).toBe('7.25');
    for (const bad of ['', '-5', '1.234', 'abc', '1e3', '123456789', '12.']) {
      expect(parseAmount(bad), bad).toBeNull();
    }
  });

  it('writes dates in the time of Morocco', () => {
    // UTC+1 in June, whatever the time zone of the computer.
    expect(formatDate('2026-06-16T23:30:00Z')).toBe('17 juin 2026');
    expect(formatDateTime('2026-06-16T17:05:00Z')).toBe('16 juin 2026, 18:05');
    expect(formatDate('2026-12-16T10:00:00Z')).toBe('16 déc. 2026');
    expect(isToday('2026-12-17T09:00:00Z', new Date('2026-12-17T22:00:00Z'))).toBe(true);
    expect(isToday('2026-12-16T09:00:00Z', new Date('2026-12-17T22:00:00Z'))).toBe(false);
  });

  it('groups a Moroccan mobile number and leaves the others alone', () => {
    expect(formatPhone('+212661234567')).toBe('+212 661 234 567');
    expect(formatPhone('+33612345678')).toBe('+33612345678');
  });

  it('uses the singular for 0 and 1', () => {
    expect(count(0, 'compte', 'comptes')).toBe('0 compte');
    expect(count(1, 'compte', 'comptes')).toBe('1 compte');
    expect(count(57, 'compte', 'comptes')).toBe('57 comptes');
  });

  it('drops the e of « de » before a vowel', () => {
    expect(of('Amine Tazi')).toBe("d'Amine Tazi");
    expect(of('Imane Chraibi')).toBe("d'Imane Chraibi");
    expect(of('Karim Alaoui')).toBe('de Karim Alaoui');
  });

  it('lists roles in a fixed order', () => {
    expect(roles(['DRIVER', 'MEMBER'])).toBe('Membre, livreur');
    expect(roles(['ADMIN'])).toBe('Administrateur');
  });
});
