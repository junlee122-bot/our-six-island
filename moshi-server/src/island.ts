// The island itself: who may come in, who is here, and passing on where they
// walk and what they say, and keeping each friend's page. What is said is passed on and forgotten.
import { DurableObject } from 'cloudflare:workers';
import { Books, LONGEST, bare, dump, putBack, sound, whole } from './books.ts';
import { routeChat, type ChatSeat } from './chat.ts';
import { health, keep, vouch } from './copies.ts';
import { home } from './homes.ts';
import { Ledger, dayOf } from './ledger.ts';
import { Museum } from './museum.ts';
import { give, long } from './pass.ts';
import { Parcels } from './parcel.ts';
import { COUNT, Photos } from './photos.ts';
import { Post } from './post.ts';
import { Release } from './release.ts';
import { Shared } from './shared.ts';
import { Life } from './life.ts';
import { Town } from './town.ts';
import { bearer, newCode, newKey, print, readCode, same, spoken } from './keys.ts';
import { FRIENDS, NAMES, VERSION, hear, isFriend, theirs, type How, type Wear, type Who } from './words.ts';

export interface Env { ISLAND: DurableObjectNamespace<Island>; OWNER_KEY?: string; STAGE?: string; BUILD?: string; COMMIT?: string; BACKUPS?: R2Bucket; ISLE?: string; CLOCK?: string; PRACTICE?: string; PASS_KEY?: string }

/** What an open line remembers of its friend, so that the object may sleep between messages. */
type Line = ChatSeat & { key: string; wear?: Wear; how?: How; n: number; since: number };

const DAY = 86_400_000;
const INVITED = 14 * DAY; // how long an invitation is good
const COMPUTERS = 2; // keys a friend may hold; a third puts out the oldest
const WRONG = 5, REST = 10 * 60_000; // so many wrong tries, and then a rest
const RATE = 25, BURST = 60; // messages a second
const SILENT = 28_000, LOOK = 15_000; // a game says "ping" every eight seconds; how often we look for those who no longer do
const GATHER = 70; // ms: where everybody walks is told together, not one step at a time
export const REPLACED = 4001, CUT = 4003, NOISY = 4008, QUIET = 4009, TURNED = 4010;

export class Island extends DurableObject<Env> {
  sql = this.ctx.storage.sql;
  books = new Books(this.sql);
  ledger = new Ledger(this.sql);
  release = new Release(this.sql);
  shared = new Shared(this.sql);
  town = new Town(this.sql);
  life = new Life(this.sql);
  post = new Post(this.sql);
  museum = new Museum(this.sql);
  parcels = new Parcels(this.sql);
  photos = new Photos(this.sql);
  /** What o'clock it is. Only on an island of one's own computer may a check set the clock forward or back. */
  now(): number { return Date.now() + (this.env.STAGE === 'local' || this.env.PRACTICE === 'yes' ? Number(this.env.CLOCK ?? 0) || 0 : 0); }
  /** Goes up with every piece of news that everybody is told. An answer to one friend can arrive after news that is younger than it; by this the game knows. */
  turn = Date.now();
  moved = new Set<WebSocket>();
  constructor(ctx: DurableObjectState, env: Env) {
    super(ctx, env);
    ctx.setWebSocketAutoResponse(new WebSocketRequestResponsePair('ping', 'pong')); // answered without waking
    this.sql.exec(`CREATE TABLE IF NOT EXISTS invites (code TEXT PRIMARY KEY, who TEXT NOT NULL, until INTEGER NOT NULL);
      CREATE TABLE IF NOT EXISTS keys (key TEXT PRIMARY KEY, who TEXT NOT NULL, made INTEGER NOT NULL, seen INTEGER NOT NULL);
      CREATE TABLE IF NOT EXISTS tries (who TEXT PRIMARY KEY, n INTEGER NOT NULL, until INTEGER NOT NULL);
      CREATE TABLE IF NOT EXISTS days (day TEXT NOT NULL, k TEXT NOT NULL, n INTEGER NOT NULL, PRIMARY KEY (day, k));`);
    this.begin();
  }

