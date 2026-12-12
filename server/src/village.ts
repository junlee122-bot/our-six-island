// The Village Durable Object: one instance per village, all requests for that
// village run here. HTTP only for now (M1); M2 adds WebSockets through the
// Hibernation API (ctx.acceptWebSocket + webSocketMessage) on this same class,
// calling into the same VillageCore.
import { DurableObject } from 'cloudflare:workers';
import { VillageCore } from './core.ts';
import { supabaseClient } from './supabase.ts';
import { jsonResponse, readBody, errorReply } from './http.ts';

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

const num = (v: string | undefined, d: number) => (v !== undefined && v !== '' && Number.isFinite(Number(v)) ? Number(v) : d);

export class Village extends DurableObject<Env> {
  core: VillageCore;
  constructor(ctx: DurableObjectState, env: Env) {
    super(ctx, env);
    const sb = supabaseClient({ url: env.SUPABASE_URL, serviceKey: env.SUPABASE_SERVICE_ROLE_KEY });
    this.core = new VillageCore(
      {
        rpc: sb.rpc,
        getUser: sb.getUser,
        broadcast: sb.broadcast,
        waitUntil: (p) => ctx.waitUntil(p),
        scheduleFlush: (at) => {
          void ctx.storage.getAlarm().then((cur) => {
            if (cur === null || cur > at) return ctx.storage.setAlarm(at);
          });
        },
        usageStore: {
          get: (k) => ctx.storage.get<number>(k),
          put: (k, v) => ctx.storage.put(k, v),
        },
      },
      {
        volatileHintMs: num(env.VOLATILE_HINT_MS, 2000),
        worldRefreshMs: num(env.WORLD_REFRESH_MS, 0),
        authCacheMs: num(env.AUTH_CACHE_MS, 60000),
      },
    );
  }

  async fetch(req: Request): Promise<Response> {
    const requestId = req.headers.get('x-request-id') ?? crypto.randomUUID();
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

  async alarm() {
    await this.core.flush();
  }
}
