// Village core: the game server logic of one village, independent of the
// Durable Object runtime so Node tests can drive it with fake Supabase/clock.
//
// Storage rules (handover/design/server-migration-cloudflare-2026-12.md):
// - `hot` is the live world in memory. It is loaded once from Supabase.
// - A transition that changes anything durable (money, items, receipts of
//   such actions, rooms opening/closing…) is committed to the Supabase world
//   row with revision CAS BEFORE the reply (write-through). If the commit
//   fails the hot world stays as it was, so a retry cannot find a receipt
//   that was never stored.
// - A transition whose only effect is volatile (where players stand, lease
//   heartbeats, move receipts/sequences) stays in memory. It reaches the row
//   with the next durable commit or a periodic flush, so after a crash only
//   "where everyone stood" is lost.
// - Revision mismatch (the old Supabase function wrote the row) → re-read the
//   row and evaluate the command again on it.
import {
  friendVisitView,
  VISIT_BAD_OWNER,
  visitOwnerValid,
  ACCOUNT_IDS,
  AccountSaveError,
  lifeUnlocksOf,
  furniturePolicyOf,
  protectProfileFurniture,
  jsonbTextBytes,
  PROFILE_SAVE_MAX_BYTES,
  SAVE_TOO_LARGE,
  serverAccountSave,
} from '../../app/lounge-accounts.ts';
import { stageCloudTransition, commandHash, CloudError, CLOUD_LEASE_MS, type CloudWorld, type CloudCommand } from '../../app/lounge-cloud-engine.ts';
import { roomScore } from '../../app/lounge-mood-room.ts';
import { HttpError, errorReply, log as defaultLog, type LogFn } from './http.ts';

export type Member = {
  user_id: string;
  username: string;
  actor: number;
  save: unknown;
  save_revision: number;
  updated_at: string;
  [k: string]: unknown;
};

export type VillageDeps = {
  rpc: (name: string, args?: Record<string, unknown>) => Promise<unknown>;
  getUser: (token: string) => Promise<{ id: string } | null>;
  broadcast: (codes: string[], revision: number) => Promise<void>;
  now?: () => number;
  /** Keeps a background task alive (DO: ctx.waitUntil). */
  waitUntil?: (p: Promise<unknown>) => void;
  /** Asks the host to call flush() at `at` (DO: storage alarm). */
  scheduleFlush?: (at: number) => void;
  /** Durable counter store for usage (DO: ctx.storage). */
  usageStore?: { get(key: string): Promise<unknown>; put(key: string, value: unknown): Promise<void> };
  setTimer?: (fn: () => void, ms: number) => unknown;
  clearTimer?: (handle: unknown) => void;
  log?: LogFn;
  /** Open WebSocket connections (server M2). Pushes go to these. */
  peers?: () => Peer[];
  /**
   * Local copy of the hot world (DO storage). In single-writer mode a
   * hibernation wake can use it without a Supabase round trip.
   */
  snapshotStore?: { load(): Promise<Snapshot | undefined>; save(s: Snapshot): Promise<void> };
};

/** One open WebSocket, as the core needs it (attachment + token held by the DO). */
export type Peer = {
  key: string;
  uid: string;
  token: string | null;
  /** Room code of the last answer on this socket (null before joining). */
  code: string | null;
  /** The client's lease connection id (from its last command). */
  connection: string | null;
  /** Hashes the client sent with its last command (what it already holds). */
  lifeHash?: string;
  stocksHash?: string;
  send(message: unknown): void;
};

/** Hot world kept in DO storage (see restore()). */
export type Snapshot = {
  v: 1;
  revision: number;
  steps: number;
  dirtySince: number;
  loadedAt: number;
  at: number;
  state: CloudWorld;
};

/** Where a player stands, for position pushes ("same place" = same area, same home). */
type Place = { area?: string; home?: number; actor: number };
export const samePlace = (a: Place, b: Place) =>
  (a.area ?? 'village') === (b.area ?? 'village') &&
  ((a.area ?? 'village') !== 'home' || (a.home ?? a.actor) === (b.home ?? b.actor));

/**
 * A move answered over a WebSocket only needs its acknowledgement: the mover
 * already shows where it walked, and friends' changes arrive as pushes.
 */
export function slimMoveReply(d: Record<string, unknown>) {
  const { ok, error, status, revision, epoch, code, host, activeRoom, nextDue, serverNow } = d;
  return { ok, error, status, revision, epoch, code, host, activeRoom, nextDue, serverNow, slim: true };
}

export type UsageKind = 'http' | 'wsIn' | 'wsOut' | 'connect' | 'alarm';
/** Incoming WebSocket messages billed as one request per this many (free plan). */
export const WS_MESSAGES_PER_REQUEST = 20;

export type VillageOptions = {
  /** Min gap between Realtime hints caused by movement only (per room). */
  volatileHintMs?: number;
  /** Shared with the old server: verify on wake/entry, hints and this interval. 0 = single writer. */
  worldRefreshMs?: number;
  /** A verified token is trusted this long for world commands (see design doc, 인증). */
  authCacheMs?: number;
  /** Flush volatile changes to the row at most this long after they start. */
  flushMs?: number;
  /** API requests per user per minute (same as hohyeon-api: 300). */
  rateLimit?: number;
  /** Save the local snapshot this long after the last change (quiet moment). */
  snapshotQuietMs?: number;
  /** Coalesce pushes of durable changes over this window. */
  pushDelayMs?: number;
  /** Maximum wait for same-room peers to join an order (live sockets only). */
  orderWindowMs?: number;
};

