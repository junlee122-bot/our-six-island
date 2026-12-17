// The Village Durable Object: one instance per village, all requests for that
// village run here. HTTP (M1) and WebSockets through the Hibernation API (M2)
// both call into the same VillageCore, so they share one lock and one world.
//
// WebSocket protocol (app/lounge-village-socket.ts is the client):
//   open   GET /functions/v1/hohyeon-api/ws, Sec-WebSocket-Protocol: bumtadew, <access token>
//   c → s  {t:'w', id, command}   a world command (same as HTTP {op:'world', command})
//          {t:'auth', token}      a refreshed access token
//          'ping'                 answered 'pong' by the runtime without waking us
//   s → c  {t:'r', id, status, data}   the answer (a move's answer is slimmed)
//          {t:'pos', code, id, x, y, area, home?, revision, at?, still?, seq?}   a friend in my place walked
//          {t:'view', data}             my read after someone else's durable change
//          {t:'changed', revision}      same, when the view could not be made: read
//          {t:'auth', ok}
import { DurableObject } from 'cloudflare:workers';
import { VillageCore, slimMoveReply, type Peer, type Snapshot } from './core.ts';
import { supabaseClient } from './supabase.ts';
import { jsonResponse, readBody, errorReply, MAX_BODY, log } from './http.ts';
import { parseTrace } from './village-where.ts';

export type Env = {
  VILLAGE: DurableObjectNamespace<Village>;
  SUPABASE_URL: string;
  SUPABASE_ANON_KEY?: string;
  SUPABASE_SERVICE_ROLE_KEY: string;
  HH_IP_SALT?: string;
  VOLATILE_HINT_MS?: string;
  WORLD_REFRESH_MS?: string;
  AUTH_CACHE_MS?: string;
};

/** Kept on each socket (survives hibernation; ≤ 2 KB). The token is in storage. */
type Attachment = { sid: string; uid: string; code?: string | null; conn?: string | null; lh?: string; sh?: string };

export const WS_PROTOCOL = 'bumtadew';
const TOKEN_KEY = 'tok:';
const SNAPSHOT_KEY = 'snapshot';
/** Asked once per object life to learn which data center it runs in. */
const TRACE_URL = 'https://www.cloudflare.com/cdn-cgi/trace';

export type Where = { colo: string | null; loc: string | null; asia: boolean; at: number } | { error: string; at: number };

const num = (v: string | undefined, d: number) => (v !== undefined && v !== '' && Number.isFinite(Number(v)) ? Number(v) : d);

export class Village extends DurableObject<Env> {
  core: VillageCore;
  /** Access token per socket id (also in storage, for after hibernation). */
  tokens = new Map<string, string>();
  /** Where this object runs (cached for its life; it never moves while alive). */
  private whereTask: Promise<Where> | null = null;
  constructor(ctx: DurableObjectState, env: Env) {
    super(ctx, env);
    const sb = supabaseClient({ url: env.SUPABASE_URL, serviceKey: env.SUPABASE_SERVICE_ROLE_KEY });
    // Keepalive pings never wake the object or count as messages.
    ctx.setWebSocketAutoResponse(new WebSocketRequestResponsePair('ping', 'pong'));
    this.core = new VillageCore(
      {
        rpc: sb.rpc,
        getUser: sb.getUser,
        broadcast: sb.broadcast,
        where: () => this.where(),
        waitUntil: (p) => ctx.waitUntil(p),
        scheduleFlush: (at) => {
          void ctx.storage.getAlarm().then((cur) => {
            if (cur === null || cur > at) return ctx.storage.setAlarm(at);
          });
        },
        usageStore: {
          get: (k) => ctx.storage.get(k),
          put: (k, v) => ctx.storage.put(k, v),
        },
        clearTimer: (h) => clearTimeout(h as ReturnType<typeof setTimeout>),
        peers: () => this.peers(),
        snapshotStore: {
          load: () => ctx.storage.get<Snapshot>(SNAPSHOT_KEY),
          save: (s) => ctx.storage.put(SNAPSHOT_KEY, s),
        },
      },
      {
        volatileHintMs: num(env.VOLATILE_HINT_MS, 2000),
        worldRefreshMs: num(env.WORLD_REFRESH_MS, 0),
        authCacheMs: num(env.AUTH_CACHE_MS, 60000),
      },
    );
    // Sockets still open on construction = waking from hibernation: the
    // local snapshot is current (see VillageCore.restore).
    this.core.warmWake = ctx.getWebSockets().length > 0;
    void ctx.blockConcurrencyWhile(async () => {
      const saved = await ctx.storage.list<string>({ prefix: TOKEN_KEY });
      const live = new Set(ctx.getWebSockets().map((ws) => this.attachment(ws)?.sid));
      for (const [k, v] of saved) {
        const sid = k.slice(TOKEN_KEY.length);
        if (live.has(sid)) this.tokens.set(sid, v);
        else await ctx.storage.delete(k);
      }
    });
  }

