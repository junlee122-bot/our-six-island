// What both old servers of 범타듀 밸리 (the web game) answer now, to anyone and for good: the village is closed.
// Nothing is read, written or asked of any other server. The answer has the shape of the old maintenance notice
// (app/lounge-maintenance.ts), so a page still open somewhere and the old desktop app show the line to their player.
export const NOTE = '범타듀 밸리는 문을 닫았어요. 범타듀밸리2에서 만나요!';
const headers = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, apikey, content-type, x-client-info',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
  'Access-Control-Max-Age': '86400',
  'Cache-Control': 'no-store',
};

/** @param {Request} req */
export async function closed(req) {
  if (req.method === 'OPTIONS') return new Response(null, { status: 204, headers });
  let op = '';
  // The old pages ask only this one small question before they show a notice. Anything longer is not read.
  if (req.method === 'POST' && Number(req.headers.get('content-length') ?? Infinity) < 200)
    try { op = (await req.json())?.op; } catch { /* not a question */ }
  const maintenance = { note: NOTE };
  return Response.json(op === 'status' ? { ok: true, maintenance } : { error: NOTE, maintenance }, { status: op === 'status' ? 200 : 503, headers });
}
