#!/usr/bin/env node
// Render a BookGo mockup to PNG (one per state) and check the DESIGN.md rules.
// Usage: node render.mjs docs/design/screens/M01-accueil.html [--width 412] [--text 2] [--check]
//   --width  screen width in px (default 360)
//   --text   text scale, 2 = system text at 200 %
//   --check  run the checks without writing PNGs
// Default pictures go to a folder named after the file, next to it. Other widths
// and scales are only for review, so they go to the system temp folder.
// Needs Node 22+ and Chrome (or set CHROME_PATH). Nothing leaves the machine.
import { spawn } from 'node:child_process';
import { existsSync, mkdtempSync, mkdirSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { basename, dirname, join, resolve } from 'node:path';
import { pathToFileURL } from 'node:url';

const args = process.argv.slice(2);
const option = (name, fallback) => {
  const i = args.indexOf(`--${name}`);
  return i < 0 ? fallback : Number(args[i + 1]);
};
const file = args.find((a) => a.endsWith('.html'));
if (!file || !existsSync(file)) {
  console.error('Usage: node render.mjs <screen.html> [--width 412] [--text 2] [--check]');
  process.exit(2);
}
const width = option('width', 360);
const text = option('text', 1);
const checkOnly = args.includes('--check');

const chrome = [
  process.env.CHROME_PATH,
  '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',
  '/Applications/Brave Browser.app/Contents/MacOS/Brave Browser',
  '/usr/bin/google-chrome',
  '/usr/bin/chromium',
].find((p) => p && existsSync(p));
if (!chrome) {
  console.error('Chrome not found. Set CHROME_PATH.');
  process.exit(2);
}

// Runs inside the page.
function inspect() {
  const parse = (c) => {
    const m = c.match(/[\d.]+/g).map(Number);
    return { rgb: m.slice(0, 3), a: m[3] ?? 1 };
  };
  const lum = (rgb) => {
    const [r, g, b] = rgb.map((v) => ((v /= 255) <= 0.03928 ? v / 12.92 : ((v + 0.055) / 1.055) ** 2.4));
    return 0.2126 * r + 0.7152 * g + 0.0722 * b;
  };
  const contrast = (a, b) => {
    const [x, y] = [lum(a), lum(b)].sort((m, n) => n - m);
    return (x + 0.05) / (y + 0.05);
  };
  const background = (el) => {
    for (let e = el; e; e = e.parentElement) {
      const c = parse(getComputedStyle(e).backgroundColor);
      if (c.a === 1) return c.rgb;
    }
    return [255, 255, 255];
  };
  const enums = /\b(AVAILABLE|RESERVED|BORROWED|UNAVAILABLE|PENDING|ACCEPTED|REJECTED|RETURNING|COMPLETED|CANCELLED|ASSIGNED|PICKED_UP|IN_TRANSIT|DELIVERED|FAILED|APPROVED|OPEN|RESOLVED|PAID|OUTBOUND|RETURN)\b/;

  return [...document.querySelectorAll('.screen')].map((screen) => {
    const issues = new Set();
    const box = screen.getBoundingClientRect();
    const name = (el) => `"${(el.getAttribute('aria-label') || el.textContent || el.className).trim().replace(/\s+/g, ' ').slice(0, 40)}"`;
    const visible = (el) => el.checkVisibility() && el.getBoundingClientRect().width > 0;
    const inScroller = (el) => {
      for (let e = el.parentElement; e && e !== screen; e = e.parentElement)
        if (/auto|scroll/.test(getComputedStyle(e).overflowX)) return true;
      return false;
    };

    const primary = [...screen.querySelectorAll('.btn-primary')].filter(visible);
    if (primary.length > 1) issues.add(`${primary.length} yellow buttons, expected 1 at most`);
    if (enums.test(screen.innerText)) issues.add(`technical status shown: ${screen.innerText.match(enums)[0]}`);

    for (const el of screen.querySelectorAll('*')) {
      if (!visible(el)) continue;
      const r = el.getBoundingClientRect();
      const s = getComputedStyle(el);
      if ((r.right > box.right + 1 || r.left < box.left - 1) && !inScroller(el) && !el.matches('.scroll-x'))
        issues.add(`goes past the screen edge: ${name(el)}`);
      if (el.matches('a, button, [role=button], [role=switch], .input') && (r.width < 47.5 || r.height < 47.5))
        issues.add(`touch area ${Math.round(r.width)}x${Math.round(r.height)}, expected 48x48: ${name(el)}`);
      if (el.matches('a, button') && !(el.innerText.trim() || el.getAttribute('aria-label')))
        issues.add(`no accessible name: ${el.outerHTML.slice(0, 60)}`);
      if (el.matches('img') && (!el.complete || !el.naturalWidth)) issues.add(`broken image: ${el.getAttribute('src')}`);

      const hasText = [...el.childNodes].some((n) => n.nodeType === 3 && n.textContent.trim());
      if (!hasText || el.closest('.scrim') === null && screen.querySelector('.scrim')) continue;
      if (el.scrollWidth > el.clientWidth + 1 && el.clientWidth > 0 && !el.matches('.clamp-1, .clamp-2'))
        issues.add(`text wider than its box: ${name(el)}`);
      if (parseFloat(s.fontSize) < 14) issues.add(`text under 14 px: ${name(el)}`);
      const ratio = contrast(parse(s.color).rgb, background(el));
      if (ratio < 4.5) issues.add(`contrast ${ratio.toFixed(1)}:1, expected 4.5:1: ${name(el)}`);
    }
    return {
      state: screen.dataset.state || 'normal',
      clip: { x: box.x + scrollX, y: box.y + scrollY, width: box.width, height: box.height },
      issues: [...issues],
    };
  });
}

const profile = mkdtempSync(join(tmpdir(), 'bookgo-render-'));
const browser = spawn(chrome, [
  '--headless=new', '--remote-debugging-port=0', `--user-data-dir=${profile}`,
  '--no-first-run', '--no-default-browser-check', '--allow-file-access-from-files', 'about:blank',
], { stdio: ['ignore', 'ignore', 'pipe'] });

let failed = false;
try {
  const endpoint = await new Promise((ok, ko) => {
    let log = '';
    const timer = setTimeout(() => ko(new Error(`Chrome did not start:\n${log}`)), 20000);
    browser.stderr.on('data', (d) => {
      log += d;
      const m = log.match(/ws:\/\/[^\s]+/);
      if (m) { clearTimeout(timer); ok(m[0]); }
    });
  });
  const port = new URL(endpoint).port;
  const targets = await (await fetch(`http://127.0.0.1:${port}/json`)).json();
  const ws = new WebSocket(targets.find((t) => t.type === 'page').webSocketDebuggerUrl);
  await new Promise((ok, ko) => { ws.onopen = ok; ws.onerror = ko; });

  let id = 0;
  const pending = new Map();
  const events = new Map();
  ws.onmessage = ({ data }) => {
    const m = JSON.parse(data);
    if (m.id) {
      const { ok, ko } = pending.get(m.id);
      pending.delete(m.id);
      m.error ? ko(new Error(m.error.message)) : ok(m.result);
    } else events.get(m.method)?.(m.params);
  };
  const send = (method, params = {}) => new Promise((ok, ko) => {
    pending.set(++id, { ok, ko });
    ws.send(JSON.stringify({ id, method, params }));
  });
  const evaluate = async (expression) => {
    const r = await send('Runtime.evaluate', { expression, awaitPromise: true, returnByValue: true });
    if (r.exceptionDetails) throw new Error(r.exceptionDetails.exception?.description ?? r.exceptionDetails.text);
    return r.result.value;
  };

  await send('Page.enable');
  await send('Emulation.setDeviceMetricsOverride', { width: 2400, height: 1000, deviceScaleFactor: 2, mobile: false });
  const loaded = new Promise((ok) => events.set('Page.loadEventFired', ok));
  await send('Page.navigate', { url: pathToFileURL(resolve(file)).href });
  await loaded;
  const fonts = await evaluate(`(async () => {
    document.documentElement.style.setProperty('--screen-w', '${width}px');
    document.documentElement.style.setProperty('--text-scale', '${text}');
    const r = await Promise.all(['16px Figtree', '24px MaterialIcons'].map((f) => document.fonts.load(f).catch(() => [])));
    await document.fonts.ready;
    await new Promise((ok) => requestAnimationFrame(() => requestAnimationFrame(ok)));
    return r.every((f) => f.length > 0);
  })()`);
  if (!fonts) throw new Error('Fonts did not load. The page must link _kit/bookgo.css.');

  const screens = await evaluate(`(${inspect})()`);
  if (!screens.length) throw new Error('No <section class="screen" data-state="..."> in the page.');

  const suffix = (width !== 360 ? `@${width}` : '') + (text !== 1 ? `@x${text}` : '');
  const name = basename(file, '.html');
  const outDir = suffix ? join(tmpdir(), 'bookgo-screens', name) : join(dirname(file), name);
  if (!checkOnly) mkdirSync(outDir, { recursive: true });
  for (const { state, clip, issues } of screens) {
    let target = '';
    if (!checkOnly) {
      target = join(outDir, `${state}${suffix}.png`);
      const shot = await send('Page.captureScreenshot', { format: 'png', captureBeyondViewport: true, clip: { ...clip, scale: 1 } });
      writeFileSync(target, Buffer.from(shot.data, 'base64'));
    }
    console.log(`${issues.length ? 'FIX' : 'OK '} ${state} ${target}`);
    for (const issue of issues) console.log(`     - ${issue}`);
    if (issues.length) failed = true;
  }
  ws.close();
} finally {
  const closed = new Promise((ok) => browser.once('exit', ok));
  browser.kill();
  await closed;
  rmSync(profile, { recursive: true, force: true, maxRetries: 5, retryDelay: 200 });
}
process.exit(failed ? 1 : 0);