  private attachment(ws: WebSocket): Attachment | null {
    try {
      return ws.deserializeAttachment() as Attachment | null;
    } catch {
      return null;
    }
  }

  private send(ws: WebSocket, message: unknown) {
    try {
      ws.send(JSON.stringify(message));
      void this.core.countUsage('wsOut');
    } catch {}
  }

  peers(): Peer[] {
    const out: Peer[] = [];
    for (const ws of this.ctx.getWebSockets()) {
      const a = this.attachment(ws);
      if (!a) continue;
      out.push({
        key: a.sid,
        uid: a.uid,
        token: this.tokens.get(a.sid) ?? null,
        code: a.code ?? null,
        connection: a.conn ?? null,
        lifeHash: a.lh,
        stocksHash: a.sh,
        send: (m) => this.send(ws, m),
      });
    }
    return out;
  }

  /** Which data center this object runs in: one trace fetch, then cached. */
  where(): Promise<Where> {
    this.whereTask ??= fetch(TRACE_URL, { signal: AbortSignal.timeout(3000) })
      .then((r) => r.text())
      .then((t) => ({ ...parseTrace(t), at: Date.now() }))
      .catch((e: unknown) => {
        this.whereTask = null; // try again next time
        return { error: e instanceof Error ? e.message : String(e), at: Date.now() };
      });
    return this.whereTask;
  }

  async fetch(req: Request): Promise<Response> {
    const requestId = req.headers.get('x-request-id') ?? crypto.randomUUID();
    // /health?where=1 (worker.ts): no auth, no world access, nothing counted.
    if (new URL(req.url).pathname === '/where') return jsonResponse(await this.where(), 200, requestId);
    if (req.headers.get('Upgrade')?.toLowerCase() === 'websocket') return this.upgrade(req, requestId);
    let body;
    try {
      body = await readBody(req);
    } catch (e) {
      const r = errorReply(e, { requestId, fn: 'hohyeon-api' });
      return jsonResponse(r.data, r.status, requestId);
    }
    const r = await this.core.handle(body, req.headers.get('Authorization'), requestId);
    return jsonResponse(r.data, r.status, requestId);
  }

  /** Browsers cannot set headers on a WebSocket: the token rides as the second subprotocol. */
  private async upgrade(req: Request, requestId: string): Promise<Response> {
    await this.core.countUsage('connect');
    const protocols = (req.headers.get('Sec-WebSocket-Protocol') ?? '').split(',').map((p) => p.trim());
    const token = protocols[1] ?? '';
    if (protocols[0] !== WS_PROTOCOL || !token) return jsonResponse({ error: '지원하지 않는 요청입니다.' }, 400, requestId);
    let uid: string;
    try {
      uid = (await this.core.member('Bearer ' + token, true)).user_id;
    } catch (e) {
      const r = errorReply(e, { requestId, fn: 'hohyeon-ws' });
      return jsonResponse(r.data, r.status, requestId);
    }
    const pair = new WebSocketPair();
    const [client, server] = Object.values(pair);
    const sid = crypto.randomUUID();
    this.ctx.acceptWebSocket(server, [uid]);
    server.serializeAttachment({ sid, uid } satisfies Attachment);
    this.tokens.set(sid, token);
    await this.ctx.storage.put(TOKEN_KEY + sid, token);
    return new Response(null, { status: 101, webSocket: client, headers: { 'Sec-WebSocket-Protocol': WS_PROTOCOL } });
  }

