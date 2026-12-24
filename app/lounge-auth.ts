import { createClient } from '@supabase/supabase-js';
import type { AccountProfile } from './lounge-accounts';
import { maintenanceOf, setMaintenance } from './lounge-maintenance';
import { chosenServer, ServerFallback } from './lounge-server-pick';
export const CLOUD_URL = 'https://ogfpeqeoaznwjbrbedbx.supabase.co';
export const CLOUD_KEY = 'sb_publishable_qoHHUYiC5jBUSK3vpYPV2A_LOLiGR7L';
export const cloud = createClient(CLOUD_URL, CLOUD_KEY, {
  auth: {
    storageKey: 'hohyeon-auth-v1',
    persistSession: true,
    autoRefreshToken: true,
    detectSessionInUrl: false,
  },
});
export class AccountError extends Error {
  status: number;
  constructor(message: string, status: number) {
    super(message);
    this.status = status;
  }
}
let credentialRotation: Promise<void> | null = null;
// Gameplay defaults to the village Worker. Login and session rotation stay on Supabase.
const CF_SERVER_URL = 'https://bumtadew-village.junlee122.workers.dev';
export const SERVER_FALLBACK_EVENT = 'bumtadew-server-fallback';
const fallback = new ServerFallback(() => {
  if (typeof window !== 'undefined') window.dispatchEvent(new Event(SERVER_FALLBACK_EVENT));
});
let chosen: string | null = null;
/** The Cloudflare server this page uses for hohyeon-api, or '' (Supabase). */
export function cfServer() {
  if (fallback.tripped || typeof window === 'undefined') return '';
  if (chosen === null) {
    try {
      chosen = chosenServer(CF_SERVER_URL, window.location.search, localStorage, window.location.hostname);
    } catch {
      chosen = chosenServer(CF_SERVER_URL, window.location.search, null, window.location.hostname);
    }
  }
  return chosen;
}
/** Socket or HTTP outcome on the Cloudflare server (see ServerFallback.isOutage). */
export const noteCfOutage = (outage: boolean) => fallback.note(outage);
function apiBase(functionName: string) {
  if (functionName !== 'hohyeon-api') return CLOUD_URL;
  return cfServer() || CLOUD_URL;
}
export async function cloudCall<T = unknown>(
  functionName: 'hohyeon-api' | 'hohyeon-auth',
  body: unknown,
  authenticated = true,
  expectedUid?: string,
  /** Give up after this long (a hung connection counts as a failure). */
  timeoutMs = 25000,
): Promise<T> {
  let token: string | undefined;
  if (authenticated) {
    const { data, error } = await cloud.auth.getSession();
    if (error || !data.session)
      throw new AccountError('다시 로그인해 주세요.', 401);
    if (expectedUid && data.session.user.id !== expectedUid)
      throw new AccountError(
        '다른 계정으로 전환됐어요. 이 창을 새로고침해 주세요.',
        409,
      );
    token = data.session.access_token;
  }
  const base = apiBase(functionName);
  const op = (body as { op?: unknown } | null)?.op;
  const bootstrap = op === 'profile' || op === 'visit' ||
    (op === 'world' && (body as { command?: { op?: unknown } }).command?.op === 'wallet');
  // Keep each retry byte-for-byte identical. Profile saves have no command
  // receipt, so never replay them here after an ambiguous network failure.
  const payload = JSON.stringify(body);
  const request = async (url: string, limit: number) => {
    let response: Response;
    try {
      response = await fetch(url + '/functions/v1/' + functionName, {
        method: 'POST',
        headers: {
          apikey: CLOUD_KEY,
          'Content-Type': 'application/json',
          ...(token ? { Authorization: 'Bearer ' + token } : {}),
        },
        body: payload,
        signal: AbortSignal.timeout(limit),
      });
    } catch {
      throw new AccountError('서버에 연결할 수 없어요. 인터넷 연결을 확인하고 다시 시도해 주세요.', 503);
    }
    try {
      const result = await response.json();
      if (!result || typeof result !== 'object' || Array.isArray(result)) throw new Error();
      return { status: response.status, result };
    } catch {
      throw new AccountError('서버 응답을 읽을 수 없어요. 다시 시도해 주세요.', 503);
    }
  };
  const onCf = base !== CLOUD_URL;
  const limit = onCf ? Math.min(timeoutMs, bootstrap ? 4500 : 8000) : timeoutMs;
  let reply;
  try {
    reply = await request(base, limit);
  } catch (e) {
    if (!onCf || (typeof navigator !== 'undefined' && navigator.onLine === false)) throw e;
    fallback.note(true);
    if (!(bootstrap || fallback.tripped) || op === 'save') throw e;
  }
  if (onCf && reply) {
    const outage = ServerFallback.isOutage({ status: reply.status, json: true });
    fallback.note(outage);
    if (outage && (bootstrap || fallback.tripped) && op !== 'save') reply = undefined;
  }
  // A failed bootstrap read (profile, visit, a fresh wallet) is answered by
  // Supabase this once, but the page stays on the Worker: one slow cold start
  // must not move a player for the whole session. FALLBACK_AFTER outages in a
  // row still trip it. Only bootstrap reads or receipt-protected world
  // commands can switch in flight.
  if (!reply) reply = await request(CLOUD_URL, timeoutMs);
  return apiReply<T>(functionName, reply.status, reply.result, token);
}
/**
 * The part of an answer every transport handles the same way (HTTP above,
 * the village WebSocket in lounge-cloud-room.ts): an expired session, the
 * maintenance page, and errors as AccountError.
 */
