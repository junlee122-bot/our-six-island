// Supabase access over plain fetch (no supabase-js: smaller bundle, nothing
// Node-only). Uses the same hh_* RPCs and the same service-role key as the
// Supabase Edge Function, so both servers read and write the same rows.
import { HttpError } from './http.ts';

export type Fetch = (input: string, init?: RequestInit) => Promise<Response>;

const RPC_ERRORS: Record<string, [string, number]> = {
  save_too_large: ['저장 용량(64KB)을 넘었어요. 보관한 코디나 방 소품을 조금 줄인 뒤 다시 저장해 주세요.', 413],
};

export type SupabaseConfig = { url: string; serviceKey: string; fetch?: Fetch };

export function supabaseClient(cfg: SupabaseConfig) {
  const f: Fetch = cfg.fetch ?? ((i, init) => fetch(i, init));
  const base = cfg.url.replace(/\/+$/, '');
  const headers = { apikey: cfg.serviceKey, Authorization: 'Bearer ' + cfg.serviceKey, 'Content-Type': 'application/json' };
  async function rpc(name: string, args: Record<string, unknown> = {}): Promise<unknown> {
    let res: Response;
    try {
      res = await f(base + '/rest/v1/rpc/' + name, { method: 'POST', headers, body: JSON.stringify(args) });
    } catch (e) {
      throw new HttpError('서버에 저장하지 못했어요. 잠시 후 다시 시도해 주세요.', 503, `rpc ${name} fetch: ${e instanceof Error ? e.message : String(e)}`);
    }
    const text = await res.text();
    if (!res.ok) {
      let message = '', code = '';
      try {
        const j = JSON.parse(text);
        message = String(j?.message ?? '');
        code = String(j?.code ?? '');
      } catch {}
      const known = RPC_ERRORS[message];
      if (known) throw new HttpError(known[0], known[1]);
      throw new HttpError('서버에 저장하지 못했어요. 잠시 후 다시 시도해 주세요.', 503, `rpc ${name} failed: ${res.status} ${code} ${message}`);
    }
    return text ? JSON.parse(text) : null;
  }
  /** GoTrue /user: validates the access token against the auth server (revocation-aware). */
  async function getUser(token: string): Promise<{ id: string } | null> {
    if (!token) return null;
    let res: Response;
    try {
      res = await f(base + '/auth/v1/user', { headers: { apikey: cfg.serviceKey, Authorization: 'Bearer ' + token } });
    } catch (e) {
      throw new HttpError('서버에 연결하지 못했어요. 잠시 후 다시 시도해 주세요.', 503, `auth fetch: ${e instanceof Error ? e.message : String(e)}`);
    }
    if (res.status >= 500) throw new HttpError('서버에 연결하지 못했어요. 잠시 후 다시 시도해 주세요.', 503, `auth ${res.status}`);
    if (!res.ok) return null;
    const user = (await res.json()) as { id?: unknown };
    return typeof user?.id === 'string' ? { id: user.id } : null;
  }
  /** Fire-and-forget Realtime hint, same private topics as the Edge Function. */
  async function broadcast(codes: string[], revision: number) {
    const res = await f(base + '/realtime/v1/api/broadcast', {
      method: 'POST',
      headers,
      body: JSON.stringify({
        messages: codes.map((code) => ({ topic: 'hh-cloud-' + code, event: 'revision', payload: { revision }, private: true })),
      }),
    });
    if (!res.ok) throw new Error('broadcast ' + res.status);
  }
  return { rpc, getUser, broadcast };
}
export type SupabaseApi = ReturnType<typeof supabaseClient>;
