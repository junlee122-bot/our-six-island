// The closed village: what the old addresses answer, as the old pages understand it, and the page that is left.
import test from 'node:test';
import assert from 'node:assert/strict';
import { readdirSync, readFileSync } from 'node:fs';
import { closed, NOTE } from '../farewell/closed.js';

// What the old pages look for in an answer (app/lounge-maintenance.ts of the old game).
const maintenanceOf = (body) => (typeof body?.maintenance?.note === 'string' && body.maintenance.note.length <= 120 ? body.maintenance : null);

const ask = (body, init = {}) => {
  const text = typeof body === 'string' ? body : JSON.stringify(body);
  return closed(new Request('https://x.test/functions/v1/hohyeon-api', { method: 'POST', body: text, headers: { 'content-length': String(text.length) }, ...init }));
};

test('the status ping is answered with the notice, as the maintenance page asks it', async () => {
  const r = await ask({ op: 'status' });
  assert.equal(r.status, 200);
  assert.deepEqual(maintenanceOf(await r.json()), { note: NOTE });
  assert.equal(r.headers.get('access-control-allow-origin'), '*');
});
test('everything else is refused with the same notice, whatever it is', async () => {
  for (const body of [{ op: 'profile' }, { op: 'password', x: 'y'.repeat(5000) }, 'not json', 'null', '[]']) {
    const r = await ask(body);
    assert.equal(r.status, 503);
    const said = await r.json();
    assert.deepEqual(maintenanceOf(said), { note: NOTE });
    assert.equal(said.error, NOTE);
  }
  assert.equal((await closed(new Request('https://x.test/health'))).status, 503);
});
test('a browser may ask from another address', async () => {
  const r = await closed(new Request('https://x.test/', { method: 'OPTIONS' }));
  assert.equal(r.status, 204);
  for (const h of ['authorization', 'apikey', 'content-type', 'x-client-info']) assert.match(r.headers.get('access-control-allow-headers'), new RegExp(h));
});
test('the page that is left runs nothing and asks nothing of anyone', () => {
  const site = new URL('../farewell/site/', import.meta.url);
  const files = readdirSync(site);
  for (const name of ['index.html', '404.html']) {
    const page = readFileSync(new URL(name, site), 'utf8');
    assert.doesNotMatch(page, /<script|supabase|workers\.dev|\bon[a-z]+="/i);
    for (const [, at] of page.matchAll(/(?:src|href)="(?!#)([^"]+)"/g)) assert.ok(files.includes(at.replace('./', '')), at);
  }
  assert.match(readFileSync(new URL('index.html', site), 'utf8'), /<h1[^>]*>범타듀밸리2에서 만나요<\/h1>/);
});
