// The production bundle builds clean and works from any GitHub Pages sub-path.
import test from 'node:test';
import assert from 'node:assert/strict';
import { mkdtempSync, readdirSync, readFileSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { build } from 'vite';

test('production bundle', async (t) => {
  const root = fileURLToPath(new URL('..', import.meta.url));
  const outDir = mkdtempSync(join(tmpdir(), 'coal-street-'));
  t.after(() => rmSync(outDir, { recursive: true, force: true }));
  await build({ root, logLevel: 'error', build: { outDir, emptyOutDir: true } });

  const html = readFileSync(join(outDir, 'index.html'), 'utf8');
  const urls = [...html.matchAll(/(?:src|href)="([^"]+)"/g)].map((m) => m[1]).filter((u) => !u.startsWith('data:'));
  assert.ok(urls.some((u) => u.endsWith('.js')) && urls.some((u) => u.endsWith('.css')), 'script and stylesheet are linked');
  for (const url of urls) {
    assert.ok(url.startsWith('./'), `${url} must be relative`);
    assert.ok(readFileSync(join(outDir, url)).length > 0, `${url} exists`);
  }
  const js = readdirSync(join(outDir, 'assets')).filter((f) => f.endsWith('.js'));
  const code = js.map((f) => readFileSync(join(outDir, 'assets', f), 'utf8')).join('');
  assert.match(code, /You still have my snowblower/);
  assert.match(code, /EVOLVED: Coal-Town/);
});