const CAS_ATTEMPTS = 4;
/** Volatile steps per durable revision; revision R + n/1000 is what clients see. */
const VOLATILE_STEPS = 999;
const USAGE_FLUSH_EVERY = 50;
const USAGE_WARN = [50000, 70000, 90000];
/** Volatile steps between forced snapshots (also the gap added after a cold restore). */
const SNAP_EVERY_STEPS = 100;
/** A snapshot older than this is not trusted after a cold start (the row may have moved on). */
const SNAP_MAX_AGE_MS = 10 * 60000;
/** WebSocket usage is stored every this many billed requests (≈100 messages): little is lost on hibernation. */
const WS_USAGE_FLUSH_EVERY = 5;

/**
 * Strips everything memory-only: positions, lease heartbeats, receipts and
 * sequence marks, and the mood clock (life.mood). Every command that writes
 * touches the mover's mood record (its clock, online count); mood decays by
 * elapsed time, so after a crash it is simply brought forward again from the
 * last stored record. Money, bags, farms and every other life field stay durable.
 */
export function durableFingerprint(w: CloudWorld): string {
  const { receipts: _r, sequences: _s, rooms, life, ...rest } = w;
  let lifePart: unknown = life;
  if (life && typeof life === 'object') {
    const { mood: _m, ...other } = life as unknown as Record<string, unknown>;
    lifePart = other;
  }
  const roomPart: Record<string, unknown> = {};
  for (const [code, room] of Object.entries(rooms ?? {})) {
    const leases: Record<string, string> = {};
    for (const [id, l] of Object.entries(room.leases ?? {})) leases[id] = l.connection;
    roomPart[code] = {
      leases,
      snapshot: { ...room.snapshot, players: room.snapshot.players.map(({ x: _x, y: _y, ...p }) => p) },
    };
  }
  return JSON.stringify([rest, lifePart, roomPart]);
}

/**
 * Copies memory-only walking (x, y and the lease heartbeat) from `prev` onto
 * a freshly read row for every player whose lease here is newer than the
 * row's: same connection, epoch, area and home, and not seated in the row.
 * A player now writing on the other server has the newer lease there and
 * keeps the row's spot. Durable fields are never touched (see
 * durableFingerprint). Mutates `next`; returns how many players were kept.
 */
export function carryVolatile(prev: CloudWorld, next: CloudWorld): number {
  let kept = 0;
  for (const [code, entry] of Object.entries(next.rooms ?? {})) {
    const old = prev.rooms?.[code];
    if (!old) continue;
    const seated = new Set(Object.values(entry.snapshot.seats ?? {}).flat());
    for (const p of entry.snapshot.players) {
      const was = old.snapshot.players.find((q) => q.id === p.id);
      const lease = entry.leases?.[p.id], oldLease = old.leases?.[p.id];
      if (!was || !lease || !oldLease || seated.has(p.id) ||
        oldLease.connection !== lease.connection || !(oldLease.seen > lease.seen) ||
        (prev.epochs?.[p.id] ?? 0) !== (next.epochs?.[p.id] ?? 0) ||
        (was.area ?? 'village') !== (p.area ?? 'village') || was.home !== p.home) continue;
      p.x = was.x;
      p.y = was.y;
      lease.seen = oldLease.seen;
      lease.sequence = Math.max(lease.sequence, oldLease.sequence);
      kept++;
    }
  }
  return kept;
}

type Hot = { revision: number; state: CloudWorld; loadedAt: number };
type Ctx = { requestId: string; fn: string; origin?: string; walletRead?: number };
type Order = { command: CloudCommand; hash: string; m: Member; ctx: Ctx };
type OrderReply = ReturnType<ReturnType<typeof stageCloudTransition>['envelope']> & { revision: number };
type OrderBatch = { items: Order[]; replies: Promise<PromiseSettledResult<OrderReply>[]> };
type Walk = { item: Order; now: number; area: string; home?: number; epoch: number };
type Trade = {
  items: Order[];
  // Only the active lock holder may expose either of these two windows.
  collecting: boolean;
  pending?: { state: CloudWorld; print?: string; steps: number };
  walks: Walk[];
};
const isTrade = ({ command }: Order) => command.op === 'action' &&
  ['harvest', 'buy', 'buyItem', 'buyFurniture'].includes(command.action?.kind ?? '');
type AuthEntry = { m: Member; sid: string; until: number };

export function sessionId(token: string) {
  try {
    const part = token.split('.')[1].replaceAll('-', '+').replaceAll('_', '/');
    const sid = JSON.parse(atob(part)).session_id;
    if (/^[0-9a-f-]{36}$/i.test(sid)) return sid as string;
  } catch {}
  throw new HttpError('로그인 세션을 확인할 수 없습니다.', 401);
}

const profileView = (m: Member) => ({
  id: m.user_id,
  username: m.username,
  actor: m.actor,
  save: m.save,
  revision: m.save_revision,
  updatedAt: m.updated_at,
});

export class VillageCore {
  hot: Hot | null = null;
  /** durableFingerprint(hot.state), cached: unchanged by volatile steps. */
  private hotPrint: string | null = null;
  /** Volatile steps applied on top of hot.revision (not yet in the row). */
  volatileSteps = 0;
  /** When the oldest unflushed volatile change happened (0 = none). */
  dirtySince = 0;
  private chain: Promise<unknown> = Promise.resolve();
  private waitingOrders?: OrderBatch;
  private trade?: Trade;
  private writing = new Set<Order>();
  private rowReads = 0;
  private auth = new Map<string, AuthEntry>();
  private rate = new Map<string, { count: number; until: number }>();
  private hintLast = new Map<string, number>();
  private hintPending = new Set<string>();
  /** Bound the whole village's early DB probes, even for bogus client hints. */
  private nextHintProbe = 0;
  private usageDay = '';
  usageCount = 0;
  private usageSaved = 0;
  /** WebSocket and alarm counts of the day (stored as 'usagews:<day>'). */
  ws = { in: 0, out: 0, connects: 0, alarms: 0 };
  private wsSaved = 0;
  private warned = 0;
  /** Steps since the last local snapshot; null = snapshot up to date. */
  private snapSteps: number | null = null;
  private snapTimer: unknown = null;
  private pushCodes = new Set<string>();
  /** Only full replies to the newest commit cover all earlier changes. */
  private pushExclude = new Set<string>();
  private pushTimer: unknown = null;
  /** Restored from the local snapshot while sockets were still open (hibernation wake). */
  warmWake = false;
  readonly deps: VillageDeps;
  readonly opt: Required<VillageOptions>;
  private log: LogFn;

