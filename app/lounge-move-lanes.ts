// 위치 줄과 행동 줄 (server M0): walking samples and actions travel on two
// lines instead of one. An action (E 수확, 구매…) no longer waits behind a
// position write; a position write never goes out while an action is on the
// wire, and every request takes its `sequence` when it leaves. So an action's
// sequence is always above every move still in flight, and the server's
// per-connection sequence rule can only ever turn away a stale *move* (which
// the client drops quietly and re-sends once), never an action.
//
// The server side of the same rule (hohyeon-api): a move gives up its CAS
// retries early, so a burst of walking never keeps an action waiting.
import { hubCounterFor } from './lounge-hub-counters.ts';
import { fishxActionPlace, isFishxAction } from './lounge-fish-together-data.ts';

// The Worker also charges socket moves to its 300 requests/minute budget.
// 220 ms allows at most 273 regular moves; HTTP shares its budget with
// revision reads (up to 120/min) so it stays below 134 moves/min.
export const SOCKET_MOVE_GAP_MS = 220;
export const HTTP_MOVE_GAP_MS = 450;

/** The position lane already serialises writes. Measure from SEND to SEND
 * so slow replies use up the interval instead of adding another full wait.
 * Briefly coalesce the first HTTP sample after a pause (often a tiny step). */
export function moveWaitMs(live: boolean, lastSentAt: number, now: number): number {
  const gap = live ? SOCKET_MOVE_GAP_MS : HTTP_MOVE_GAP_MS;
  // Scene samples are 150–220 ms apart. Include the second one rather
  // than publish a single pixel and leave a friend frozen for a full gap.
  if (!lastSentAt || now < lastSentAt || now - lastSentAt >= 2000) return live ? 0 : 240;
  return Math.max(0, gap - (now - lastSentAt));
}

/**
 * Actions the server checks against where I stand (x/y, not only the area):
 * these carry the latest sample in the action. Only older servers need a
 * separate move first. Area-only checks need nothing: moves never change
 * the area ('area' and 'portal' do, and they cancel pending movement).
 * tests/lounge-move-lanes-engine.test.mjs checks this against every
 * coordinate check in lounge-cloud-engine.ts (both ways).
 */
export const POSITION_KINDS: ReadonlySet<string> = new Set([
  'portal',
  'anglerCast',
  'iceDrill',
  'driftPick',
  'npcSocial',
  'npcChat',
  'companion',
  'birthdayCheer',
  'seaView',
]);

export function needsPosition(action: unknown): boolean {
  const kind = (action as { kind?: unknown } | null)?.kind;
  if (typeof kind !== 'string') return false;
  if (POSITION_KINDS.has(kind) || hubCounterFor(kind)) return true;
  if (isFishxAction(action as never)) {
    const place = fishxActionPlace(action as never);
    return !!place && 'spot' in place;
  }
  return false;
}

/** CAS attempts for an action / room command (unchanged). */
export const CAS_ATTEMPTS = 12;
/**
 * A move tries only this often: a lost race means a newer write (often my own
 * action) just landed, and the next sample carries the current position.
 */
export const MOVE_CAS_ATTEMPTS = 3;

/** A pure walking sample (`{op:'action', action:{kind:'move'}}`). */
export function isMoveCommand(command: unknown): boolean {
  const c = command as { op?: unknown; action?: { kind?: unknown } } | null;
  return !!c && c.op === 'action' && !!c.action && typeof c.action === 'object' && c.action.kind === 'move';
}

export const casAttemptsFor = (command: unknown) => (isMoveCommand(command) ? MOVE_CAS_ATTEMPTS : CAS_ATTEMPTS);