  /** A new island where nobody has been yet, if it was made to begin with a few. On any other the setting does nothing. */
  begin(): void {
    if (this.env.ISLE === 'few' && bare(this.sql)) this.ctx.storage.transactionSync(() => this.ledger.open(Date.now()));
    this.ctx.storage.transactionSync(() => this.museum.open(Date.now()));
  }

  async fetch(req: Request): Promise<Response> {
    const { pathname } = new URL(req.url), no = (status: number, error: string, more = {}) => Response.json({ error, ...more }, { status });
    if (pathname === '/walk' ? req.headers.get('upgrade')?.toLowerCase() !== 'websocket' : pathname === '/book' ? !['GET', 'PUT'].includes(req.method) : ['/hello', '/homes', '/owner/friends', '/owner/olds', '/owner/export'].includes(pathname) ? req.method !== 'GET' : req.method !== 'POST') return no(405, 'not like that');
    // Read to the end before anything is answered: a half-read question breaks the line it came on.
    const text = req.method === 'POST' || req.method === 'PUT' ? await all(req, pathname === '/book' ? LONGEST * 3 : pathname === '/owner/import' ? 24 << 20 : 1000) : '';
    if (text === null) return no(413, 'too long');
    let body: Record<string, unknown> = {};
    if (text) try { const v = JSON.parse(text); if (v && typeof v === 'object') body = v; } catch { /* nothing in it */ }
    if (pathname === '/pass') return this.pass(req, body, no); // for every game, and the oldest most of all
    // Whether this game is still good comes before everything else: a letter is not opened by one that cannot come in with it.
    if (!pathname.startsWith('/owner/')) { const old = this.release.refuse(req, pathname, this.ledger.few(), Date.now()); if (old) return no(426, 'too old', old); }
    if (pathname === '/join') return this.join(req, body, no);
    if (pathname.startsWith('/owner/')) return this.owner(req, body, pathname, no);

    const key = bearer(req) && (await print('key', bearer(req)));
    const row = key ? this.sql.exec<{ who: string }>('SELECT who FROM keys WHERE key = ?', key).toArray()[0] : undefined;
    if (!row || !isFriend(row.who)) return no(401, 'no such key');
    const now = Date.now();
    if (pathname === '/hello') return Response.json({ who: row.who, v: VERSION, now: this.now(), build: this.env.BUILD ?? '', release: this.release.rule(), live: this.release.live() });
    if (pathname === '/homes') return Response.json({ homes: FRIENDS.flatMap((w) => { const b = w === row.who ? undefined : this.books.read(w); return b ? [{ who: w, rev: b.rev, home: home(b.page, w) }] : []; }) });
    if (pathname === '/isle') {
      const { id, folk } = body;
      if (typeof id !== 'string' || !/^[\w-]{8,64}$/.test(id) || typeof folk !== 'string') return no(400, 'who?');
      const before = JSON.stringify(this.ledger.state(now)), why = this.ctx.storage.transactionSync(() => this.ledger.ask(row.who as Who, id, folk, this.books.read(row.who as Who)?.page, now)), isle = this.ledger.state(now);
      if (JSON.stringify(isle) !== before) this.tell({ t: 'isle', isle, turn: ++this.turn });
      return why ? no(409, why, { isle, turn: this.turn }) : Response.json({ isle, turn: this.turn });
    }
    if (pathname === '/did') { // something done together, by whoever stands on the island
      const { id, k, v } = body, at = this.now();
      if (![id, k, v].every((q) => typeof q === 'string' && q.length < 40)) return no(400, 'what?');
      if (!this.lines(row.who).length) return no(409, 'not here');
      const before = JSON.stringify(this.shared.state(at)), why = this.ctx.storage.transactionSync(() => this.shared.do(row.who as Who, id as string, k as string, v as string, at)), shared = this.shared.state(at);
      if (JSON.stringify(shared) !== before) this.tell({ t: 'shared', shared, turn: ++this.turn });
      return why ? no(409, why, { shared, turn: this.turn }) : Response.json({ shared, turn: this.turn });
    }
    if (pathname === '/town') { // two of the residents have met: said by whoever stands on the island and nobody else
      if (!this.lines(row.who).length) return no(409, 'not here');
      const at = this.now(), before = JSON.stringify(this.town.state(at)), why = this.ctx.storage.transactionSync(() => this.town.do(body, at)), town = this.town.state(at);
      if (JSON.stringify(town) !== before) this.tell({ t: 'town', town, turn: ++this.turn });
      return why ? no(409, why, { town, turn: this.turn }) : Response.json({ town, turn: this.turn });
    }
    if (pathname === '/life') { // something has come of what a resident does for its own sake
      if (!this.lines(row.who).length) return no(409, 'not here');
      const at = this.now(), before = JSON.stringify(this.life.state(at)), why = this.ctx.storage.transactionSync(() => this.life.do(body, at)), life = this.life.state(at);
      if (JSON.stringify(life) !== before) this.tell({ t: 'life', life, turn: ++this.turn });
      return why ? no(409, why, { life, turn: this.turn }) : Response.json({ life, turn: this.turn });
    }
    if (pathname === '/gift') { // for the museum: it is on their page already, and in nobody's bag
      const who = row.who, page = this.books.read(who)?.page, tab = Number.isSafeInteger(body.tab) ? body.tab as number : -1; // a game that keeps a tab has a line of it, as of everything else that goes out of a bag for good
      const before = JSON.stringify(this.museum.state()), g = this.ctx.storage.transactionSync(() => {
        const o = this.museum.give(who, body.id, page, now);
        if ('got' in o && o.got.length && tab >= 0) this.parcels.line(who, body.id as string, o.got.map((k) => [k, -1, []]), 0, now);
        return o;
      }), museum = this.museum.state();
      if (JSON.stringify(museum) !== before) this.tell({ t: 'museum', museum, turn: ++this.turn });
      return 'why' in g ? no(409, g.why, { museum, turn: this.turn }) : Response.json({ ...g, museum, turn: this.turn, ...(tab >= 0 ? { lines: this.parcels.after(who, tab) } : {}) });
    }
    if (pathname === '/post') { // letters between two friends: each is told their own side of it, and nobody else anything
      if (!this.lines(row.who).length) return no(409, 'not here');
      const at = this.now(), who = row.who, here = FRIENDS.filter((w) => this.lines(w).length), was = here.map((w) => JSON.stringify(this.post.state(w, at)));
      const why = this.ctx.storage.transactionSync(() => this.post.do(who, body, at, here));
      this.mail(at, here.filter((w, i) => JSON.stringify(this.post.state(w, at)) !== was[i]));
      const post = this.post.state(who, at);
      return why ? no(409, why, { post, turn: this.turn }) : Response.json({ post, turn: this.turn });
    }
    if (pathname === '/parcel') { // from friend to friend: each is told their own side of it
      if (!this.lines(row.who).some((ws) => this.line(ws)?.key === key)) return no(409, 'not here');
      const who = row.who, was = this.told(), tab = Number.isSafeInteger(body.tab) ? body.tab as number : Number.MAX_SAFE_INTEGER;
      const why = this.ctx.storage.transactionSync(() => this.parcels.do(who, body, { page: (w) => this.books.read(w)?.page, known: (w) => this.lines(w).length > 0 || this.sql.exec('SELECT key FROM keys WHERE who = ? LIMIT 1', w).toArray().length > 0 || this.books.when(w).rev > 0, here: (w) => this.lines(w).length > 0 }, now));
      this.parcel_to(was);
      const all = { parcel: this.parcels.state(who), lines: this.parcels.after(who, tab), turn: this.turn };
      return why ? no(409, why, all) : Response.json(all);
    }
    if (pathname === '/photo') { // in the hall: a picture, the wall, and what is pinned to it. Nobody's page has anything to do with it
      if (!this.lines(row.who).some((ws) => this.line(ws)?.key === key)) return no(409, 'not here');
      const who = row.who, was = this.seen(), my = this.lines(who).map((ws) => this.line(ws)?.at?.p)[0];
      const why = this.ctx.storage.transactionSync(() => this.photos.do(who, body, now, (w) => this.lines(w).some((ws) => { const p = this.line(ws)?.at?.p; return !!p && !!my && Math.hypot(p[0] - my[0], p[2] - my[2]) < 16; })));
      this.show(was);
      if (body.k === 'snap' && !why) setTimeout(() => this.develop(), COUNT + 30);
      return why ? no(409, why) : Response.json({ ok: true }); // how it stands now each of them hears on their own line, and this one too
    }
    if (pathname === '/book') return this.book(req, body, row.who, key as string, no);

    this.wake(now);
    // One friend, one body: whoever comes last is the one who is here.
    for (const ws of this.lines(row.who)) this.close(ws, REPLACED, 'came in somewhere else', false);
    const [theirsEnd, ours] = Object.values(new WebSocketPair());
    const line: Line = { who: row.who, key, n: BURST, since: now };
    this.ctx.acceptWebSocket(ours, [row.who]);
    ours.serializeAttachment(line);
    this.sql.exec('UPDATE keys SET seen = ? WHERE key = ?', now, key);
    ours.send(JSON.stringify({ t: 'here', chat: 2, you: row.who, v: VERSION, now: this.now(), turn: this.turn, isle: this.ledger.state(now), shared: this.shared.state(this.now()), town: this.town.state(this.now()), life: this.life.state(this.now()), post: this.post.state(row.who, this.now()), parcel: this.parcels.state(row.who), photos: this.photos.state(row.who, now), museum: this.museum.state(), release: this.release.rule(), live: this.release.live(), friends: this.lines().flatMap((ws) => { const l = this.line(ws); return !l || ws === ours || l.who === row.who ? [] : [{ who: l.who, at: l.at, as: l.as, wear: l.wear }]; }) }));
    this.tell({ t: 'came', who: row.who }, row.who);
    this.count('in');
    if ((await this.ctx.storage.getAlarm()) === null) await this.ctx.storage.setAlarm(now + LOOK);
    return new Response(null, { status: 101, webSocket: theirsEnd });
  }