  constructor(deps: VillageDeps, opt: VillageOptions = {}) {
    this.deps = deps;
    this.log = deps.log ?? defaultLog;
    this.opt = {
      volatileHintMs: opt.volatileHintMs ?? 2000,
      worldRefreshMs: opt.worldRefreshMs ?? 0,
      authCacheMs: opt.authCacheMs ?? 60000,
      flushMs: opt.flushMs ?? 120000,
      rateLimit: opt.rateLimit ?? 300,
      snapshotQuietMs: opt.snapshotQuietMs ?? 3000,
      pushDelayMs: opt.pushDelayMs ?? 40,
      orderWindowMs: opt.orderWindowMs ?? 0,
    };
  }

  private now() {
    return (this.deps.now ?? Date.now)();
  }

  /** Revision the clients see: durable revision plus volatile steps as a fraction. */
  clientRevision() {
    const r = this.hot?.revision ?? 0;
    return Math.round((r + this.volatileSteps / 1000) * 1000) / 1000;
  }

  /** Serialize writes. An active trade can also accept synchronous volatile walks. */
  private locked<T>(fn: () => Promise<T>): Promise<T> {
    // An intervening read, move, flush, etc. is an ordering barrier.
    this.waitingOrders = undefined;
    const run = this.chain.then(fn, fn);
    this.chain = run.catch(() => {});
    return run;
  }

  // ---------- world row ----------
  private async readRow(): Promise<Hot> {
    const row = (await this.deps.rpc('hh_world_read')) as { revision?: number; state?: CloudWorld } | null;
    if (!row || !Number.isSafeInteger(row.revision) || !row.state)
      throw new HttpError('서버 저장 기록을 읽을 수 없습니다.', 503, 'world row missing');
    this.rowReads++;
    return { revision: row.revision as number, state: row.state, loadedAt: this.now() };
  }

  /**
   * Loads the row on wake. The first load also commits the same state once
   * (revision +1): an earlier instance may have answered R + n/1000, and
   * clients drop answers older than what they hold, so a fresh instance must
   * start above every revision handed out before.
   */
  private async ensureLoaded(command?: CloudCommand, walletRead?: number) {
    if (this.hot) {
      if (this.opt.worldRefreshMs <= 0) return;
      // The pre-join wallet supplies the epoch for open/join. Background
      // wallet polls include a connection and can share the normal cache.
      const now = this.now();
      // Callers that were already waiting when the row arrived can use
      // that read. A wallet started later still forces a new DB check.
      const entering = command?.op === 'wallet' && !command.connection &&
        (walletRead === undefined || walletRead === this.rowReads);
      const hint = command?.op === 'read' ? command.hintRevision : undefined;
      const probe = typeof hint === 'number' && Number.isSafeInteger(hint) &&
        hint > this.hot.revision && now >= this.nextHintProbe;
      if (entering || probe || now - this.hot.loadedAt >= this.opt.worldRefreshMs) {
        if (probe) this.nextHintProbe = now + 1000;
        const row = await this.readRow();
        if (row.revision !== this.hot.revision) this.adopt(row);
        else this.hot.loadedAt = row.loadedAt;
      }
      return;
    }
    if (await this.restore(this.opt.worldRefreshMs > 0)) return;
    let row = await this.readRow();
    for (let i = 0; i < CAS_ATTEMPTS; i++) {
      const next = await this.deps.rpc('hh_world_commit', { p_expected: row.revision, p_state: row.state });
      if (typeof next === 'number' && Number.isSafeInteger(next)) {
        row = { ...row, revision: next };
        break;
      }
      row = await this.readRow();
    }
    this.adopt(row);
    this.log('info', 'world_loaded', { revision: row.revision });
  }

  /**
   * Wake from the local snapshot instead of Supabase. Positions in it are
   * current after hibernation: every move arms a quiet-moment save, and the
   * pending timer keeps the object from hibernating before it. Lease
   * refreshes by reads do not arm it (that would keep the object awake), so
   * the snapshot can trail by up to SNAP_EVERY_STEPS steps: the volatile count
   * jumps past them, and revisions handed out never go back. A cold start
   * (no sockets left) only trusts a recent snapshot.
   */
  private async restore(verify = false): Promise<boolean> {
    if (this.hot || !this.deps.snapshotStore) return !!this.hot;
    let snap: Snapshot | undefined;
    try {
      snap = await this.deps.snapshotStore.load();
    } catch (e) {
      this.log('warn', 'snapshot_load_failed', { message: e instanceof Error ? e.message : String(e) });
    }
    if (!snap || snap.v !== 1 || !snap.state || !Number.isSafeInteger(snap.revision)) return false;
    const now = this.now();
    if (!this.warmWake && now - snap.at > SNAP_MAX_AGE_MS) return false;
    // Another server may have committed even since a recent snapshot. Check
    // before publishing it so a failed read cannot leave stale state in hot.
    // Alarm-only restores already check the revision via the flush CAS.
    const row = verify ? await this.readRow() : null;
    if (row && row.revision !== snap.revision) {
      this.adopt(row);
      return true;
    }
    this.hot = { revision: snap.revision, state: snap.state, loadedAt: row?.loadedAt ?? snap.loadedAt };
    this.hotPrint = null;
    this.volatileSteps = snap.steps + SNAP_EVERY_STEPS + 1;
    this.dirtySince = 0;
    if (this.volatileSteps >= VOLATILE_STEPS) {
      // Too far ahead for a fraction: store it (R+1) like a cold load does.
      if (!(await this.commit(this.hot.state))) this.log('warn', 'snapshot_superseded', { revision: snap.revision });
    } else if (snap.dirtySince || this.volatileSteps) this.markDirty(snap.dirtySince || now);
    this.log('info', 'world_restored', { revision: this.hot.revision, steps: this.volatileSteps, warm: this.warmWake });
    return true;
  }

