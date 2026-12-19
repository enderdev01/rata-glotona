// Renders the character sheets from gen.html and writes them to ../../assets/sprites/ (or to the folder given).
//   node export.mjs [out_dir]
// Each sheet is one row of right-facing frames in SpriteMeta order, plus _w (white silhouette, for hit flashes)
// and _e (outline only, for the rim light that shows enemies in the dark).
import { createRequire } from 'module';
import { execSync } from 'child_process';
import { writeFileSync, mkdirSync, readdirSync, existsSync } from 'fs';
import os from 'os';
import { fileURLToPath, pathToFileURL } from 'url';
import path from 'path';

const here = path.dirname(fileURLToPath(import.meta.url));
const require = createRequire(path.join(execSync('npm root -g').toString().trim(), '@playwright/cli/node_modules/'));
const { chromium } = require('playwright');
const out = path.resolve(process.argv[2] || path.join(here, '../../assets/sprites'));
mkdirSync(out, { recursive: true });

// use whichever headless shell is installed, even if it is not the exact build this playwright expects
const cache = path.join(os.homedir(), 'Library/Caches/ms-playwright');
const shell = existsSync(cache) ? readdirSync(cache).filter((d) => d.startsWith('chromium_headless_shell-')).sort().pop() : null;
const exe = shell && path.join(cache, shell, 'chrome-headless-shell-mac-arm64/chrome-headless-shell');
const browser = await chromium.launch(exe && existsSync(exe) ? { executablePath: exe } : {});
const page = await browser.newPage();
page.on('pageerror', (e) => { console.error(e); process.exit(1); });
await page.goto(pathToFileURL(path.join(here, 'gen.html')).href);
const sheets = await page.evaluate(() => window.exportSheets());
for (const [name, url] of Object.entries(sheets)) {
	writeFileSync(path.join(out, name + '.png'), Buffer.from(url.split(',')[1], 'base64'));
}
console.log(`${Object.keys(sheets).length} sheets -> ${out}`);
await browser.close();