  /** How it stood with everybody's parcels; and those for whom it stands otherwise now hear of it. */
  told(): Map<Who, string> { return new Map(FRIENDS.filter((w) => this.lines(w).length).map((w) => [w, JSON.stringify(this.parcels.state(w))])); }
  parcel_to(was: Map<Who, string>): void {
    const l = [...was].filter(([w, s]) => JSON.stringify(this.parcels.state(w)) !== s).map(([w]) => w);
    if (l.length) this.turn++;
    for (const w of l) for (const ws of this.lines(w)) try { ws.send(JSON.stringify({ t: 'parcel', parcel: this.parcels.state(w), turn: this.turn })); } catch { /* it is on its way out */ }
  }
  /** The same of pictures; only the part that is otherwise is said again. */
  seen(): Map<Who, Record<string, string>> { const now = Date.now(); return new Map(FRIENDS.filter((w) => this.lines(w).length).map((w) => [w, Object.fromEntries(Object.entries(this.photos.state(w, now)).map(([k, v]) => [k, JSON.stringify(v)]))])); }
  show(was: Map<Who, Record<string, string>>): void {
    const now = this.seen(); let any = false;
    for (const [w, s] of now) {
      const l = Object.keys(s).filter((k) => s[k] !== was.get(w)?.[k]);
      if (!l.length) continue;
      if (!any) { any = true; this.turn++; }
      for (const ws of this.lines(w)) try { ws.send(`{"t":"photos","turn":${this.turn},"photos":{${l.map((k) => `"${k}":${s[k]}`).join()}}}`); } catch { /* it is on its way out */ }
    }
  }
  develop(gone?: Who): void { const was = this.seen(); if (this.ctx.storage.transactionSync(() => this.photos.quiet(Date.now(), gone))) this.show(was); }
  /** What each of them has in their own box. */
  mail(at: number, to: Who[]): void { if (to.length) this.turn++; for (const w of to) for (const ws of this.lines(w)) try { ws.send(JSON.stringify({ t: 'post', post: this.post.state(w, at), turn: this.turn })); } catch { /* it is on its way out */ } }
  /** Somebody is on the island today. If a neighbour has come with it, those who are here are told. */
  wake(now: number): void { if (this.ctx.storage.transactionSync(() => this.ledger.wake(now))) this.tell({ t: 'isle', isle: this.ledger.state(now), turn: ++this.turn }); }