  /**
   * Local snapshot: at once every SNAP_EVERY_STEPS changes, else in the next
   * quiet moment. `quiet` false (a read's lease refresh) only counts the step.
   */
  private changedLocally(quiet = true) {
    if (!this.deps.snapshotStore) return;
    this.snapSteps = (this.snapSteps ?? 0) + 1;
    if (this.snapSteps >= SNAP_EVERY_STEPS) {
      void this.saveSnapshot();
      return;
    }
    if (!quiet) return;
    // A pending timer also keeps the DO from hibernating before the save.
    if (this.snapTimer !== null) this.deps.clearTimer?.(this.snapTimer);
    this.snapTimer = this.timer(() => {
      this.snapTimer = null;
      void this.locked(() => this.saveSnapshot());
    }, this.opt.snapshotQuietMs);
  }

  private async saveSnapshot() {
    if (!this.deps.snapshotStore || !this.hot || this.snapSteps === null) return;
    this.snapSteps = null;
    try {
      await this.deps.snapshotStore.save({
        v: 1,
        revision: this.hot.revision,
        steps: this.volatileSteps,
        dirtySince: this.dirtySince,
        loadedAt: this.hot.loadedAt,
        at: this.now(),
        state: this.hot.state,
      });
    } catch (e) {
      this.log('warn', 'snapshot_save_failed', { message: e instanceof Error ? e.message : String(e) });
    }
    await this.saveUsage(true);
  }

  private timer(fn: () => void, ms: number): unknown {
    return this.deps.setTimer ? this.deps.setTimer(fn, ms) : setTimeout(fn, ms);
  }

  /** The row wins. Revalidate walks acknowledged during this order, both
   * on a refresh after collecting and on a rejected compare-and-swap. */
  private adopt(row: Hot) {
    const prev = this.hot?.state;
    // Mixed mode: the row may come from the Supabase fallback. Keep the
    // walking this Worker accepted after that writer last saw each player.
    const kept = prev ? carryVolatile(prev, row.state) : 0;
    if (this.volatileSteps) this.log('warn', 'volatile_dropped', { steps: this.volatileSteps, kept });
    this.hot = row;
    this.hotPrint = null;
    this.volatileSteps = kept ? 1 : 0;
    this.dirtySince = 0;
    if (kept) this.markDirty();
    this.changedLocally();
    // Do not copy a stale lease, wallet or coordinates from the old world.
    for (const walk of this.trade?.walks ?? []) {
      const hot: Hot = this.hot;
      const step = this.walkStep(hot.state, walk, this.hotPrint ??= durableFingerprint(hot.state));
      if (!step) continue;
      this.hot = { ...hot, state: step.state };
      this.volatileSteps++;
      this.markDirty();
      this.changedLocally();
    }
  }

  /** A normal engine step must succeed without changing ANY durable field.
   * An expired lease, due loan, table settlement, etc. needs the normal lock. */
  private walkStep(state: CloudWorld, walk: Walk, print: string) {
    const { item: { m, command, hash }, now, area, home, epoch } = walk;
    const entry = state.rooms[command.code!];
    const player = entry?.snapshot.players.find(p => p.id === m.user_id);
    if (!player || (player.area ?? 'village') !== area || player.home !== home ||
        (state.epochs?.[m.user_id] ?? 0) !== epoch ||
        entry.leases[m.user_id]?.connection !== command.connection ||
        state.receipts[m.user_id]?.some(r => r.id === command.requestId)) return;
    const room = roomScore(protectProfileFurniture(m.save, state.life, m.user_id), m.actor);
    try {
      const t = stageCloudTransition(state, { id: m.user_id, actor: m.actor, username: m.username, room }, command, hash, now);
      if (t.ok && t.changed && durableFingerprint(t.state) === print) return t;
    } catch (e) {
      if (!(e instanceof CloudError)) throw e;
      // Let the ordered path handle normal rejection and receipt semantics.
    }
  }

  /** During a friend's order, publish only a step valid in the visible
   * world AND the prospective one. No await, no mutation of the RPC body,
   * and no draft wallet, bag or receipt is ever exposed to a socket. */
  private walkDuringTrade(item: Order) {
    const lane = this.trade, hot = this.hot, { m, command, ctx } = item;
    if (!lane || !hot || (!lane.collecting && !lane.pending) || !command.code || command.arrival ||
        this.volatileSteps >= VOLATILE_STEPS || lane.items[0].command.code !== command.code ||
        !lane.items.every(isTrade) || [...this.writing].some(w => w.m.user_id === m.user_id)) return;
    const now = this.now();
    if (this.opt.worldRefreshMs > 0 && now - hot.loadedAt >= this.opt.worldRefreshMs) return;
    const player = hot.state.rooms[command.code]?.snapshot.players.find(p => p.id === m.user_id);
    if (!player) return;
    const walk = { item, now, area: player.area ?? 'village', home: player.home, epoch: hot.state.epochs?.[m.user_id] ?? 0 };
    const step = this.walkStep(hot.state, walk, this.hotPrint ??= durableFingerprint(hot.state));
    if (!step) return;
    const pending = lane.pending;
    if (pending) {
      const next = this.walkStep(pending.state, walk, pending.print ??= durableFingerprint(pending.state));
      if (!next) return;
      pending.state = next.state;
      pending.steps++;
    }
    lane.walks.push(walk);
    this.hot = { ...hot, state: step.state };
    this.volatileSteps++;
    this.markDirty();
    this.changedLocally();
    this.throttledHint(step.notifications);
    this.pushPosition(command.code, m.user_id, ctx.origin);
    return { ...step.envelope(step.state), revision: this.clientRevision() };
  }

