// The door of 모시모시 섬. There is one island and one object that is it;
// everything but the owner's page is answered there.
import { page } from './owner.ts';
import type { Env } from './island.ts';
export { Island } from './island.ts';

const PLACE: DurableObjectLocationHint = 'apac'; // only the very first call decides where the island lives

export default {
  async fetch(req: Request, env: Env): Promise<Response> {
    const { pathname } = new URL(req.url);
    if (req.method === 'GET' && pathname === '/owner') return page();
    if (!['/join', '/hello', '/walk', '/owner/friends', '/owner/invite', '/owner/cut'].includes(pathname)) return Response.json({ error: 'nothing here' }, { status: 404 });
    // A browser always says where it comes from; the game never does. Only the owner's own page may ask from a browser.
    const from = req.headers.get('origin');
    if (from && from !== new URL(req.url).origin) return Response.json({ error: 'not from there' }, { status: 403 });
    const island = env.ISLAND.get(env.ISLAND.idFromName('moshi'), { locationHint: PLACE });
    return island.fetch(req);
  },
} satisfies ExportedHandler<Env>;