  // ---- their page
  book(req: Request, body: Record<string, unknown>, who: Who, key: string, no: (status: number, error: string, more?: object) => Response): Response {
    if (req.method === 'GET') { const b = this.books.read(who); return b ? new Response(`{"rev":${b.rev},"at":${b.at},"turned":${b.id.startsWith('turned')},"had":${this.books.had(who, new URL(req.url).searchParams.get('id') ?? '')},"page":${b.page}}`, { headers: { 'content-type': 'application/json' } }) : Response.json({ rev: 0, at: 0 }); }
    // While they walk about at one computer, another of theirs writes nothing.
    if (this.lines(who).some((ws) => this.line(ws)?.key !== key)) return no(423, 'here from another computer');
    const { base, id, page, over } = body;
    if (!Number.isInteger(base) || typeof id !== 'string' || !/^[\w-]{8,64}$/.test(id) || !sound(page, who)) return no(400, 'not a page');
    const s = JSON.stringify(page);
    if (s.length > LONGEST) return no(413, 'too long');
    const was = this.books.read(who)?.page;
    const done = this.ctx.storage.transactionSync(() => this.books.write(who, base as number, id, s, over === true));
    if (!done.ok) this.count('clash'); else this.moved_in(who, was);
    return done.ok ? Response.json({ rev: done.rev, at: done.at }) : no(409, 'there is a newer page', { rev: done.rev, at: done.at });
  }
  /** The others see it when something in a home has changed, and only then. */
  moved_in(who: Who, was = ''): void {
    const b = this.books.read(who);
    if (!b || b.page === was) return;
    const now = home(b.page, who);
    if (!was || JSON.stringify(home(was, who)) !== JSON.stringify(now)) this.tell({ t: 'home', who, rev: b.rev, home: now }, who);
  }
  /** Small sums by the day: how often somebody came, was lost, wrote over. Never who, never what. */
  count(k: string): void {
    const day = new Date(Date.now() + 9 * 3_600_000).toISOString().slice(0, 10);
    this.sql.exec('INSERT INTO days (day, k, n) VALUES (?, ?, 1) ON CONFLICT (day, k) DO UPDATE SET n = n + 1', day, k);
  }
  dump(): string { return dump(this.sql); }