  /** CAS write; true on success, false on conflict (row re-read and adopted). Throws on network/DB failure. */
  private async commit(state: CloudWorld, allowWalks = false): Promise<boolean> {
    const expected = this.hot!.revision;
    const lane = allowWalks ? this.trade : undefined;
    const pending = { state, steps: 0 };
    if (lane) lane.pending = pending;
    let next;
    try {
      next = await this.deps.rpc('hh_world_commit', { p_expected: expected, p_state: state });
    } finally {
      if (lane) lane.pending = undefined;
    }
    if (typeof next === 'number' && Number.isSafeInteger(next)) {
      // Only walks accepted after the RPC started still need a later flush.
      this.hot = { revision: next, state: pending.state, loadedAt: this.now() };
      this.hotPrint = null;
      this.volatileSteps = pending.steps;
      this.dirtySince = 0;
      if (pending.steps) this.markDirty();
      this.changedLocally();
      return true;
    }
    this.log('warn', 'cas_conflict', { expected });
    this.adopt(await this.readRow());
    return false;
  }

  /** Writes volatile changes (positions, lease heartbeats) to the row. Called by the alarm. */
  flush(): Promise<void> {
    return this.locked(async () => {
      // Woken by the alarm after hibernation: the changes are in the snapshot.
      if (!this.hot) await this.restore();
      if (!this.hot || !this.dirtySince) return;
      try {
        await this.commit(this.hot.state);
      } catch (e) {
        this.log('warn', 'flush_failed', { message: e instanceof Error ? e.message : String(e) });
        this.deps.scheduleFlush?.(this.now() + 15000);
      }
      await this.saveUsage(true);
    });
  }

  private markDirty(since = this.now()) {
    if (this.dirtySince) return;
    this.dirtySince = since;
    // Leases expire after CLOUD_LEASE_MS; flush well before so the row (and
    // the old server, in an emergency switch) still sees everyone online.
    this.deps.scheduleFlush?.(this.dirtySince + Math.min(this.opt.flushMs, CLOUD_LEASE_MS - 45000));
  }

  // ---------- hints ----------
  private sendHint(codes: string[]) {
    if (!codes.length) return;
    const now = this.now();
    for (const c of codes) this.hintLast.set(c, now);
    const task = this.deps
      .broadcast(codes, this.clientRevision())
      .catch((e) => this.log('warn', 'broadcast_failed', { message: e instanceof Error ? e.message : String(e) }));
    if (this.deps.waitUntil) this.deps.waitUntil(task);
  }

  /** Movement-only hints: at most one per room per volatileHintMs (trailing edge kept). */
  private throttledHint(codes: string[]) {
    const now = this.now(),
      ready: string[] = [];
    for (const c of codes) {
      const wait = (this.hintLast.get(c) ?? 0) + this.opt.volatileHintMs - now;
      if (wait <= 0) ready.push(c);
      else if (!this.hintPending.has(c)) {
        this.hintPending.add(c);
        const fire = () => {
          this.hintPending.delete(c);
          this.sendHint([c]);
        };
        if (this.deps.setTimer) this.deps.setTimer(fire, wait);
        else setTimeout(fire, wait);
      }
    }
    this.sendHint(ready);
  }

  // ---------- WebSocket pushes (server M2) ----------
  /**
   * A friend walked (memory-only move): tell the sockets standing in the same
   * place at once. Outgoing messages are free; the mover's own sockets skip it.
   */
  private pushPosition(code: string, uid: string, origin?: string) {
    const peers = this.deps.peers?.();
    if (!peers?.length) return;
    const players = this.hot?.state.rooms[code]?.snapshot.players ?? [];
    const mover = players.find((p) => p.id === uid);
    if (!mover) return;
    const msg = {
      t: 'pos',
      code,
      id: uid,
      x: mover.x,
      y: mover.y,
      area: mover.area ?? 'village',
      ...(mover.home !== undefined ? { home: mover.home } : {}),
      revision: this.clientRevision(),
    };
    for (const peer of peers) {
      if (peer.key === origin || peer.uid === uid || peer.code !== code) continue;
      const me = players.find((p) => p.id === peer.uid);
      if (me && samePlace(me, mover)) peer.send(msg);
    }
  }

  /** Durable change: push fresh views to the other sockets in those rooms (coalesced). */
  private schedulePush(codes: string[], answered: string[]) {
    if (!this.deps.peers || !codes.length) return;
    for (const c of codes) this.pushCodes.add(c);
    this.pushExclude = new Set(answered);
    if (this.pushTimer !== null) return;
    this.pushTimer = this.timer(() => {
      this.pushTimer = null;
      const codes = new Set(this.pushCodes),
        exclude = this.pushExclude;
      this.pushCodes.clear();
      this.pushExclude = new Set();
      const task = this.pushViews(codes, exclude).catch((e) =>
        this.log('warn', 'push_failed', { message: e instanceof Error ? e.message : String(e) }),
      );
      this.deps.waitUntil?.(task);
    }, this.opt.pushDelayMs);
  }

