// Renders compose.html into WAV stems (assets/music) and extra effects (assets/sfx).
// Needs Playwright and a Chromium build:
//   PWROOT="$(npm root -g)/@playwright/cli/node_modules" EXE=<chrome-headless-shell> node tools/audio/render.mjs
import { createRequire } from 'module';
import fs from 'fs';
import path from 'path';
import { fileURLToPath } from 'url';
const here = path.dirname(fileURLToPath(import.meta.url));
const root = path.resolve(here, '../..');
const require = createRequire(process.env.PWROOT + '/');
const { chromium } = require('playwright-core');

function wav(f, sr) {
  const n = f.length, b = Buffer.alloc(44 + n * 2);
  b.write('RIFF', 0); b.writeUInt32LE(36 + n * 2, 4); b.write('WAVEfmt ', 8); b.writeUInt32LE(16, 16); b.writeUInt16LE(1, 20); b.writeUInt16LE(1, 22);
  b.writeUInt32LE(sr, 24); b.writeUInt32LE(sr * 2, 28); b.writeUInt16LE(2, 32); b.writeUInt16LE(16, 34); b.write('data', 36); b.writeUInt32LE(n * 2, 40);
  for (let i = 0; i < n; i++) b.writeInt16LE(Math.max(-32768, Math.min(32767, Math.round(f[i] * 32767))), 44 + i * 2);
  return b;
}
const peak = a => a.reduce((m, v) => Math.max(m, Math.abs(v)), 0);

const browser = await chromium.launch({ executablePath: process.env.EXE });
const page = await browser.newPage();
const errs = []; page.on('pageerror', e => errs.push(e.message));
await page.goto('file://' + path.join(here, 'compose.html'));
const sr = await page.evaluate(() => window.SR);
const only = process.env.ONLY ? process.env.ONLY.split(',') : null;  // ONLY=a,b renders just those tracks (and no effects)
for (const name of (await page.evaluate(() => window.TRACK_NAMES)).filter(n => !only || only.includes(n))) {
  const base = await page.evaluate(n => window.renderStem(n, 'base'), name);
  const top = await page.evaluate(n => window.renderStem(n, 'top'), name);
  const k = 0.85 / Math.max(1e-6, peak(base.map((v, i) => v + top[i])));  // one gain for both stems keeps their balance
  fs.writeFileSync(path.join(root, 'assets/music', `${name}_base.wav`), wav(base.map(v => v * k), sr));
  fs.writeFileSync(path.join(root, 'assets/music', `${name}_top.wav`), wav(top.map(v => v * k), sr));
  console.log(name, (base.length / sr).toFixed(1) + 's', 'gain', k.toFixed(2));
}
for (const name of only ? [] : await page.evaluate(() => window.FX_NAMES)) {
  let f = await page.evaluate(n => window.renderFx(n), name);
  let end = f.length; while (end > 1 && Math.abs(f[end - 1]) < 1e-4) end--;
  f = f.slice(0, Math.max(end, 200));
  const k = 0.7 / Math.max(1e-6, peak(f));
  fs.writeFileSync(path.join(root, 'assets/sfx', `${name}.wav`), wav(f.map(v => v * k), sr));
}
console.log('errors', JSON.stringify(errs));
await browser.close();