  // ---- coming in
  /** For whoever needs a newer game before they may come in: a word for fetching it. For the key of a computer that has one; or for a letter, which is only
   *  looked at and stays as shut as it was. A wrong letter counts as one at the door. */
  async pass(req: Request, body: Record<string, unknown>, no: (status: number, error: string, more?: object) => Response): Promise<Response> {
    if (!long(this.env.PASS_KEY)) return no(404, 'nothing here');
    const key = bearer(req);
    if (key) {
      if (!isFriend(this.sql.exec<{ who: string }>('SELECT who FROM keys WHERE key = ?', await print('key', key)).toArray()[0]?.who)) return no(401, 'no such key');
    } else {
      const from = await print('from', req.headers.get('cf-connecting-ip') ?? 'near'), wait = this.resting(from), code = readCode(body.code);
      if (wait) return no(429, 'rest a while', { wait });
      const row = code ? this.sql.exec<{ who: string; until: number }>('SELECT who, until FROM invites WHERE code = ?', await print('code', code)).toArray()[0] : undefined;
      if (!row || row.until < Date.now() || !isFriend(row.who)) { this.wrong(from); return no(404, 'no such invitation', { wait: this.resting(from) }); }
    }
    return Response.json(await give(this.env.PASS_KEY, this.env.STAGE ?? '', Date.now()));
  }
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
      const day = new Date(now + 9 * 3_600_000).toISOString().slice(0, 10), days = this.sql.exec<{ day: string; k: string; n: number }>('SELECT day, k, n FROM days WHERE day > ? ORDER BY day DESC', new Date(now - 14 * DAY).toISOString().slice(0, 10)).toArray();
      const keys = this.sql.exec<{ who: string; n: number; seen: number }>('SELECT who, COUNT(*) AS n, MAX(seen) AS seen FROM keys GROUP BY who').toArray(), asked = this.sql.exec<{ who: string }>('SELECT DISTINCT who FROM invites').toArray().map((r) => r.who);
      return Response.json({ friends: FRIENDS.map((who) => ({ who, name: NAMES[who], here: this.lines(who).length > 0, computers: keys.find((k) => k.who === who)?.n ?? 0, seen: keys.find((k) => k.who === who)?.seen ?? 0, invited: asked.includes(who), how: this.lines(who).map((ws) => this.line(ws)?.how)[0], book: this.books.when(who) })), today: Object.fromEntries(days.filter((d) => d.day === day).map((d) => [d.k, d.n])), days, build: this.env.BUILD ?? '', bucket: !!this.env.BACKUPS, backup: await health(this.env.BACKUPS, now), commit: this.env.COMMIT ?? '', size: this.sql.databaseSize, isle: this.ledger.state(now), release: this.release.rule(), live: this.release.live() });
    }
    if (path === '/owner/release' || path === '/owner/live') { // everybody here hears of it at once; whoever is not, at the door
      const why = path === '/owner/release' ? this.release.set(body, now) : this.release.tell(body);
      if (why) return no(400, why);
      this.tell(path === '/owner/release' ? { t: 'release', release: this.release.rule() } : { t: 'live', live: this.release.live() });
      return Response.json({ release: this.release.rule(), live: this.release.live() });
    }
    if (path === '/owner/export') return new Response(dump(this.sql), { headers: { 'content-type': 'application/json', 'cache-control': 'no-store' } });
    if (path === '/owner/backup') {
      if (!this.env.BACKUPS) return no(501, 'no bucket');
      try {
        const c = await keep(this.env.BACKUPS, `by-hand/${new Date(now).toISOString().slice(0, 19).replace(/:/g, '')}`, dump(this.sql));
        return Response.json({ name: c.name, size: c.size, books: c.books });
      } catch (e) { console.error('the copy was not kept:', e instanceof Error ? e.message : e); return no(500, 'the copy was not kept'); }
    }
    if (path === '/owner/vouch') return this.env.BACKUPS ? Response.json(await vouch(this.env.BACKUPS, now)) : no(501, 'no bucket');
    if (path === '/owner/import') {
      const why = whole(body.copy);
      if (why) return no(400, why);
      if (body.over !== true && !bare(this.sql)) return no(409, 'there is something here already'); // a key or a letter is something too: somebody has been let in
      for (const ws of this.lines()) this.close(ws, 1012, 'the island was put back', false); // they come in again by themselves
      this.ctx.storage.transactionSync(() => putBack(this.sql, body.copy as Parameters<typeof putBack>[1]));
      this.begin();
      return Response.json({ books: (body.copy as { books: [] }).books.length });
    }
    const who = path === '/owner/olds' ? new URL(req.url).searchParams.get('who') : body.who;
    if (!isFriend(who)) return no(400, 'who?');
    if (path === '/owner/olds') return Response.json({ olds: this.books.olds(who) });
    if (path === '/owner/turn') {
      const rev = this.ctx.storage.transactionSync(() => this.books.turn(who, Number(body.rev), now, (page, at) => this.museum.since(who, page, at, (id) => this.parcels.has(who, id))));
      if (rev === null) return no(404, 'no such page');
      this.moved_in(who);
      for (const ws of this.lines(who)) this.close(ws, TURNED, 'the page was turned back');
      return Response.json({ rev });
    }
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
    if (m?.t === 'chat_ready' || m?.t === 'typing' || m?.t === 'chat' || m?.t === 'invalid_chat') {
      const send = (socket: WebSocket, packet: object): boolean => {
        try { socket.send(JSON.stringify(packet)); return true; } catch { return false; }
      };
      const reply = routeChat(line, m, now, () => this.lines().flatMap((other) => {
        const site = this.line(other);
        return site && site.who !== line.who ? [{ site, send: (packet: object) => send(other, packet) }] : [];
      }));
      ws.serializeAttachment(line);
      if (reply) send(ws, reply);
      return; // no chat events ever reach tell(), even on rejection
    }
    if (m?.t === 'at') { line.at = m.at; line.room = m.room; }
    if (m?.t === 'as' && m.as.off) delete line.room; // back in the world only after a fresh position
    if (m?.t === 'how') line.how = m.how;
    if (m?.t === 'as') { if (m.as.act === 'ride' && line.who !== 'minjae') m.as.act = 'idle'; line.as = m.as; } // 요동이 carries 민재 and nobody else
    if (m?.t === 'wear') line.wear = theirs(line.who, m.wear);
    ws.serializeAttachment(line);
    if (m?.t === 'at') { if (!this.moved.size) setTimeout(() => this.steps(), GATHER); this.moved.add(ws); }
    else if (m?.t === 'say' && line.chat) return; // this connection can no longer send ambiguous public text
    else if (m && m.t !== 'how') this.tell({ ...m, who: line.who }, line.who);
  }
  webSocketClose(ws: WebSocket, code: number): void { this.close(ws, code >= 1000 && code < 5000 && ![1005, 1006, 1015].includes(code) ? code : 1011, ''); }
  webSocketError(ws: WebSocket): void { this.close(ws, 1011, ''); }

  line(ws: WebSocket): Line | null { try { return ws.deserializeAttachment() as Line | null; } catch { return null; } }
  lines(who?: Who): WebSocket[] { return this.ctx.getWebSockets(who).filter((ws) => ws.readyState === WebSocket.OPEN && this.line(ws)); }
  tell(m: object, but?: Who): void {
    const s = JSON.stringify(m);
    for (const ws of this.lines()) if (this.line(ws)?.who !== but) try { ws.send(s); } catch { /* it is on its way out */ }
  }
  /** Where those who moved are now, in one word to each of the others. */
  steps(): void {
    const l = [...this.moved].flatMap((ws) => { const q = this.line(ws); return q?.at ? [{ who: q.who, s: JSON.stringify({ who: q.who, at: q.at }) }] : []; });
    this.moved.clear();
    for (const ws of this.lines()) {
      const who = this.line(ws)?.who, s = l.filter((q) => q.who !== who).map((q) => q.s).join();
      if (s) try { ws.send(`{"t":"ats","l":[${s}]}`); } catch { /* it is on its way out */ }
    }
  }
  /** Shuts one line. The others hear of it once, and only if the friend is really gone. */
  close(ws: WebSocket, code: number, why: string, say = true): void {
    const l = this.line(ws);
    if (l) { ws.serializeAttachment(null); this.moved.delete(ws); this.count(code === 1000 || code === 1001 ? 'out' : code === REPLACED || code === CUT || code === TURNED ? 'moved' : 'lost'); }
    try { ws.close(code, why); } catch { /* shut already */ }
    if (l && !this.lines(l.who).length && this.post.hide(l.who)) this.mail(this.now(), FRIENDS.filter((w) => this.lines(w).length));
    if (l && !this.lines(l.who).length) { const was = this.told(); if (this.parcels.quiet(Date.now(), l.who).length) this.parcel_to(was); this.develop(l.who); }
    if (l && say && !this.lines(l.who).length) this.tell({ t: 'gone', who: l.who }, l.who);
  }
  /** Now and then while anybody is here: a computer that was switched off says no goodbye. */
  async alarm(): Promise<void> {
    const now = Date.now();
    for (const ws of this.lines()) {
      const heard = Math.max(this.line(ws)!.since, this.ctx.getWebSocketAutoResponseTimestamp(ws)?.getTime() ?? 0);
      if (now - heard > SILENT) this.close(ws, QUIET, 'not heard for a while');
    }
    const was = this.told(); if (this.parcels.quiet(now).length) this.parcel_to(was);
    this.develop();
    if (this.lines().length) this.wake(now); // the night they stayed up through
    if (dayOf(this.now()) !== dayOf(this.now() - 2 * LOOK)) this.tell({ t: 'shared', shared: this.shared.state(this.now()), turn: ++this.turn }), this.mail(this.now(), FRIENDS.filter((w) => this.lines(w).length)); // the pot of the evening is washed
    if (this.lines().length) await this.ctx.storage.setAlarm(now + LOOK);
  }
}

/** The whole of what was sent, or null when it is longer than it may be; never more in memory than that. */
async function all(req: Request, most: number): Promise<string | null> {
  const parts: Uint8Array<ArrayBuffer>[] = [], reader = req.body?.getReader();
  let n = 0;
  for (let q = await reader?.read(); q && !q.done; q = await reader?.read()) if ((n += q.value.length) <= most) parts.push(q.value as Uint8Array<ArrayBuffer>); else if (n > most + (1 << 20)) { await reader?.cancel(); return null; }
  return n > most ? null : new TextDecoder().decode(await new Blob(parts).arrayBuffer());
}
