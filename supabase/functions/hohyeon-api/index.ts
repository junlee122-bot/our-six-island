import {
  ACCOUNT_IDS,
  friendVisitView,
  VISIT_BAD_OWNER,
  visitOwnerValid,
  AccountSaveError,
  casBackoffMs,
  lifeUnlocksOf,
  furniturePolicyOf,
  protectProfileFurniture,
  jsonbTextBytes,
  PROFILE_SAVE_MAX_BYTES,
  SAVE_TOO_LARGE,
  serverAccountSave,
} from '../../../app/lounge-accounts.ts';
import {
  cloudTransition,
  commandHash,
  CloudError,
} from '../../../app/lounge-cloud-engine.ts';
import { roomScore } from '../../../app/lounge-mood-room.ts';
import { casAttemptsFor, isMoveCommand } from '../../../app/lounge-move-lanes.ts';
import {
  HttpError,
  key,
  log,
  member,
  profile,
  rate,
  rpc,
  serve,
  url,
} from '../_shared/server.ts';
declare const EdgeRuntime: { waitUntil: (task: Promise<unknown>) => void };
const sleep = (ms: number) => new Promise((r) => setTimeout(r, ms));
serve('hohyeon-api', async (b, req, ctx) => {
  const started = performance.now();
  const isWorld = b.op === 'world' && !!b.command && typeof b.command === 'object' && !Array.isArray(b.command);
  // A world read and the same session + per-user rate checks share a DB trip.
  const { m, row: initial } = await member(req, isWorld);
  if (!isWorld) await rate('api:' + m.user_id, 300);
  if (b.op === 'profile') {
    const world = await rpc('hh_world_read');
    return { profile: profile({ ...m, save: protectProfileFurniture(m.save, world?.state?.life, m.user_id) }) };
  }
  if (b.op === 'visit') {
    // Read-only friend room visit: bedroom + look from the friend's profile
    // save, guestbook/status from the world. Only the 7 roster members exist.
    if (!visitOwnerValid(b.owner)) throw new HttpError(VISIT_BAD_OWNER);
    const friend = await rpc('hh_member', {
        p_username: ACCOUNT_IDS[b.owner],
      }),
      world = await rpc('hh_world_read');
    return {
      visit: friendVisitView(
        b.owner,
        friend?.activated ? friend.save : null,
        world?.state?.life,
      ),
    };
  }
  if (b.op === 'save') {
    if (
      !Number.isSafeInteger(b.revision) ||
      b.revision < 0 ||
      !b.save ||
      typeof b.save !== 'object' ||
      Array.isArray(b.save)
    )
      throw new HttpError('저장 정보를 확인해 주세요.');
    // Shop unlocks live in the world's life state; rare room props need them.
    const world = await rpc('hh_world_read'),
      unlocks = lifeUnlocksOf(world?.state?.life, m.user_id);
    let save;
    try {
      // Fail closed: an unreadable or unknown-version save is rejected (409),
      // never normalized into a blank save that would overwrite the account.
      save = serverAccountSave(b.save, m.actor, m.save, unlocks, furniturePolicyOf(world?.state?.life, m.user_id));
    } catch (e) {
      if (e instanceof AccountSaveError) {
        log('warn', 'save_rejected', {
          ...ctx,
          uid: m.user_id,
          version: (b.save as { version?: unknown }).version,
        });
        throw new HttpError(e.message, e.status);
      }
      throw e;
    }
    if (jsonbTextBytes(save) > PROFILE_SAVE_MAX_BYTES)
      throw new HttpError(SAVE_TOO_LARGE, 413);
    // hh_profile_save also appends to hohyeon.profile_history (last 20).
    const result = await rpc('hh_profile_save', {
      p_uid: m.user_id,
      p_expected: b.revision,
      p_save: save,
    });
    // A robbery can commit while this separate profile CAS is in flight.
    // Mask both successful and conflict replies against the latest world.
    const latest = await rpc('hh_world_read');
    return { ...result, save: protectProfileFurniture(result.save, latest?.state?.life, m.user_id) };
  }
  if (
    b.op !== 'world' ||
    !b.command ||
    typeof b.command !== 'object' ||
    Array.isArray(b.command)
  )
    throw new HttpError('지원하지 않는 요청입니다.');
  const code = (b.command as { code?: unknown }).code;
  if (
    code !== undefined &&
    code !== null &&
    (typeof code !== 'string' || code.length > 512)
  )
    throw new HttpError('방 코드를 확인해 주세요.');
  const hash = await commandHash(b.command);
  // 위치 줄 (lounge-move-lanes.ts): a walking sample gives up after a few
  // lost races instead of twelve, so it never keeps my own action waiting.
  const attempts = casAttemptsFor(b.command);
  const move = isMoveCommand(b.command);
  const action = b.command.op === 'action' ? b.command.action?.kind : null;
  const measured = action === 'harvest' || action === 'buy' || action === 'buyItem' || action === 'buyFurniture';
  const ready = performance.now();
  let pendingRow = initial;
  for (let attempt = 0; attempt < attempts; attempt++) {
    // Consume the supplied snapshot at once. On sustained contention stagger
    // requests before a fresh read, never sleep on a stale revision.
    if (!pendingRow) {
      // Simultaneous walkers share the same revision. Spread the very last
      // position retry across the roster, rotating priority every burst.
      const delay = move ? ((m.actor + initial.revision) % ACCOUNT_IDS.length) * 25
        : casBackoffMs(Math.min(2, attempt - 1));
      if (delay) await sleep(delay);
    }
    const row = pendingRow ?? await rpc('hh_world_read');
    pendingRow = undefined;
    // Evaluate the effective room inside each CAS attempt: stolen copies must
    // not keep contributing to mood through an older profile layout.
    const room = roomScore(protectProfileFurniture(m.save, row.state.life, m.user_id), m.actor);
    let transition;
    try {
      transition = cloudTransition(
        row.state,
        { id: m.user_id, actor: m.actor, username: m.username, room },
        b.command,
        hash,
        row.now,
      );
    } catch (e) {
      if (e instanceof CloudError) throw new HttpError(e.message, e.status);
      // D-8: an engine bug (TypeError…) is never stored as a receipt nor
      // committed; log what was attempted (no tokens, no payload text) and let
      // serve() answer a generic 500 with the stack in its own log line.
      const action = b.command?.action;
      log('error', 'engine_unexpected', {
        ...ctx,
        actor: m.actor,
        op: typeof b.command?.op === 'string' ? b.command.op.slice(0, 16) : null,
        kind:
          action && typeof action.kind === 'string'
            ? action.kind.slice(0, 32)
            : null,
        revision: row.revision,
        name: e instanceof Error ? e.name : typeof e,
        message: e instanceof Error ? e.message.slice(0, 200) : String(e).slice(0, 200),
      });
      throw e;
    }
    let revision = row.revision;
    if (transition.changed) {
      const args = { p_expected: row.revision, p_state: transition.state };
      if (attempt < (move ? 1 : 7)) {
        const result = await rpc('hh_world_apply', args);
        if (result?.retry?.state && Number.isSafeInteger(result.retry.revision)) {
          pendingRow = result.retry;
          continue;
        }
        revision = result?.revision;
      } else revision = await rpc('hh_world_commit', args);
    }
    if (revision === null) continue;
    if (!Number.isSafeInteger(revision)) throw new HttpError('서버 저장 결과를 확인할 수 없습니다.', 503);
    if (measured) log('info', 'action_timing', {
      action, ok: transition.response.ok, attempts: attempt + 1,
      readyMs: Math.round(ready - started), totalMs: Math.round(performance.now() - started),
    });
    if (attempt >= 3)
      log('warn', 'cas_contention', { ...ctx, attempts: attempt + 1 });
    if (transition.notifications.length) {
      // A hint only. Clients fetch their own authenticated, redacted snapshot.
      // Private channel: only authenticated members of the room may receive it
      // (RLS on realtime.messages, see *_hohyeon_hardening.sql), and clients
      // cannot publish. Clients must subscribe with { config: { private: true } }.
      const task = fetch(url + '/realtime/v1/api/broadcast', {
        method: 'POST',
        headers: {
          apikey: key,
          Authorization: 'Bearer ' + key,
          'Content-Type': 'application/json',
        },
        body: JSON.stringify({
          messages: transition.notifications.map((code) => ({
            topic: 'hh-cloud-' + code,
            event: 'revision',
            payload: { revision },
            private: true,
          })),
        }),
      })
        .then((r) => {
          if (!r.ok)
            log('warn', 'broadcast_failed', { ...ctx, status: r.status });
        })
        .catch((e) =>
          log('warn', 'broadcast_failed', {
            ...ctx,
            message: e instanceof Error ? e.message : String(e),
          }),
        );
      if (typeof EdgeRuntime !== 'undefined') EdgeRuntime.waitUntil(task);
      else await task;
    }
    return { ...transition.response, revision };
  }
  if (isMoveCommand(b.command)) {
    // 409, not 503: the client drops it quietly (a newer sample follows) and
    // does not count it as a lost connection.
    log('info', 'move_cas_dropped', { ...ctx, attempts });
    throw new HttpError('다른 요청이 먼저 반영됐어요.', 409);
  }
  log('warn', 'cas_exhausted', { ...ctx, attempts });
  throw new HttpError(
    '다른 친구의 요청을 반영 중이에요. 다시 시도해 주세요.',
    503,
  );
});
