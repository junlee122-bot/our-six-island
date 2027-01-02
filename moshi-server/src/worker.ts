// The door of 모시모시 섬. There is one island and one object that is it;
// everything but the owner's page is answered there.
import { page } from './owner.ts';
import { bearer } from './keys.ts';
import { VERSION } from './words.ts';
import { failed, keep, prune, vouch } from './copies.ts';
import type { Env } from './island.ts';
export { Island } from './island.ts';

// Only the very first call decides where the island lives, and it never moves again: near Seoul and Tokyo.
const PLACE = 'apac-ne' as DurableObjectLocationHint;
const the = (env: Env) => env.ISLAND.get(env.ISLAND.idFromName('moshi'), { locationHint: PLACE });
const WITH_KEY = ['/hello', '/walk', '/book', '/homes', '/isle', '/did', '/post', '/town', '/life', '/gift', '/parcel', '/photo'], OWNERS = ['/owner/friends', '/owner/invite', '/owner/cut', '/owner/olds', '/owner/turn', '/owner/backup', '/owner/vouch', '/owner/export', '/owner/import', '/owner/release', '/owner/live'];

export default {
  async fetch(req: Request, env: Env): Promise<Response> {
    const { pathname } = new URL(req.url), no = (status: number, error: string) => Response.json({ error }, { status });
    if (req.method === 'GET' && pathname === '/owner') return page(env.STAGE ?? '');
    if (req.method === 'GET' && pathname === '/health') return Response.json({ ok: true, v: VERSION, stage: env.STAGE ?? '', build: env.BUILD ?? '', commit: env.COMMIT ?? '' }); // does not wake the island
    if (!['/join', '/pass'].includes(pathname) && !WITH_KEY.includes(pathname) && !OWNERS.includes(pathname)) return no(404, 'nothing here');
    // A browser always says where it comes from; the game never does. Only the owner's own page may ask from a browser.
    const from = req.headers.get('origin');
    if (from && from !== new URL(req.url).origin) return no(403, 'not from there');
    if ((WITH_KEY.includes(pathname) || pathname === '/pass' && req.headers.has('authorization')) && bearer(req).length !== 43) return no(401, 'no such key'); // knockers without any key never reach the island
    try { return await the(env).fetch(req); } catch (e) { console.error('the island did not answer', e instanceof Error ? e.message : e); return no(503, 'the island is resting'); }
  },
  /** Every night, 05:20 in Seoul: a copy into the bucket, read back and compared; only then are the oldest thrown out.
   *  When it fails it is tried again, and if that is no good either Cloudflare shows the night as failed and the owner's page says so. */
  async scheduled(event: ScheduledController, env: Env): Promise<void> {
    if (!env.BACKUPS) throw new Error('there is no bucket for the copies');
    const night = `nightly/${new Date(event.scheduledTime + 9 * 3600_000).toISOString().slice(0, 10)}`;
    for (let n = 1; ; n++) try { await keep(env.BACKUPS, night, await the(env).dump()); break; } catch (e) {
      console.error(`the night's copy, try ${n}:`, e instanceof Error ? e.message : e);
      if (n === 3) { await failed(env.BACKUPS, Date.now(), e instanceof Error ? e.message : String(e)); throw e; }
      await new Promise((r) => setTimeout(r, n * 5000));
    }
    const seen = await vouch(env.BACKUPS, event.scheduledTime); // what an older island left is looked through before anything is thrown out
    if (seen.good.length + seen.doubtful.length) console.log(`older copies: ${seen.good.length} are whole, ${seen.doubtful.length} are not and stay as they are, ${seen.left} to go`);
    const gone = await prune(env.BACKUPS, event.scheduledTime);
    console.log(`the night's copy is kept; ${gone} old ones thrown out`);
  },
} satisfies ExportedHandler<Env>;