  /**
   * Each socket gets the answer its own read would get (views are per member:
   * hidden cards, own bag…). The read runs through world() like a client
   * read, so a lease refresh or a due table step it causes is kept. When the
   * member cannot be checked, the socket gets a "changed" signal and reads.
   */
  async pushViews(codes: Set<string>, exclude: ReadonlySet<string>) {
    for (const peer of this.deps.peers?.() ?? []) {
      if (exclude.has(peer.key) || !peer.code || !codes.has(peer.code) || !peer.connection) continue;
      let m: Member;
      try {
        if (!peer.token) throw new HttpError('no token', 401);
        m = await this.member('Bearer ' + peer.token, false);
      } catch {
        peer.send({ t: 'changed', revision: this.clientRevision() });
        continue;
      }
      const command: CloudCommand = {
        op: 'read',
        code: peer.code,
        connection: peer.connection,
        ...(peer.lifeHash ? { lifeHash: peer.lifeHash } : {}),
        ...(peer.stocksHash ? { stocksHash: peer.stocksHash } : {}),
      };
      const hash = await commandHash(command);
      const ctx = { requestId: crypto.randomUUID(), fn: 'push', origin: peer.key };
      try {
        const data = await this.locked(() => this.world(command, hash, m, ctx));
        peer.send({ t: 'view', data });
      } catch (e) {
        // 404/409 (lease gone, another window): its own read shows why.
        peer.send({ t: 'changed', revision: this.clientRevision() });
        if (!(e instanceof HttpError)) this.log('warn', 'push_read_failed', { message: e instanceof Error ? e.message : String(e) });
      }
    }
  }

  // ---------- usage ----------
  async countRequest() {
    await this.countUsage('http');
  }

  /** Durable Object requests billed today: HTTP, connects, alarms, and incoming messages / 20. */
  billed() {
    return this.usageCount + this.ws.connects + this.ws.alarms + Math.ceil(this.ws.in / WS_MESSAGES_PER_REQUEST);
  }

  async countUsage(kind: UsageKind, n = 1) {
    const day = new Date(this.now()).toISOString().slice(0, 10);
    if (day !== this.usageDay) {
      await this.saveUsage(true);
      this.usageDay = day;
      const store = this.deps.usageStore;
      this.usageCount = ((await store?.get('usage:' + day)) as number | undefined) ?? 0;
      const saved = (await store?.get('usagews:' + day)) as Partial<VillageCore['ws']> | undefined;
      this.ws = { in: saved?.in ?? 0, out: saved?.out ?? 0, connects: saved?.connects ?? 0, alarms: saved?.alarms ?? 0 };
      this.usageSaved = this.usageCount;
      this.wsSaved = this.billed() - this.usageCount;
      this.warned = USAGE_WARN.filter((w) => w <= this.billed()).length;
    }
    if (kind === 'http') this.usageCount += n;
    else if (kind === 'wsIn') this.ws.in += n;
    else if (kind === 'wsOut') this.ws.out += n;
    else if (kind === 'connect') this.ws.connects += n;
    else this.ws.alarms += n;
    const billed = this.billed();
    while (this.warned < USAGE_WARN.length && billed >= USAGE_WARN[this.warned])
      this.log('warn', 'usage_threshold', { day, requests: USAGE_WARN[this.warned++], limit: 100000, ws: this.ws });
    if (kind !== 'wsOut') await this.saveUsage(false);
  }

  usageView() {
    return { day: this.usageDay, requests: this.billed(), limit: 100000, http: this.usageCount, ws: { ...this.ws } };
  }

  private async saveUsage(force: boolean) {
    const store = this.deps.usageStore;
    if (!this.usageDay || !store) return;
    if (this.usageCount !== this.usageSaved && (force || this.usageCount - this.usageSaved >= USAGE_FLUSH_EVERY)) {
      this.usageSaved = this.usageCount;
      await store.put('usage:' + this.usageDay, this.usageCount);
    }
    const wsBilled = this.billed() - this.usageCount;
    if (wsBilled !== this.wsSaved && (force || wsBilled - this.wsSaved >= WS_USAGE_FLUSH_EVERY)) {
      this.wsSaved = wsBilled;
      await store.put('usagews:' + this.usageDay, { ...this.ws });
    }
  }

  // ---------- auth ----------
  /**
   * Same checks as member() in _shared/server.ts: GoTrue validates the token,
   * hh_session_member checks the app session (idle window, activated). World
   * commands reuse a successful check for authCacheMs; profile/save/visit
   * always check again.
   */
  async member(authorization: string | null, fresh: boolean): Promise<Member> {
    const token = authorization?.replace(/^Bearer /i, '') ?? '';
    const now = this.now();
    const cached = this.auth.get(token);
    if (!fresh && cached && cached.until > now) return cached.m;
    const user = await this.deps.getUser(token);
    if (!user) throw new HttpError('다시 로그인해 주세요.', 401);
    const sid = sessionId(token),
      m = (await this.deps.rpc('hh_session_member', { p_uid: user.id, p_session: sid })) as Member | null;
    if (!m) {
      this.auth.delete(token);
      throw new HttpError('로그인이 만료되었어요. 다시 로그인해 주세요.', 401);
    }
    let until = now + this.opt.authCacheMs;
    try {
      const exp = JSON.parse(atob(token.split('.')[1].replaceAll('-', '+').replaceAll('_', '/'))).exp;
      if (Number.isFinite(exp)) until = Math.min(until, exp * 1000);
    } catch {}
    if (this.auth.size > 64) for (const [k, v] of this.auth) if (v.until <= now) this.auth.delete(k);
    this.auth.set(token, { m, sid, until });
    return m;
  }

  /** Keeps cached members in step after a profile save. */
  private updateCachedSave(uid: string, result: { save?: unknown; revision?: number; updatedAt?: string }) {
    for (const e of this.auth.values())
      if (e.m.user_id === uid) e.m = { ...e.m, save: result.save, save_revision: result.revision ?? e.m.save_revision, updated_at: result.updatedAt ?? e.m.updated_at };
  }

