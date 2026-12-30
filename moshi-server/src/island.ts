// The island itself: who may come in, who is here, and passing on where they
// walk and what they say. What is said is passed on and forgotten.
import { DurableObject } from 'cloudflare:workers';
import { bearer, newCode, newKey, print, readCode, same, spoken } from './keys.ts';
import { FRIENDS, NAMES, OLDEST, VERSION, hear, isFriend, type As, type At, type Wear, type Who } from './words.ts';

export interface Env { ISLAND: DurableObjectNamespace<Island>; OWNER_KEY?: string }

/** What an open line remembers of its friend, so that the object may sleep between messages. */
type Line = { who: Who; key: string; at?: At; as?: As; wear?: Wear; n: number; since: number };

const DAY = 86_400_000;
const INVITED = 14 * DAY; // how long an invitation is good
const COMPUTERS = 2; // keys a friend may hold; a third puts out the oldest
const WRONG = 5, REST = 10 * 60_000; // so many wrong tries, and then a rest
const RATE = 25, BURST = 60; // messages a second
const SILENT = 70_000; // a game says "ping" every twenty seconds
export const REPLACED = 4001, CUT = 4003, NOISY = 4008, QUIET = 4009;

export class Island extends DurableObject<Env> {
  sql = this.ctx.storage.sql;
  constructor(ctx: DurableObjectState, env: Env) {
    super(ctx, env);
    ctx.setWebSocketAutoResponse(new WebSocketRequestResponsePair('ping', 'pong')); // answered without waking
    this.sql.exec(`CREATE TABLE IF NOT EXISTS invites (code TEXT PRIMARY KEY, who TEXT NOT NULL, until INTEGER NOT NULL);
      CREATE TABLE IF NOT EXISTS keys (key TEXT PRIMARY KEY, who TEXT NOT NULL, made INTEGER NOT NULL, seen INTEGER NOT NULL);
      CREATE TABLE IF NOT EXISTS tries (who TEXT PRIMARY KEY, n INTEGER NOT NULL, until INTEGER NOT NULL);`);
  }

  async fetch(req: Request): Promise<Response> {
    const { pathname } = new URL(req.url), no = (status: number, error: string, more = {}) => Response.json({ error, ...more }, { status });
    if (pathname === '/walk' ? req.headers.get('upgrade')?.toLowerCase() !== 'websocket' : pathname === '/hello' || pathname === '/owner/friends' ? req.method !== 'GET' : req.method !== 'POST') return no(405, 'not like that');
    // Read to the end before anything is answered: a half-read question breaks the line it came on.
    if (Number(req.headers.get('content-length') ?? 0) > 1000) return no(413, 'too long');
    let body: Record<string, unknown> = {};
    if (req.method === 'POST') try { const v = JSON.parse((await req.text()).slice(0, 1000)); if (v && typeof v === 'object') body = v; } catch { /* nothing in it */ }
    if (pathname === '/join') return this.join(req, body, no);
    if (pathname.startsWith('/owner/')) return this.owner(req, body, pathname, no);

    const key = bearer(req) && (await print('key', bearer(req)));
    const row = key ? this.sql.exec<{ who: string }>('SELECT who FROM keys WHERE key = ?', key).toArray()[0] : undefined;
    if (!row || !isFriend(row.who)) return no(401, 'no such key');
    const theirs = Number(req.headers.get('x-moshi') ?? 0);
    if (!(theirs >= OLDEST)) return no(426, 'too old', { v: VERSION });
    const now = Date.now();
    if (pathname === '/hello') return Response.json({ who: row.who, v: VERSION, now });

    // One friend, one body: whoever comes last is the one who is here.
    for (const ws of this.lines(row.who)) this.close(ws, REPLACED, 'came in somewhere else', false);
    const [theirsEnd, ours] = Object.values(new WebSocketPair());
    const line: Line = { who: row.who, key, n: BURST, since: now };
    this.ctx.acceptWebSocket(ours, [row.who]);
    ours.serializeAttachment(line);
    this.sql.exec('UPDATE keys SET seen = ? WHERE key = ?', now, key);
    ours.send(JSON.stringify({ t: 'here', you: row.who, v: VERSION, now, friends: this.lines().flatMap((ws) => { const l = this.line(ws); return !l || ws === ours || l.who === row.who ? [] : [{ who: l.who, at: l.at, as: l.as, wear: l.wear }]; }) }));
    this.tell({ t: 'came', who: row.who }, row.who);
    if ((await this.ctx.storage.getAlarm()) === null) await this.ctx.storage.setAlarm(now + 60_000);
    return new Response(null, { status: 101, webSocket: theirsEnd });
  }