export async function apiReply<T>(
  functionName: 'hohyeon-api' | 'hohyeon-auth',
  status: number,
  result: { error?: string },
  token: string | undefined,
): Promise<T> {
  const response = { status, ok: status >= 200 && status < 300 };
  if (
    response.status === 401 &&
    functionName === 'hohyeon-api' &&
    token &&
    typeof window !== 'undefined'
  ) {
    if (credentialRotation) await credentialRotation;
    const { data } = await cloud.auth.getSession();
    if (data.session?.access_token === token)
      window.dispatchEvent(new Event('hohyeon-session-expired'));
  }
  // 점검 중: a notice turns the maintenance page on, any normal answer off.
  const notice = response.status === 503 ? maintenanceOf(result) : null;
  if (notice) setMaintenance(notice);
  else if (response.ok) setMaintenance(null);
  if (!response.ok)
    throw new AccountError(
      result.error ?? '계정 요청을 처리하지 못했어요.',
      response.status,
    );
  return result as T;
}
/** Asks whether maintenance is still on (no login needed); updates the page either way. */
export async function pingMaintenance() {
  const r = await cloudCall<{ maintenance?: unknown }>('hohyeon-auth', { op: 'status' }, false, undefined, 8000);
  setMaintenance(maintenanceOf(r));
}
export const fetchProfile = async () =>
  (
    await cloudCall<{ profile: AccountProfile }>('hohyeon-api', {
      op: 'profile',
    })
  ).profile;
export async function accountLogin(body: Record<string, unknown>) {
  let release: (() => void) | undefined;
  if (body.op === 'password')
    credentialRotation = new Promise<void>((resolve) => {
      release = resolve;
    });
  try {
    const result = await cloudCall<{
      session: { access_token: string; refresh_token: string };
      profile: AccountProfile;
      recoveryCode?: string;
      /** Login succeeded with an HH-/HR-shaped password: ask the user to change it. */
      passwordLooksLikeCode?: boolean;
    }>('hohyeon-auth', body, body.op === 'password');
    const { error } = await cloud.auth.setSession(result.session);
    if (error)
      throw new AccountError(
        '로그인을 보관하지 못했어요. 다시 로그인해 주세요.',
        503,
      );
    return result;
  } finally {
    if (release) {
      release();
      credentialRotation = null;
    }
  }
}
export async function accountLogout(expectedUid?: string) {
  try {
    await cloudCall('hohyeon-auth', { op: 'logout' }, true, expectedUid);
  } catch (e) {
    if (!(e instanceof AccountError) || e.status !== 401) throw e;
  }
  if (expectedUid) {
    const { data } = await cloud.auth.getSession();
    if (data.session && data.session.user.id !== expectedUid)
      throw new AccountError('다른 계정으로 전환됐어요.', 409);
  }
  await cloud.auth.signOut({ scope: 'local' });
}
/**
 * Signs this account out everywhere: revokes every app session on the server
 * (all devices/tabs) and all refresh tokens, then clears the local session.
 */
export async function accountLogoutAll(expectedUid?: string) {
  try {
    await cloudCall('hohyeon-auth', { op: 'logoutAll' }, true, expectedUid);
  } catch (e) {
    if (!(e instanceof AccountError) || e.status !== 401) throw e;
  }
  await cloud.auth.signOut({ scope: 'local' });
}
