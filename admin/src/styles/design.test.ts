import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { describe, expect, it } from 'vitest';

// The design rules of the admin: the same tokens as the mobile app and the mockups, and no raw color
// outside them (DESIGN.md, sections 6 and 12).
const admin = resolve(__dirname, '..', '..');
const read = (path: string) => readFileSync(resolve(admin, path), 'utf8');

describe('design rules', () => {
  it('uses the tokens of the mockup kit, unchanged', () => {
    expect(read('src/styles/tokens.css')).toBe(read('../docs/design/screens/_kit/tokens.css'));
  });

  it('takes every color from a token', () => {
    const css = read('src/styles/app.css');
    // The two shades of the text color « Primary » (#252A34) are the veil and the lines of the mockups.
    const allowed = new Set(['rgb(37 42 52 / .08)', 'rgb(37 42 52 / .48)']);
    const raw = [...css.matchAll(/#[0-9a-f]{3,8}\b|rgba?\([^)]*\)/gi)].map((match) => match[0]);
    expect(raw.filter((value) => !allowed.has(value))).toEqual([]);
  });
});
