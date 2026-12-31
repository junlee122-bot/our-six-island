// The place where the parcels lie: private, and with nothing else in it. It gives them to whoever has a pass from the island (moshi-server/src/pass.ts) and
// knows nothing more: no friends, no keys, no pages, no backups; it has no way to the island and cannot be written to from outside.
// Everything is given out as it lies there and streamed, never held. What is asked for stands in a list of three shapes; nothing else is looked for.
import { bearer } from '../../moshi-server/src/keys.ts';
import { good, long } from '../../moshi-server/src/pass.ts';
interface Env { PARCELS: R2Bucket; STAGE?: string; PASS_KEY?: string }
const ONE = /^\/(test|main|local)\/((?:all|trial)\.json|packs\/([0-9a-f]{64})\.pck)$/, no = (status: number, error: string, more: HeadersInit = {}): Response => Response.json({ error }, { status, headers: { 'cache-control': 'no-store', ...more } });
/** One piece, or all of it (null) when it is asked for in a way we do not know. "none": there is nothing at that place. */
export function piece(h: string | null, size: number): { offset: number; length: number } | null | 'none' {
  const m = /^bytes=(\d{1,15})-(\d{0,15})$/.exec(h ?? '');
  if (!m) return null;
  const a = Number(m[1]), b = Math.min(m[2] ? Number(m[2]) : size - 1, size - 1);
  return a >= size ? 'none' : b < a ? null : { offset: a, length: b - a + 1 };
}
export default {
  async fetch(req: Request, env: Env): Promise<Response> {
    const { pathname } = new URL(req.url);
    if (pathname === '/health' && req.method === 'GET') return Response.json({ ok: long(env.PASS_KEY), stage: env.STAGE ?? '' });
    const m = ONE.exec(pathname);
    if (!m || m[1] !== env.STAGE) return no(404, 'nothing here');
    if (req.method !== 'GET') return no(405, 'not like that');
    if (!long(env.PASS_KEY)) return no(503, 'not open yet'); // rather shut than open to everybody
    if (!(await good(env.PASS_KEY, env.STAGE, bearer(req), Date.now()))) return no(401, 'no such pass');
    const name = pathname.slice(1);
    if (!m[3]) {
      const o = await env.PARCELS.get(name);
      return o ? new Response(o.body, { headers: { 'content-type': 'application/json', 'content-length': String(o.size), 'cache-control': 'no-store' } }) : no(404, 'nothing here');
    }
    const h = await env.PARCELS.head(name);
    if (!h) return no(404, 'nothing here');
    // A parcel is called after what is in it, so the name is the mark: whoever has the beginning of another gets the whole of this one.
    const etag = `"${m[3]}"`, from = req.headers.get('if-range'), p = from && from !== etag ? null : piece(req.headers.get('range'), h.size), head = { 'content-type': 'application/octet-stream', etag, 'accept-ranges': 'bytes', 'cache-control': 'private, no-store' };
    if (p === 'none') return no(416, 'not so long', { 'content-range': `bytes */${h.size}` });
    const o = await env.PARCELS.get(name, p ? { range: p, onlyIf: { etagMatches: h.etag } } : { onlyIf: { etagMatches: h.etag } });
    if (!o || !('body' in o)) return no(503, 'changed just now');
    return p ? new Response(o.body, { status: 206, headers: { ...head, 'content-length': String(p.length), 'content-range': `bytes ${p.offset}-${p.offset + p.length - 1}/${h.size}` } }) : new Response(o.body, { headers: { ...head, 'content-length': String(h.size) } });
  },
} satisfies ExportedHandler<Env>;
