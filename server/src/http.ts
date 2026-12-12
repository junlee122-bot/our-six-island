// Request/response plumbing shared by the Worker entry and the Village object.
// Same error texts, size limits and CORS answer as supabase/functions/_shared/server.ts.
export class HttpError extends Error {
  status: number;
  /** Server-side diagnostic; logged for 5xx, never sent to the client. */
  detail?: string;
  constructor(message: string, status = 400, detail?: string) {
    super(message);
    this.status = status;
    this.detail = detail;
  }
}

export type LogFn = (level: 'info' | 'warn' | 'error', event: string, fields?: Record<string, unknown>) => void;

/** One structured log line (JSON), like the Supabase function's log(). */
export const log: LogFn = (level, event, fields = {}) => {
  const line = JSON.stringify({ level, event, at: new Date().toISOString(), ...fields });
  if (level === 'error') console.error(line);
  else if (level === 'warn') console.warn(line);
  else console.log(line);
};

export const MAX_BODY = 80000;

export const cors: Record<string, string> = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, apikey, content-type, x-client-info',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
  'Access-Control-Expose-Headers': 'x-request-id',
  // Preflights are answered by the Worker alone, but each one is still a
  // Worker request against the free daily limit: let browsers cache them.
  'Access-Control-Max-Age': '86400',
  'Cache-Control': 'no-store',
};

export function jsonResponse(data: unknown, status: number, requestId: string) {
  return new Response(JSON.stringify(data), {
    status,
    headers: { ...cors, 'Content-Type': 'application/json; charset=utf-8', 'x-request-id': requestId },
  });
}

/** Parses the POST body exactly like serve() in the Supabase function. */
export async function readBody(req: Request): Promise<Record<string, unknown>> {
  if (req.method !== 'POST') throw new HttpError('POST 요청만 지원합니다.', 405);
  if (Number(req.headers.get('content-length') ?? 0) > MAX_BODY) throw new HttpError('요청이 너무 큽니다.', 413);
  const raw = await req.text();
  if (raw.length > MAX_BODY) throw new HttpError('요청이 너무 큽니다.', 413);
  let body: unknown;
  try {
    body = JSON.parse(raw);
  } catch {
    throw new HttpError('올바르지 않은 요청입니다.');
  }
  if (!body || Array.isArray(body) || typeof body !== 'object') throw new HttpError('올바르지 않은 요청입니다.');
  return body as Record<string, unknown>;
}

/** Turns a thrown value into the same JSON error the Supabase function answers. */
export function errorReply(e: unknown, ctx: { requestId: string; fn: string }, logFn: LogFn = log) {
  const known = e instanceof HttpError;
  const status = known ? e.status : 500;
  const data = {
    error: known ? e.message : '서버 요청을 처리하지 못했어요. 다시 시도해 주세요.',
    ...(status >= 500 ? { requestId: ctx.requestId } : {}),
  };
  if (!known || status >= 500)
    logFn('error', 'request_failed', {
      ...ctx,
      status,
      name: e instanceof Error ? e.name : typeof e,
      message: e instanceof Error ? e.message : String(e),
      detail: known ? e.detail : undefined,
      stack: e instanceof Error ? e.stack : undefined,
    });
  return { status, data };
}
