// A pretend place for parcels, on this computer only: what the real one would give out, and every way in which a line can let you down.
//   node godot-forge/release/shelf.mjs <folder> [port]
import { createReadStream, existsSync, statSync } from 'node:fs';
import { createServer, request } from 'node:http';
import { join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
export function shelf(dir, port = 0) {
  const me = { ill: '', asked: [], cut: 0, pass: '' }; // pass: only whoever shows this word is given anything
  const s = createServer((q, r) => {
    const m = /^\/(test|main)\/(?:(all|trial)\.json|packs\/([0-9a-f]{64})\.pck)$/.exec(q.url), range = /^bytes=(\d+)-(\d+)$/.exec(q.headers.range ?? ''); me.asked.push(q.url + (range ? ` ${range[1]}-${range[2]}` : ''));
    const f = m && join(dir, m[1], m[2] ? `${m[2]}.json` : `packs/${m[3]}.pck`);
    if (me.ill === 'down') return q.socket.destroy();
    if (me.pass && q.headers.authorization !== `Bearer ${me.pass}`) return r.writeHead(401).end();
    if (me.behind) { // the real place, behind this one
      const h = { ...q.headers }; delete h.host; const t = request(me.behind + q.url, { method: q.method, headers: h }, (o) => { r.writeHead(o.statusCode, o.headers); o.pipe(r); }); t.on('error', () => q.socket.destroy()); return t.end();
    }
    if (!f || !existsSync(f)) return r.writeHead(404).end();
    if (m[2]) { r.writeHead(200, { 'content-type': 'application/json', 'cache-control': 'no-store' }); return createReadStream(f).pipe(r); }
    const n = statSync(f).size, tag = `"${m[3]}"`;
    if (!range || me.ill === 'no ranges') { r.writeHead(200, { 'content-length': n, etag: tag }); return createReadStream(f).pipe(r); }
    const a = +range[1], b = Math.min(+range[2], n - 1);
    if (a >= n) return r.writeHead(416, { 'content-range': `bytes */${n}` }).end();
    if (me.cut > 0 && a > 0) { me.cut--; r.writeHead(206, { 'content-length': b - a + 1, 'content-range': `bytes ${a}-${b}/${n}` }); r.write(Buffer.alloc(10)); return setTimeout(() => q.socket.destroy(), 30); }
    if (me.ill === 'other piece') { r.writeHead(206, { 'content-length': b - a + 1, 'content-range': `bytes 0-${b - a}/${n}` }); return createReadStream(f, { start: 0, end: b - a }).pipe(r); }
    r.writeHead(206, { 'content-length': b - a + 1, 'content-range': `bytes ${a}-${b}/${n}`, etag: tag }); createReadStream(f, { start: a, end: b }).pipe(r);
  });
  return new Promise((done) => s.listen(port, '127.0.0.1', () => done(Object.assign(me, { url: `http://127.0.0.1:${s.address().port}`, stop: () => new Promise((x) => { s.closeAllConnections(); s.close(x); }) }))));
}
if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) { const s = await shelf(resolve(process.argv[2]), Number(process.argv[3] ?? 0)); console.log(s.url); }