  private checkRate(uid: string) {
    const now = this.now(),
      key = 'api:' + uid,
      e = this.rate.get(key);
    if (!e || e.until < now) this.rate.set(key, { count: 1, until: now + 60000 });
    else if (++e.count > this.opt.rateLimit) throw new HttpError('시도가 너무 많아요. 잠시 후 다시 시도해 주세요.', 429);
  }

  // ---------- requests ----------
  /** Full request: body already parsed. Returns status and JSON body. */
  async handle(
    body: Record<string, unknown>,
    authorization: string | null,
    requestId = crypto.randomUUID(),
    /** WebSocket key of the sender (already counted as an incoming message). */
    origin?: string,
  ) {
    const ctx = { requestId, fn: 'hohyeon-api', origin };
    try {
      if (origin === undefined) await this.countRequest();
      const fresh = body.op === 'profile' || body.op === 'save' || body.op === 'visit';
      const m = await this.member(authorization, fresh);
      this.checkRate(m.user_id);
      return { status: 200, data: await this.dispatch(body, m, ctx) };
    } catch (e) {
      return errorReply(e, ctx, this.log);
    }
  }

  private async life() {
    await this.locked(() => this.ensureLoaded());
    return this.hot!.state.life;
  }

  private async dispatch(b: Record<string, unknown>, m: Member, ctx: Ctx) {
    if (b.op === 'usage') return this.usageView();
    if (b.op === 'profile') {
      const life = await this.life();
      return { profile: profileView({ ...m, save: protectProfileFurniture(m.save, life, m.user_id) }) };
    }
    if (b.op === 'visit') {
      if (!visitOwnerValid(b.owner)) throw new HttpError(VISIT_BAD_OWNER);
      const friend = (await this.deps.rpc('hh_member', { p_username: ACCOUNT_IDS[b.owner as keyof typeof ACCOUNT_IDS] })) as { activated?: boolean; save?: unknown } | null;
      return { visit: friendVisitView(b.owner, friend?.activated ? friend.save : null, await this.life()) };
    }
    if (b.op === 'save') {
      if (!Number.isSafeInteger(b.revision) || (b.revision as number) < 0 || !b.save || typeof b.save !== 'object' || Array.isArray(b.save))
        throw new HttpError('저장 정보를 확인해 주세요.');
      const life = await this.life(),
        unlocks = lifeUnlocksOf(life, m.user_id);
      let save;
      try {
        save = serverAccountSave(b.save, m.actor, m.save, unlocks, furniturePolicyOf(life, m.user_id));
      } catch (e) {
        if (e instanceof AccountSaveError) {
          this.log('warn', 'save_rejected', { ...ctx, uid: m.user_id, version: (b.save as { version?: unknown }).version });
          throw new HttpError(e.message, e.status);
        }
        throw e;
      }
      if (jsonbTextBytes(save) > PROFILE_SAVE_MAX_BYTES) throw new HttpError(SAVE_TOO_LARGE, 413);
      const result = (await this.deps.rpc('hh_profile_save', { p_uid: m.user_id, p_expected: b.revision, p_save: save })) as {
        conflict?: boolean;
        save?: unknown;
        revision?: number;
        updatedAt?: string;
      };
      if (result && !result.conflict) this.updateCachedSave(m.user_id, result);
      // A robbery can commit while the profile CAS is in flight: mask against the latest world.
      return { ...result, save: protectProfileFurniture(result.save, this.hot!.state.life, m.user_id) };
    }
    if (b.op !== 'world' || !b.command || typeof b.command !== 'object' || Array.isArray(b.command))
      throw new HttpError('지원하지 않는 요청입니다.');
    const code = (b.command as { code?: unknown }).code;
    if (code !== undefined && code !== null && (typeof code !== 'string' || code.length > 512))
      throw new HttpError('방 코드를 확인해 주세요.');
    const command = b.command as CloudCommand;
    if (command.op === 'wallet' && !command.connection) ctx.walletRead = this.rowReads;
    const hash = await commandHash(command);
    const item = { command, hash, m, ctx };
    const kind = command.op === 'action' ? command.action?.kind : undefined;
    if (ctx.origin && kind === 'move') {
      const reply = this.walkDuringTrade(item);
      if (reply) return reply;
    }
    const writing = command.op !== 'wallet' && command.op !== 'read';
    if (writing) this.writing.add(item);
    try {
      if (isTrade(item) || (ctx.origin && (kind === 'area' || (command.op === 'open' && !!command.code))))
        return await this.order(item);
      return await this.locked(() => this.world(command, hash, m, ctx));
    } finally {
      this.writing.delete(item);
    }
  }

  private canJoin(batch: OrderBatch | undefined, item: Order) {
    return batch && batch.items.length < 8 && batch.items[0]?.command.code === item.command.code &&
      !batch.items.some(other => other.m.user_id === item.m.user_id);
  }

  /** One command per player. Reads and repeated users separate batches.
   * Only wait on a free lock for simultaneous online players. */
  private async order(item: Order): Promise<OrderReply> {
    let batch = this.waitingOrders;
    if (!batch || !this.canJoin(batch, item)) {
      const items: Order[] = [];
      const start = this.now();
      const replies = this.locked(async () => {
        if (isTrade(item)) this.trade = { items, collecting: true, walks: [] };
        try {
          if (this.opt.orderWindowMs && item.ctx.origin && this.waitingOrders?.items === items && items.length < 8) {
            const peers = this.deps.peers?.().length ?? 0;
            const windowMs = peers >= 4 ? this.opt.orderWindowMs : Math.min(12, this.opt.orderWindowMs);
            const wait = windowMs - (this.now() - start);
            if (peers > 1 && wait > 0) await new Promise<void>(resolve => this.timer(resolve, wait));
          }
          if (this.waitingOrders?.items === items) this.waitingOrders = undefined;
          if (this.trade) this.trade.collecting = false;
          return await this.runOrders(items);
        } finally {
          this.trade = undefined;
        }
      });
      this.waitingOrders = batch = { items, replies };
    }
    const index = batch.items.push(item) - 1;
    const result = (await batch.replies)[index];
    if (result.status === 'rejected') throw result.reason;
    return result.value;
  }