  async webSocketMessage(ws: WebSocket, message: string | ArrayBuffer) {
    await this.core.countUsage('wsIn');
    const a = this.attachment(ws);
    if (!a) return ws.close(1011, 'no session');
    if (typeof message !== 'string' || message.length > MAX_BODY) return ws.close(1009, 'too large');
    if (message === 'ping') {
      ws.send('pong');
      return;
    }
    let msg: { t?: unknown; id?: unknown; command?: unknown; token?: unknown; mv?: unknown };
    try {
      msg = JSON.parse(message);
    } catch {
      return ws.close(1003, 'bad message');
    }
    if (msg?.t === 'auth' && typeof msg.token === 'string' && msg.token.length < 8192) {
      // Taken at once: a command right behind it (same order on the wire) may
      // run while this check waits on Supabase, and must not use the old token.
      const previous = this.tokens.get(a.sid);
      this.tokens.set(a.sid, msg.token);
      try {
        const m = await this.core.member('Bearer ' + msg.token, true);
        if (m.user_id !== a.uid) throw new Error('other account');
        await this.ctx.storage.put(TOKEN_KEY + a.sid, msg.token);
        this.send(ws, { t: 'auth', ok: true });
      } catch {
        if (this.tokens.get(a.sid) === msg.token && previous) this.tokens.set(a.sid, previous);
        this.send(ws, { t: 'auth', ok: false });
      }
      return;
    }
    if (msg?.t !== 'w' || !Number.isSafeInteger(msg.id)) return ws.close(1003, 'bad message');
    const token = this.tokens.get(a.sid) ?? '';
    const command = msg.command as { op?: unknown; connection?: unknown; lifeHash?: unknown; stocksHash?: unknown; action?: { kind?: unknown } } | null;
    const r = await this.core.handle({ op: 'world', command, ...(msg.mv ? { mv: msg.mv } : {}) }, 'Bearer ' + token, crypto.randomUUID(), a.sid);
    const data = r.data as Record<string, unknown>;
    // What this socket holds, for pushes: its room, lease connection and hashes.
    if (r.status === 200 && command && typeof command === 'object') {
      const next: Attachment = {
        ...a,
        code: typeof data.code === 'string' && data.code ? data.code : null,
        conn: typeof command.connection === 'string' ? command.connection.slice(0, 64) : (a.conn ?? null),
        lh: typeof command.lifeHash === 'string' ? command.lifeHash.slice(0, 64) : undefined,
        sh: typeof command.stocksHash === 'string' ? command.stocksHash.slice(0, 64) : undefined,
      };
      if (JSON.stringify(next) !== JSON.stringify(a)) ws.serializeAttachment(next);
    }
    const move = command?.op === 'action' && command.action?.kind === 'move';
    this.send(ws, { t: 'r', id: msg.id, status: r.status, data: move && r.status === 200 && data.ok ? slimMoveReply(data) : data });
  }

  async webSocketClose(ws: WebSocket, code: number) {
    await this.drop(ws);
    try {
      ws.close(code === 1005 || code === 1006 ? 1000 : code, 'bye');
    } catch {}
  }

  async webSocketError(ws: WebSocket, error: unknown) {
    log('warn', 'ws_error', { message: error instanceof Error ? error.message : String(error) });
    await this.drop(ws);
  }

  private async drop(ws: WebSocket) {
    const a = this.attachment(ws);
    if (!a) return;
    this.tokens.delete(a.sid);
    await this.ctx.storage.delete(TOKEN_KEY + a.sid);
  }

  async alarm() {
    await this.core.countUsage('alarm');
    await this.core.flush();
  }
}