  // ---- coming in
  async join(req: Request, body: Record<string, unknown>, no: (status: number, error: string, more?: object) => Response): Promise<Response> {
    const from = await print('from', req.headers.get('cf-connecting-ip') ?? 'near'), wait = this.resting(from);
    if (wait) return no(429, 'rest a while', { wait });
    const code = readCode(body.code), now = Date.now(), mark = code && (await print('code', code)), key = newKey(), keyMark = await print('key', key);
    const row = mark ? this.sql.exec<{ who: string; until: number }>('SELECT who, until FROM invites WHERE code = ?', mark).toArray()[0] : undefined;
    if (!row || row.until < now || !isFriend(row.who)) { this.wrong(from); return no(404, 'no such invitation', { wait: this.resting(from) }); }
    // Nothing is awaited from here on: a code opens the door once.
    this.sql.exec('DELETE FROM invites WHERE code = ?', mark);
    this.sql.exec('DELETE FROM tries WHERE who = ?', from);
    this.sql.exec('INSERT INTO keys (key, who, made, seen) VALUES (?, ?, ?, ?)', keyMark, row.who, now, now);
    for (const old of this.sql.exec<{ key: string }>('SELECT key FROM keys WHERE who = ? ORDER BY made DESC, rowid DESC LIMIT -1 OFFSET ?', row.who, COMPUTERS).toArray()) this.cut(old.key);
    return Response.json({ who: row.who, key });
  }
  resting(from: string): number {
    const r = this.sql.exec<{ n: number; until: number }>('SELECT n, until FROM tries WHERE who = ?', from).toArray()[0];
    return r && r.n >= WRONG && r.until > Date.now() ? Math.ceil((r.until - Date.now()) / 1000) : 0;
  }
  wrong(from: string): void {
    const now = Date.now();
    this.sql.exec('DELETE FROM tries WHERE until < ?', now);
    this.sql.exec('INSERT INTO tries (who, n, until) VALUES (?, 1, ?) ON CONFLICT (who) DO UPDATE SET n = n + 1, until = excluded.until', from, now + REST);
  }
  /** Puts out a key, and whoever is here with it. */
  cut(key: string): void {
    this.sql.exec('DELETE FROM keys WHERE key = ?', key);
    for (const ws of this.lines()) if (this.line(ws)?.key === key) this.close(ws, CUT, 'the key was put out');
  }

