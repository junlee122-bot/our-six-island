// One WebSocket to the Cloudflare village server (server M2). Pure (no
// Supabase import): the WebSocket class, clock and timers are injectable, so
// tests drive it with a fake socket. Protocol: server/src/village.ts.
//
// - request() sends a world command and resolves with {status, data}. It
//   rejects with SocketDown when the socket is not open, closes, or does not
//   answer in time; the caller then retries over HTTP with the same body, so
//   the request id (receipt) and sequence stay the same.
// - Pushes (a friend's position, my view after someone else's change, a
//   "changed" signal) go to onPush.
// - Reconnects by itself with backoff; onLive reports open/closed.

export type SocketPush =
  | { t: 'pos'; code: string; id: string; x: number; y: number; area: string; home?: number; revision: number; at?: number; still?: number; seq?: number }
  | { t: 'view'; data: Record<string, unknown> & { revision: number } }
  | { t: 'changed'; revision: number };

/** Whether a village socket is open right now (scenes shorten their replay delay). */
export const realtime = { live: false };

export class SocketDown extends Error {
  constructor(reason: string) {
    super(reason);
    this.name = 'SocketDown';
  }
}

type WsLike = {
  readyState: number;
  send(data: string): void;
  close(code?: number, reason?: string): void;
  onopen: ((ev: unknown) => void) | null;
  onclose: ((ev: { code?: number }) => void) | null;
  onerror: ((ev: unknown) => void) | null;
  onmessage: ((ev: { data: unknown }) => void) | null;
};
export type WsCtor = new (url: string, protocols: string[]) => WsLike;

export type VillageSocketOptions = {
  url: string;
  /** Current access token (null: wait until one is set). */
  token: () => string | null;
  onPush: (m: SocketPush) => void;
  onLive?: (live: boolean) => void;
  /** A 'ping' sent with ping() came back after this many ms. */
  onPong?: (ms: number) => void;
  /** Clock for ping() (default performance.now). */
  now?: () => number;
  WebSocket?: WsCtor;
  setTimer?: (fn: () => void, ms: number) => unknown;
  clearTimer?: (h: unknown) => void;
  random?: () => number;
};

const OPEN = 1;
export const WS_PROTOCOL = 'bumtadew';
/** Reconnect waits: 1 s, 2 s, 4 s … up to 30 s (plus up to 30 % jitter). */
export const reconnectDelay = (failures: number, random = Math.random) =>
  Math.round(Math.min(30000, 1000 * 2 ** Math.min(5, failures)) * (1 + 0.3 * random()));

export class VillageSocket {
  private ws: WsLike | null = null;
  private opt: VillageSocketOptions;
  private nextId = 1;
  private pending = new Map<number, { resolve: (r: { status: number; data: unknown }) => void; reject: (e: unknown) => void; timer: unknown }>();
  private retry: unknown = null;
  private stopped = true;
  private sentToken: string | null = null;
  private pingAt: number | null = null;
  /** Failed connects in a row (reset when one opens). */
  failures = 0;
  live = false;

  constructor(opt: VillageSocketOptions) {
    this.opt = opt;
  }

  private timer(fn: () => void, ms: number) {
    return (this.opt.setTimer ?? ((f, m) => setTimeout(f, m)))(fn, ms);
  }
  private clear(h: unknown) {
    if (h !== null && h !== undefined) (this.opt.clearTimer ?? ((x) => clearTimeout(x as ReturnType<typeof setTimeout>)))(h);
  }

  start() {
    if (!this.stopped) return;
    this.stopped = false;
    this.connect();
  }

  stop() {
    this.stopped = true;
    this.clear(this.retry);
    this.retry = null;
    const ws = this.ws;
    this.ws = null;
    if (ws) {
      ws.onclose = ws.onerror = ws.onmessage = ws.onopen = null;
      try {
        ws.close(1000, 'bye');
      } catch {}
    }
    this.setLive(false);
    this.failAll('stopped');
  }

  /** Reconnect now (e.g. the tab came back or the browser went online). */
  kick() {
    if (this.stopped || this.ws) return;
    this.clear(this.retry);
    this.retry = null;
    this.connect();
  }

  private setLive(live: boolean) {
    if (this.live === live) return;
    this.live = live;
    this.opt.onLive?.(live);
  }

