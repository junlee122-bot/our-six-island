// Worker entry: answers CORS preflights itself and forwards hohyeon-api calls
// to the single Village object. The path mirrors Supabase
// (/functions/v1/hohyeon-api), so the client only swaps its base URL.
import { cors, jsonResponse } from './http.ts';
import type { Env } from './village.ts';
export { Village } from './village.ts';

/**
 * Placement for the one village: Asia-Pacific. Only the first get() of the
 * object counts (it never moves afterwards). 'apac-ne' (Northeast Asia) is
 * newer than our workers-types/workerd; see the design doc.
 */
const LOCATION_HINT: DurableObjectLocationHint = 'apac';
const VILLAGE_NAME = 'bumtadew-village';

export default {
  async fetch(req: Request, env: Env): Promise<Response> {
    const url = new URL(req.url);
    if (req.method === 'OPTIONS') return new Response(null, { status: 204, headers: cors });
    const requestId = crypto.randomUUID();
    if (url.pathname === '/health') {
      // colo: the data center that ran this Worker (near the caller).
      const colo = (req as { cf?: { colo?: unknown } }).cf?.colo ?? null;
      if (url.searchParams.get('where') !== '1') return jsonResponse({ ok: true, colo }, 200, requestId);
      // ?where=1 also asks the village object where it lives (one DO request).
      const stub = env.VILLAGE.get(env.VILLAGE.idFromName(VILLAGE_NAME), { locationHint: LOCATION_HINT });
      let village: unknown = null;
      try {
        village = await (await stub.fetch('https://village/where')).json();
      } catch (e) {
        village = { error: e instanceof Error ? e.message : String(e) };
      }
      return jsonResponse({ ok: true, colo, village }, 200, requestId);
    }
    const ws = url.pathname === '/functions/v1/hohyeon-api/ws';
    if (url.pathname !== '/functions/v1/hohyeon-api' && url.pathname !== '/hohyeon-api' && !ws)
      return jsonResponse({ error: '지원하지 않는 요청입니다.' }, 404, requestId);
    const stub = env.VILLAGE.get(env.VILLAGE.idFromName(VILLAGE_NAME), { locationHint: LOCATION_HINT });
    // WebSocket (server M2): the upgrade goes to the object untouched.
    if (ws) {
      if (req.headers.get('Upgrade')?.toLowerCase() !== 'websocket')
        return jsonResponse({ error: '지원하지 않는 요청입니다.' }, 426, requestId);
      return stub.fetch(req);
    }
    const headers = new Headers(req.headers);
    headers.set('x-request-id', requestId);
    return stub.fetch(new Request(req.url, { method: req.method, headers, body: req.body }));
  },
} satisfies ExportedHandler<Env>;