  // ---- the owner
  async owner(req: Request, body: Record<string, unknown>, path: string, no: (status: number, error: string, more?: object) => Response): Promise<Response> {
    if (!this.env.OWNER_KEY || this.env.OWNER_KEY.length < 16) return no(503, 'the owner has no key yet');
    const from = await print('from', `owner ${req.headers.get('cf-connecting-ip') ?? 'near'}`), wait = this.resting(from);
    if (wait) return no(429, 'rest a while', { wait });
    if (!(await same(bearer(req), this.env.OWNER_KEY))) { this.wrong(from); return no(401, 'not the owner'); }
    this.sql.exec('DELETE FROM tries WHERE who = ?', from);
    const now = Date.now();
    this.sql.exec('DELETE FROM invites WHERE until < ?', now);
    if (path === '/owner/friends') {
      const keys = this.sql.exec<{ who: string; n: number; seen: number }>('SELECT who, COUNT(*) AS n, MAX(seen) AS seen FROM keys GROUP BY who').toArray(), asked = this.sql.exec<{ who: string }>('SELECT DISTINCT who FROM invites').toArray().map((r) => r.who);
      return Response.json({ friends: FRIENDS.map((who) => ({ who, name: NAMES[who], here: this.lines(who).length > 0, computers: keys.find((k) => k.who === who)?.n ?? 0, seen: keys.find((k) => k.who === who)?.seen ?? 0, invited: asked.includes(who) })) });
    }
    const who = body.who;
    if (!isFriend(who)) return no(400, 'who?');
    if (path === '/owner/cut') for (const k of this.sql.exec<{ key: string }>('SELECT key FROM keys WHERE who = ?', who).toArray()) this.cut(k.key);
    this.sql.exec('DELETE FROM invites WHERE who = ?', who); // one letter to each friend at a time
    const code = newCode(), mark = await print('code', code);
    this.sql.exec('DELETE FROM invites WHERE who = ?', who);
    this.sql.exec('INSERT INTO invites (code, who, until) VALUES (?, ?, ?)', mark, who, now + INVITED);
    return Response.json({ who, name: NAMES[who], code: spoken(code), days: INVITED / DAY });
  }

  // ---- while they are here
  webSocketMessage(ws: WebSocket, raw: string | ArrayBuffer): void {
    const line = this.line(ws);
    if (!line) return;
    const now = Date.now();
    line.n = Math.min(BURST, line.n + ((now - line.since) / 1000) * RATE) - 1;
    line.since = now;
    if (line.n < 0) return this.close(ws, NOISY, 'too much at once');
    const m = typeof raw === 'string' ? hear(raw) : null;
    if (m?.t === 'at') line.at = m.at;
    if (m?.t === 'as') { if (m.as.act === 'ride' && line.who !== 'minjae') m.as.act = 'idle'; line.as = m.as; } // 요동이 carries 민재 and nobody else
    if (m?.t === 'wear') line.wear = m.wear;
    ws.serializeAttachment(line);
    if (m) this.tell({ ...m, who: line.who }, line.who);
  }
  webSocketClose(ws: WebSocket, code: number): void { this.close(ws, code >= 1000 && code < 5000 && ![1005, 1006, 1015].includes(code) ? code : 1000, ''); }
  webSocketError(ws: WebSocket): void { this.close(ws, 1011, ''); }

  line(ws: WebSocket): Line | null { try { return ws.deserializeAttachment() as Line | null; } catch { return null; } }
  lines(who?: Who): WebSocket[] { return this.ctx.getWebSockets(who).filter((ws) => ws.readyState === WebSocket.OPEN && this.line(ws)); }
  tell(m: object, but?: Who): void {
    const s = JSON.stringify(m);
    for (const ws of this.lines()) if (this.line(ws)?.who !== but) try { ws.send(s); } catch { /* it is on its way out */ }
  }
  /** Shuts one line. The others hear of it once, and only if the friend is really gone. */
  close(ws: WebSocket, code: number, why: string, say = true): void {
    const l = this.line(ws);
    if (l) ws.serializeAttachment(null);
    try { ws.close(code, why); } catch { /* shut already */ }
    if (l && say && !this.lines(l.who).length) this.tell({ t: 'gone', who: l.who }, l.who);
  }
  /** Once a minute while anybody is here: a computer that was switched off says no goodbye. */
  async alarm(): Promise<void> {
    const now = Date.now();
    for (const ws of this.lines()) {
      const heard = Math.max(this.line(ws)!.since, this.ctx.getWebSocketAutoResponseTimestamp(ws)?.getTime() ?? 0);
      if (now - heard > SILENT) this.close(ws, QUIET, 'not heard for a while');
    }
    if (this.lines().length) await this.ctx.storage.setAlarm(now + 60_000);
  }
}