  private async runOrders(items: Order[]): Promise<PromiseSettledResult<OrderReply>[]> {
    if (items.length > 1) {
      await this.ensureLoaded();
      const now = this.now();
      let draft = this.hot!.state;
      const codes = new Set<string>();
      const views: ReturnType<typeof stageCloudTransition>['view'][] = [];
      try {
        for (const { m, command, hash } of items) {
          if (draft.receipts[m.user_id]?.some((r) => r.id === command.requestId)) break;
          const room = roomScore(protectProfileFurniture(m.save, draft.life, m.user_id), m.actor);
          const t = stageCloudTransition(draft, { id: m.user_id, actor: m.actor, username: m.username, room }, command, hash, now);
          if (!t.changed || !t.ok) break;
          draft = t.state;
          for (const code of t.notifications) codes.add(code);
          views.push(t.view);
        }
      } catch (e) {
        // Isolate an invalid command below, including normal error reporting.
        if (!(e instanceof CloudError)) this.log('warn', 'order_batch_fallback', { count: items.length });
      }
      // A failed write throws for all callers without publishing the draft.
      // On conflict commit() adopted the latest row. Re-evaluate in order.
      if (views.length === items.length && await this.commit(draft, true)) {
        // Format once, only after the final positions and revision are
        // known. Failure to format one private packet can't reject peers.
        const final = this.hot!.state, revision = this.clientRevision();
        this.sendHint([...codes]);
        const answered = items.flatMap(({ ctx }) => ctx.origin ? [ctx.origin] : []);
        this.schedulePush([...codes], answered);
        return views.map(view => {
          try {
            return { status: 'fulfilled', value: { ...view(final), revision } };
          } catch (reason) {
            return { status: 'rejected', reason };
          }
        });
      }
    }
    const results: PromiseSettledResult<OrderReply>[] = [];
    for (const { command, hash, m, ctx } of items) {
      try {
        results.push({ status: 'fulfilled', value: await this.world(command, hash, m, ctx) });
      } catch (reason) {
        results.push({ status: 'rejected', reason });
      }
    }
    return results;
  }

  private async world(command: CloudCommand, hash: string, m: Member, ctx: Ctx) {
    await this.ensureLoaded(command, ctx.walletRead);
    for (let attempt = 0; attempt < CAS_ATTEMPTS; attempt++) {
      const hot = this.hot!;
      const now = this.now();
      const room = roomScore(protectProfileFurniture(m.save, hot.state.life, m.user_id), m.actor);
      let t;
      try {
        const staged = stageCloudTransition(hot.state, { id: m.user_id, actor: m.actor, username: m.username, room }, command, hash, now);
        const slim = ctx.origin && staged.ok && command.op === 'action' && command.action?.kind === 'move';
        const format = slim ? staged.envelope : staged.view;
        t = { ...staged, format };
      } catch (e) {
        if (e instanceof CloudError) throw new HttpError(e.message, e.status);
        const action = command?.action as { kind?: unknown } | undefined;
        this.log('error', 'engine_unexpected', {
          ...ctx,
          actor: m.actor,
          op: typeof command?.op === 'string' ? command.op.slice(0, 16) : null,
          kind: action && typeof action.kind === 'string' ? action.kind.slice(0, 32) : null,
          revision: hot.revision,
          name: e instanceof Error ? e.name : typeof e,
          message: e instanceof Error ? e.message.slice(0, 200) : String(e).slice(0, 200),
        });
        throw e;
      }
      if (!t.changed) return { ...t.format(t.state), revision: this.clientRevision() };
      this.hotPrint ??= durableFingerprint(hot.state);
      if (this.volatileSteps < VOLATILE_STEPS && this.hotPrint === durableFingerprint(t.state)) {
        // Memory only: positions, heartbeats, move receipts.
        const response = t.format(t.state);
        this.hot = { ...hot, state: t.state };
        this.volatileSteps++;
        this.markDirty();
        this.changedLocally(command.op !== 'read' && command.op !== 'wallet');
        this.throttledHint(t.notifications);
        // A valid arrival may be the only change if the counter or portal
        // refused the action. Deliver the final step to peers in that case.
        if (command.op === 'action' && command.code &&
          (command.action?.kind === 'move' || (command.arrival && t.notifications.includes(command.code))))
          this.pushPosition(command.code, m.user_id, ctx.origin);
        return { ...response, revision: this.clientRevision() };
      }
      // Durable: stored in the row before we answer.
      const early = this.trade ? undefined : t.format(t.state);
      if (await this.commit(t.state, !!this.trade)) {
        if (attempt) this.log('warn', 'cas_retried', { ...ctx, attempts: attempt + 1 });
        this.sendHint(t.notifications);
        const slim = command.op === 'action' && command.action?.kind === 'move';
        this.schedulePush(t.notifications, ctx.origin && !slim ? [ctx.origin] : []);
        const reply = early ?? t.format(this.hot!.state);
        return { ...reply, revision: this.clientRevision() };
      }
    }
    this.log('warn', 'cas_exhausted', { ...ctx, attempts: CAS_ATTEMPTS });
    throw new HttpError('다른 친구의 요청을 반영 중이에요. 다시 시도해 주세요.', 503);
  }
}
