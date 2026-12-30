// The door of 모시모시 섬. There is one island and one object that is it;
// everything but the owner's page is answered there.
import { page } from './owner.ts';
import { bearer } from './keys.ts';
import { VERSION } from './words.ts';
import type { Env } from './island.ts';
export { Island } from './island.ts';

// Only the very first call decides where the island lives, and it never moves again: near Seoul and Tokyo.
const PLACE = 'apac-ne' as DurableObjectLocationHint;
const the = (env: Env) => env.ISLAND.get(env.ISLAND.idFromName('moshi'), { locationHint: PLACE });
const WITH_KEY = ['/hello', '/walk', '/book'], OWNERS = ['/owner/friends', '/owner/invite', '/owner/cut', '/owner/olds', '/owner/turn', '/owner/backup', '/owner/export', '/owner/import'];
const KEPT = 60; // days a night's copy stays in the bucket

/** One copy of everything, in a store that has nothing to do with the island itself. */
export async function copy(env: Env, name: string): Promise<boolean> {
  if (!env.BACKUPS) return false;
  await env.BACKUPS.put(`${name}.json`, await the(env).dump(), { httpMetadata: { contentType: 'application/json' } });
  return true;
}

export default {
  async fetch(req: Request, env: Env): Promise<Response> {
    const { pathname } = new URL(req.url), no = (status: number, error: string) => Response.json({ error }, { status });
    if (req.method === 'GET' && pathname === '/owner') return page(env.STAGE ?? '');
    if (req.method === 'GET' && pathname === '/health') return Response.json({ ok: true, v: VERSION, stage: env.STAGE ?? '' }); // does not wake the island
    if (pathname !== '/join' && !WITH_KEY.includes(pathname) && !OWNERS.includes(pathname)) return no(404, 'nothing here');
    // A browser always says where it comes from; the game never does. Only the owner's own page may ask from a browser.
    const from = req.headers.get('origin');
    if (from && from !== new URL(req.url).origin) return no(403, 'not from there');
    if (WITH_KEY.includes(pathname) && bearer(req).length !== 43) return no(401, 'no such key'); // knockers without any key never reach the island
    try { return await the(env).fetch(req); } catch (e) { console.error('the island did not answer', e instanceof Error ? e.message : e); return no(503, 'the island is resting'); }
  },
  /** Every night, 05:20 in Seoul: a copy into the bucket, and the oldest thrown out. */
  async scheduled(event: ScheduledController, env: Env): Promise<void> {
    if (!env.BACKUPS) return;
    await copy(env, `nightly/${new Date(event.scheduledTime + 9 * 3600_000).toISOString().slice(0, 10)}`);
    const old = (await env.BACKUPS.list({ prefix: 'nightly/' })).objects.filter((o) => event.scheduledTime - o.uploaded.getTime() > KEPT * 86_400_000);
    if (old.length) await env.BACKUPS.delete(old.map((o) => o.key));
  },
} satisfies ExportedHandler<Env>;