  private failAll(reason: string) {
    for (const [id, p] of this.pending) {
      this.clear(p.timer);
      p.reject(new SocketDown(reason));
      this.pending.delete(id);
    }
  }

  private connect() {
    if (this.stopped || this.ws) return;
    const token = this.opt.token();
    const Ctor = this.opt.WebSocket ?? (globalThis as unknown as { WebSocket?: WsCtor }).WebSocket;
    if (!token || !Ctor) return this.later();
    let ws: WsLike;
    try {
      ws = new Ctor(this.opt.url, [WS_PROTOCOL, token]);
    } catch {
      return this.later();
    }
    this.ws = ws;
    let opened = false;
    ws.onopen = () => {
      if (this.ws !== ws) return;
      opened = true;
      this.failures = 0;
      this.sentToken = token;
      this.setLive(true);
    };
    ws.onmessage = (ev) => {
      if (this.ws !== ws || typeof ev.data !== 'string') return;
      if (ev.data === 'pong') {
        if (this.pingAt !== null) this.opt.onPong?.(this.now() - this.pingAt);
        this.pingAt = null;
        return;
      }
      let msg: { t?: string; id?: number; status?: number; data?: unknown };
      try {
        msg = JSON.parse(ev.data);
      } catch {
        return;
      }
      if (msg.t === 'r' && typeof msg.id === 'number') {
        const p = this.pending.get(msg.id);
        if (!p) return;
        this.pending.delete(msg.id);
        this.clear(p.timer);
        p.resolve({ status: Number(msg.status) || 500, data: msg.data });
      } else if (msg.t === 'pos' || msg.t === 'view' || msg.t === 'changed') this.opt.onPush(msg as SocketPush);
    };
    ws.onerror = () => {};
    ws.onclose = () => {
      if (this.ws !== ws) return;
      this.ws = null;
      if (!opened) this.failures++;
      this.pingAt = null;
      this.setLive(false);
      this.failAll('closed');
      this.later();
    };
  }

  private later() {
    if (this.stopped || this.retry !== null) return;
    this.retry = this.timer(() => {
      this.retry = null;
      this.connect();
    }, reconnectDelay(this.failures, this.opt.random));
  }

  /** The access token was refreshed: the server checks the new one. */
  refreshToken(force = false) {
    const token = this.opt.token();
    if (!this.live || !this.ws || !token || (token === this.sentToken && !force)) return;
    this.sentToken = token;
    try {
      this.ws.send(JSON.stringify({ t: 'auth', token }));
    } catch {}
  }

  private now() {
    return (this.opt.now ?? (() => (typeof performance !== 'undefined' ? performance.now() : Date.now())))();
  }

  /**
   * Measures the round trip (hidden net overlay only): the runtime answers
   * 'pong' itself without waking the object (village.ts).
   */
  ping() {
    if (!this.live || !this.ws || this.ws.readyState !== OPEN || this.pingAt !== null) return;
    this.pingAt = this.now();
    try {
      this.ws.send('ping');
    } catch {
      this.pingAt = null;
    }
  }

  /** `extra` rides on the envelope next to the command (a walking sample's `mv`). */
  request(command: unknown, timeoutMs: number, extra?: Record<string, unknown>): Promise<{ status: number; data: unknown }> {
    const ws = this.ws;
    if (!this.live || !ws || ws.readyState !== OPEN) return Promise.reject(new SocketDown('not open'));
    this.refreshToken();
    const id = this.nextId++;
    return new Promise((resolve, reject) => {
      const timer = this.timer(() => {
        if (!this.pending.delete(id)) return;
        reject(new SocketDown('timeout'));
        // No answer in time: treat the connection as dead and start over.
        if (this.ws === ws) {
          this.ws = null;
          ws.onclose = ws.onerror = ws.onmessage = ws.onopen = null;
          try {
            ws.close(4000, 'timeout');
          } catch {}
          this.setLive(false);
          this.failAll('timeout');
          this.later();
        }
      }, timeoutMs);
      this.pending.set(id, { resolve, reject, timer });
      try {
        ws.send(JSON.stringify({ ...extra, t: 'w', id, command }));
      } catch {
        this.pending.delete(id);
        this.clear(timer);
        reject(new SocketDown('send failed'));
      }
    });
  }
}
