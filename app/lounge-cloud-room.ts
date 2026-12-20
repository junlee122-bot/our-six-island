import { setNpcWorld } from './lounge-npc-schedule';
import { emptyLoungeView, moveClamp } from './lounge-games';
import type { LoungeView, LoungeWorld, LoungeAction } from './lounge-room';
import type { LifeAction, LifeView } from './lounge-life';
import type { FinanceView } from './lounge-finance';
import type { StocksView } from './lounge-stocks';
import type { TableStatsView } from './lounge-table-stats';
import { cloud, cloudCall, AccountError, apiReply, cfServer, noteCfOutage, SERVER_FALLBACK_EVENT } from './lounge-auth';
import { ServerFallback } from './lounge-server-pick';
import { realtime, SocketDown, VillageSocket, type SocketPush } from './lounge-village-socket';
import type { AccountProfile } from './lounge-accounts';
import type { CloudCommand } from './lounge-cloud-engine';
import type { Look } from './lounge-look';
import { roomCode } from './multiplayer-protocol';
import { receiveReaction } from './lounge-reactions';
import { keepUnchanged } from './lounge-view-share';
import { friendlyError } from './lounge/feedback';
import { lastRoomKey, recall, remember } from './lounge-settings';
import { setServerClockOffset } from './lounge-turn-timer';
import {
  ACTION_TIMEOUT_MS,
  LINK_OK,
  PROBE_GAP_MS,
  READ_TIMEOUT_MS,
  isNetworkFailure,
  nextLink,
  retryDelay,
  shouldRecover,
  type Link,
} from './lounge-connection';
import { moveWaitMs, needsPosition } from './lounge-move-lanes';

/**
 * The always-on village: every friend joins this well-known room after login,
 * so nobody has to share codes. The server's `open` op joins-or-creates a room
 * with a given code and keeps a member in their current room if they already
 * have one, so this needs no new server operation.
 * Code alphabet: [A-HJ-NP-Z2-9]{10} (see roomCode).
 */
export const VILLAGE_CODE = 'BEMTADUVLY';
/** Subscribe to the room's Realtime channel as a private (RLS-authorized) channel. See WS1 notes. */
export const PRIVATE_REALTIME = true;
const VISIBLE_POLL_MS = 8000;
const HIDDEN_POLL_MS = 45000;
/**
 * Server M2 (village WebSocket): while it is open, friends' moves and changes
 * are pushed, so the 8 s poll is off and only this safety read is left.
 */
export const SOCKET_POLL_MS = 45000;
export { SOCKET_MOVE_GAP_MS } from './lounge-move-lanes';
/** Collect busy traffic, but spend only a frame waiting for the first friend. */
const POS_BATCH_MS = 50;
const POS_FIRST_MS = 16;

/**
 * Every client at a table polls when the dealer's next step is due. Spread
 * those reads a little so one of them commits the step and the rest see it
 * (and its Realtime hint) instead of all racing the same world CAS.
 */
export const DUE_POLL_MIN_MS = 150;
export const DUE_POLL_SPREAD_MS = 250;
const dueJitter = () => DUE_POLL_MIN_MS + Math.floor(Math.random() * DUE_POLL_SPREAD_MS);

type Response = {
  ok: boolean;
  error: string;
  status: number;
  revision: number;
  epoch: number;
  code: string;
  host: string | null;
  packet: LoungeWorld | null;
  wallet: LoungeWorld['wallet'];
  activeRoom: string | null;
  nextDue: number | null;
  serverNow: number;
  /**
   * Phase 2 life block (farm, bag, mail…). Left out when it equals the view
   * whose `lifeHash` the command carried (then only serverNow moves on).
   */
  life?: LifeView;
  lifeHash?: string;
  finance?: FinanceView;
  /** 테이블 기록 (lounge-table-stats.ts): my totals and the weekly table. */
  tableStats?: TableStatsView;
  /** 범마을 증권 (lounge-stocks.ts), left out when unchanged (`stocksHash`). */
  stocks?: StocksView;
  stocksHash?: string;
  /** A move's acknowledgement over the village socket (no packet). */
  slim?: boolean;
  /** This backend accepts the final position with an interaction. */
  arrivalV1?: boolean;
};

type Area = import('./lounge-games').Area;
export type { Area };

/** Client-only extras layered on the server view. */
export type CloudRoomView = LoungeView & {
  /** Pending interactions. Walking samples use a separate, silent lane. */
  pending: number;
  /** Increments on every error so repeated identical errors still surface. */
  errorSeq: number;
  /** The room this account was last connected to (per account, persisted). */
  lastRoom: string | null;
  /** True when the room dropped us (e.g. after a long background); UI offers "다시 들어가기". */
  lost: boolean;
  /** Server clock minus local clock, for countdowns. */
  clockOffset: number;
  /** Member id of the room opener as reported by the server (contract #3). */
  host?: string;
  /** Latest "범타듀의 하루" state from any response (null until the first one). */
  life: LifeView | null;
  finance?: FinanceView;
  tableStats?: TableStatsView;
  /** 범마을 증권: the market as last sent (null until the market is listed). */
  stocks?: StocksView;
  /** Connection health (lounge-connection.ts): 'offline' after two failed calls in a row. */
  link: Link;
};

export class CloudRoom {
  private view: CloudRoomView;
  private listeners = new Set<() => void>();
  private connection = crypto.randomUUID();
  private sequence = 0;
  private revision = -1;
  private epoch = 0;
  private generation = 0;
  /** The action line: actions go out one at a time, in order. */
  private queue: Promise<unknown> = Promise.resolve();
  /** The position line (lounge-move-lanes.ts): walking samples, never ahead of an action. */
  private moveQueue: Promise<unknown> = Promise.resolve();
  /** The action request on the wire now; a move waits for it to be answered. */
  private flying: Promise<unknown> | null = null;
  /** The last move was turned away (stale sequence, CAS give-up), not refused. */
  private moveDropped = false;
  /** Samples already sent again once after being turned away. */
  private resent = new WeakSet<object>();
  private timer: ReturnType<typeof setTimeout> | null = null;
  private channel: ReturnType<typeof cloud.channel> | null = null;
  private reading = false;
  private stopped = false;
  private movement: LoungeAction | null = null;
  private moveTimer: ReturnType<typeof setTimeout> | null = null;
  private moveTasks = 0;
  private moveEpoch = 0;
  private moveVersion = 0;
  /** Unconfirmed local sample after transport failure. Never replay the action. */
  private recoverVersion: number | null = null;
  /** Bound to the endpoint so falling back from a Worker re-negotiates support. */
  private arrivalServer: string | null = null;
  private predictedMove: { version: number; area: Area; home?: number; x: number; y: number } | null = null;
  private portalPending = false;
  private look: Look | null = null;
  private detach: (() => void) | null = null;
  activeRoom: string | null = null;
  private account: AccountProfile;
  /** Server M2: the village WebSocket when this page uses the Cloudflare server. */
  private socket: VillageSocket | null = null;
  private token: string | null = null;
  private authSub: { unsubscribe(): void } | null = null;
  /** Retain each friend's latest step until a full view covers it. */
  private positions = new Map<string, Extract<SocketPush, { t: 'pos' }>>();
  private lastPushAt = -Infinity;
  /** A slim acknowledgement advances revision, but contains no friend positions. */
  private playersRevision = -1;
  private slimClock: { clockOffset: number; serverNow: number } | null = null;
  private posTimer: ReturnType<typeof setTimeout> | null = null;
  private lastMoveAt = 0;
  private lastSentMove: { x: number; y: number; epoch: number } | null = null;
  constructor(account: AccountProfile) {
    this.account = account;
    this.view = {
      ...emptyLoungeView(),
      self: account.id,
      pending: 0,
      errorSeq: 0,
      lastRoom: recall(lastRoomKey(account.id)),
      lost: false,
      clockOffset: 0,
      life: null,
      link: LINK_OK,
    };
  }
  subscribe = (fn: () => void) => {
    this.listeners.add(fn);
    return () => {
      this.listeners.delete(fn);
    };
  };
  snapshot = () => this.view;
  private update(p: Partial<CloudRoomView>) {
    const next = { ...this.view, ...p };
    // Fold pending steps into a local move, action or incoming view. Even
    // after a flush, a late full view can predate a friend's last step.
    if (this.posTimer !== null || (p.status === 'connected' && this.positions.size))
      next.players = this.mergePositions(next.players, next.code);
    // Fold a position ack's clock into the next visible change. Keep snapshot()
    // stable until we actually notify React, and prefer a full response's clock.
    if (this.slimClock && p.clockOffset === undefined) {
      next.clockOffset = this.slimClock.clockOffset;
      if (next.life) next.life = { ...next.life, serverNow: this.slimClock.serverNow };
    }
    this.slimClock = null;
    if (p.error) next.errorSeq = this.view.errorSeq + 1;
    this.view = next;
    for (const fn of this.listeners) fn();
  }
  private fail(error: unknown, fallback?: string) {
    this.update({ error: friendlyError(error, fallback) });
  }
  private base(extra: Partial<CloudRoomView> = {}): CloudRoomView {
    return {
      ...emptyLoungeView(),
      self: this.account.id,
      wallet: this.view.wallet,
      pending: 0,
      errorSeq: this.view.errorSeq,
      lastRoom: this.view.lastRoom,
      lost: false,
      clockOffset: this.view.clockOffset,
      life: this.view.life,
      link: this.view.link,
      ...extra,
    };
  }
  /** Starts polling and, when `look` is given, joins the village (or the invite-link room). */
  init(look?: Look, inviteCode?: string | null) {
    this.stopped = false;
    this.listen();
    this.startSocket();
    if (look) {
      this.look = look;
      void this.start('host', inviteCode ?? VILLAGE_CODE, look);
    } else void this.refresh();
  }
  dispose() {
    this.stopped = true;
    this.generation++;
    if (this.timer) clearTimeout(this.timer);
    this.cancelMovement();
    this.detach?.();
    this.detach = null;
    this.dropChannel();
    this.stopSocket();
  }
  /** Opens the village WebSocket unless the client is on the Supabase fallback. */
  private startSocket() {
    const base = cfServer();
    if (!base || this.socket || typeof window === 'undefined') return;
    const socket = new VillageSocket({
      url: base.replace(/^http/, 'ws') + '/functions/v1/hohyeon-api/ws',
      token: () => this.token,
      onPush: (m) => { if (this.socket === socket) this.onPush(m); },
      onLive: (live) => this.onLive(socket, live),
    });
    this.socket = socket;
    const take = (session: { access_token: string; user: { id: string } } | null) => {
      this.token = session && session.user.id === this.account.id ? session.access_token : null;
      if (this.socket !== socket) return;
      socket.refreshToken();
      if (this.token) socket.kick();
    };
    void cloud.auth.getSession().then(({ data }) => {
      take(data.session);
      if (this.socket === socket && !this.stopped) socket.start();
    });
    this.authSub = cloud.auth.onAuthStateChange((_event, session) => take(session)).data.subscription;
  }
  private stopSocket() {
    this.authSub?.unsubscribe();
    this.authSub = null;
    const socket = this.socket;
    this.socket = null;
    socket?.stop();
    realtime.live = false;
    this.clearPositions();
  }
  private clearPositions() {
    if (this.posTimer) clearTimeout(this.posTimer);
    this.posTimer = null;
    this.positions.clear();
    this.lastPushAt = -Infinity;
  }
  private onLive(socket: VillageSocket, live: boolean) {
    if (this.socket !== socket) return;
    realtime.live = live;
    if (this.stopped) return;
    // Open: catch up (this read also tells the server my room and lease, so
    // pushes start). Closed: back to the 8 s poll over HTTP until it returns.
    if (live) void this.refresh();
    else this.schedule();
  }
  private pollMs() {
    return this.socket?.live ? SOCKET_POLL_MS : VISIBLE_POLL_MS;
  }
  private onPush(m: SocketPush) {
    if (this.stopped) return;
    if (m.t === 'pos') {
      if (m.code !== this.view.code || m.id === this.account.id) return;
      if (m.revision < this.playersRevision || m.revision <= (this.positions.get(m.id)?.revision ?? -1)) return;
      this.positions.set(m.id, m);
      const now = Date.now();
      const wait = now - this.lastPushAt > 150 ? POS_FIRST_MS : POS_BATCH_MS;
      this.lastPushAt = now;
      if (!this.posTimer) this.posTimer = setTimeout(() => {
        if (this.stopped) return;
        const players = this.mergePositions(this.view.players, this.view.code);
        if (players !== this.view.players) this.update({ players });
      }, wait);
    } else if (m.t === 'changed') {
      if (m.revision > this.playersRevision) this.hint(m.revision);
    } else if (m.t === 'view' && m.data && typeof m.data === 'object') {
      const r = m.data as unknown as Response;
      // The answer my own read would get (same command shape).
      this.apply(r, this.generation, { op: 'read', code: this.view.code, connection: this.connection });
    }
  }
  /** Friends who walked: only their spot changes (the scenes glide them there). */
  private mergePositions(players: LoungeWorld['players'], code: string) {
    if (this.posTimer !== null) clearTimeout(this.posTimer);
    this.posTimer = null;
    let next = players;
    for (let i = 0; i < players.length; ++i) {
      const p = players[i];
      const m = this.positions.get(p.id);
      if (!m || m.code !== code) continue;
      if (p.x === m.x && p.y === m.y && (p.area ?? 'village') === m.area && p.home === m.home) continue;
      if (next === players) next = players.slice();
      next[i] = { ...p, x: m.x, y: m.y, area: m.area as Area, home: m.home };
    }
    return next;
  }
  private listen() {
    if (this.detach || typeof document === 'undefined') return;
    const wake = () => {
      if (this.stopped) return;
      if (document.visibilityState === 'hidden') {
        this.schedule();
        return;
      }
      this.socket?.kick();
      if (!this.recover()) void this.refresh();
    };
    const online = () => {
      this.socket?.kick();
      void this.refresh();
    };
    // Cloudflare server out (lounge-server-pick.ts): HTTP now goes to Supabase.
    const fallback = () => {
      this.arrivalServer = null;
      this.stopSocket();
      // Fractional revisions order moves inside the Worker. The original
      // function only knows the last committed integer, including on a retry.
      this.revision = Math.floor(this.revision);
      this.playersRevision = Math.floor(this.playersRevision);
      if (!this.stopped) this.schedule();
    };
    const offline = () => {
      if (!this.stopped)
        this.update({
          link: nextLink(this.view.link, { kind: 'browser-offline', now: Date.now() }),
        });
    };
    document.addEventListener('visibilitychange', wake);
    window.addEventListener('focus', wake);
    window.addEventListener('online', online);
    window.addEventListener('offline', offline);
    window.addEventListener(SERVER_FALLBACK_EVENT, fallback);
    this.detach = () => {
      window.removeEventListener(SERVER_FALLBACK_EVENT, fallback);
      document.removeEventListener('visibilitychange', wake);
      window.removeEventListener('focus', wake);
      window.removeEventListener('online', online);
      window.removeEventListener('offline', offline);
    };
  }
  private schedule(ms = this.pollMs()) {
    if (this.timer) clearTimeout(this.timer);
    if (this.stopped) return;
    const hidden =
      typeof document !== 'undefined' && document.visibilityState === 'hidden';
    const delay = hidden ? Math.max(ms, HIDDEN_POLL_MS) : ms;
    this.timer = setTimeout(() => void this.refresh(), Math.max(250, delay));
  }
  private lastHint = 0;
  /** Local time of the last server answer / Realtime-triggered probe. */
  private lastOk = 0;
  private lastProbe = 0;
  private hintTimer: ReturnType<typeof setTimeout> | null = null;
  private hintRevision = -1;
  /** Coalesce hints independently of the safety poll. A harvest or shop
   * reply can cover the whole burst, but must not bury a newer change. */
  private hint(revision: number) {
    if (this.stopped || (typeof document !== 'undefined' && document.visibilityState === 'hidden')) return;
    this.hintRevision = Math.max(this.hintRevision, Number.isFinite(revision) ? revision : Infinity);
    if (this.hintTimer) return;
    const wait = Math.max(this.reading ? 250 : 80, this.lastHint + 500 - Date.now());
    this.hintTimer = setTimeout(() => {
      this.hintTimer = null;
      const wanted = this.hintRevision;
      this.hintRevision = -1;
      if (this.stopped || wanted <= this.playersRevision) return;
      if (this.reading) return this.hint(wanted);
      this.lastHint = Date.now();
      void this.refresh(wanted);
    }, wait);
  }
  private subscribeChannel(code: string) {
    if (this.channel) return;
    const name = 'hh-cloud-' + code;
    const channel = PRIVATE_REALTIME
      ? cloud.channel(name, { config: { private: true } })
      : cloud.channel(name);
    this.channel = channel;
    // The Realtime socket notices a dropped network before the next poll:
    // an error probes the server now (so the header turns to 연결 끊김 within
    // a second or two), and a re-subscribe while offline reconnects at once.
    const status = (s: string) => {
      if (this.stopped || this.channel !== channel) return;
      if (s === 'SUBSCRIBED') {
        if (this.view.link.state !== 'ok') void this.refresh();
      } else if (
        (s === 'CHANNEL_ERROR' || s === 'TIMED_OUT' || s === 'CLOSED') &&
        Date.now() - Math.max(this.lastOk, this.lastProbe) > PROBE_GAP_MS
      ) {
        this.lastProbe = Date.now();
        void this.refresh();
      }
    };
    channel.on('broadcast', { event: 'revision' }, (message) => {
      if (this.channel !== channel) return;
      const revision = Number(
        (message as { payload?: { revision?: unknown } }).payload?.revision,
      );
      // Only a full view covers the change. My slim walking acknowledgement
      // may already be several steps ahead of the latest wallet I received.
      if (Number.isFinite(revision) && revision <= this.playersRevision) return;
      // Supabase fallback clients can also commit while our socket is open.
      if (this.socket?.live && !Number.isSafeInteger(revision)) return;
      this.hint(revision);
    });
    const subscribe = () => {
      if (this.channel === channel) channel.subscribe(status);
    };
    if (PRIVATE_REALTIME)
      void cloud.realtime
        .setAuth()
        .catch(() => {})
        .then(subscribe);
    else subscribe();
  }
  private dropChannel() {
    this.clearPositions();
    if (this.hintTimer) clearTimeout(this.hintTimer);
    this.hintTimer = null;
    this.hintRevision = -1;
    void this.channel?.unsubscribe();
    this.channel = null;
  }
  private apply(r: Response, generation: number, command: CloudCommand, moveVersion?: number) {
    if (this.stopped || generation !== this.generation) return;
    const behindStep = r.revision < this.revision;
    if (behindStep) {
      // A slim acknowledgement can overtake a full view. The integer is the
      // durable commit, the fraction only orders positions and heartbeats.
      const commit = Math.floor(r.revision);
      if (r.code !== this.view.code || commit <= Math.floor(this.playersRevision)) return;
      if (commit !== Math.floor(this.revision) || command.op !== 'read' || !r.ok || !r.packet) {
        this.hint(Math.floor(this.revision));
        return;
      }
    }
    const moveReply = command.op === 'action' && command.action?.kind === 'move';
    if (moveReply || command.arrival) {
      // A rejected interaction can still have accepted its arrival. Always use
      // the server's position for that sample, but don't rewind a later walk.
      if (moveReply && !r.ok) this.cancelMovement();
      else if (this.predictedMove && (moveVersion ?? 0) >= this.predictedMove.version) {
        this.predictedMove = null;
        this.recoverVersion = null;
        if (!r.ok || command.action?.kind === 'portal') this.lastSentMove = null;
      }
    } else if (command.op === 'action' && (command.action?.kind === 'area' || command.action?.kind === 'portal')) {
      this.cancelMovement();
    } else if (command.op === 'open' || command.op === 'join' || command.op === 'leave') {
      this.cancelMovement();
    }
    if (!behindStep) this.revision = r.revision;
    this.epoch = r.epoch;
    this.lastOk = Date.now();
    if (this.view.link !== LINK_OK) this.view = { ...this.view, link: LINK_OK };
    this.activeRoom = r.activeRoom;
    const clockOffset = behindStep
      ? (this.slimClock?.clockOffset ?? this.view.clockOffset)
      : Number.isFinite(r.serverNow) ? r.serverNow - this.lastOk : this.view.clockOffset;
    const serverNow = behindStep ? this.lastOk + clockOffset : r.serverNow;
    setServerClockOffset(clockOffset);
    const life = r.life ?? (r.packet as { life?: LifeView } | null)?.life;
    if (life) {
      this.view = { ...this.view, life: behindStep ? { ...life, serverNow } : life };
      // Residents sleep in their hillside houses once 언덕 주택가 is open.
      setNpcWorld({ hill: !!life.districts?.goals.hillside.open, ranch: !!life.districts?.goals.ranch?.open, foothill: !!life.districts?.goals.foothill?.open });
      this.lifeHash = r.lifeHash ?? '';
    } else if (this.view.life && Number.isFinite(serverNow))
      this.view = { ...this.view, life: { ...this.view.life, serverNow } };
    if (r.finance) this.view = { ...this.view, finance: r.finance };
    if (r.stocks) {
      this.view = { ...this.view, stocks: r.stocks };
      this.stocksHash = r.stocksHash ?? '';
    }
    if (r.tableStats && JSON.stringify(r.tableStats) !== JSON.stringify(this.view.tableStats))
      this.view = { ...this.view, tableStats: r.tableStats };
    if (r.packet && r.code) {
      this.playersRevision = r.revision;
      for (const [id, p] of this.positions)
        if (p.code !== r.code || p.revision <= r.revision) this.positions.delete(id);
      if (command.op === 'read' && r.ok && this.recoverVersion !== null)
        this.reconcilePosition(r.packet, r.code);
      const packet =
        this.view.code === r.code ? keepUnchanged(this.view, r.packet) : r.packet;
      const localNow = Date.now();
      // The slim ack may have cleared the local prediction already. Keep
      // that confirmed point. mergePositions does the same for newer peers.
      const point = this.predictedMove ?? (behindStep
        ? this.view.players.find((p) => p.id === this.account.id)
        : undefined);
      const players = packet.players.map((p) => ({
        ...p,
        ...(p.id === this.account.id && point && r.ok &&
          (p.area ?? 'village') === (point.area ?? 'village') &&
          ((p.area ?? 'village') !== 'home' || (p.home ?? p.actor) === (point.home ?? this.account.actor))
          ? { x: point.x, y: point.y } : {}),
        reaction: receiveReaction(
          p.reaction,
          this.view.code === r.code
            ? this.view.players.find((old) => old.id === p.id)?.reaction
            : undefined,
          serverNow,
          localNow,
        ),
      }));
      if (this.view.lastRoom !== r.code)
        remember(lastRoomKey(this.account.id), r.code);
      this.update({
        ...packet,
        players,
        self: this.account.id,
        code: r.code,
        role: r.host === this.account.id ? 'host' : 'guest',
        host: (packet as { host?: string }).host ?? r.host ?? undefined,
        status: 'connected',
        claiming: null,
        lastRoom: r.code,
        lost: false,
        clockOffset,
        ...(r.ok ? {} : { error: friendlyError(r.error) }),
      });
      this.subscribeChannel(r.code);
    } else {
      this.update({
        wallet: r.wallet,
        clockOffset,
        ...(!r.ok ? { error: friendlyError(r.error) } : {}),
      });
      if (
        this.view.status === 'connected' &&
        (r.status === 409 || r.status === 404)
      ) {
        this.cancelMovement();
        this.dropChannel();
        this.view = this.base({
          status: 'error',
          wallet: r.wallet,
          lost: true,
        });
        // 404: my lease ran out (a long background, a frozen tab). Being away
        // is not leaving: walk straight back in instead of waiting for a click.
        // 409 (another window took over) never comes back by itself.
        this.expired = r.status === 404;
        if (this.expired && this.recover()) this.update({});
        else
          this.update({
            error:
              r.status === 404
                ? '연결이 오래 끊겨 마을에서 나왔어요. 다시 들어가기를 눌러 주세요.'
                : friendlyError(r.error),
          });
      }
    }
    const poll = this.pollMs();
    this.schedule(
      r.nextDue
        ? Math.min(poll, r.nextDue - serverNow + dueJitter())
        : poll,
    );
  }
  /** A move acknowledged over the socket: clocks and revision move on, the view stays. */
  private applySlim(r: Response, generation: number, moveVersion?: number) {
    if (this.stopped || generation !== this.generation || r.revision < this.revision) return;
    if (!r.ok) {
      this.apply(r, generation, { op: 'action', action: { kind: 'move' } as LoungeAction }, moveVersion);
      return;
    }
    if (this.predictedMove && (moveVersion ?? 0) >= this.predictedMove.version) this.predictedMove = null;
    this.revision = r.revision;
    this.epoch = r.epoch;
    this.lastOk = Date.now();
    if (Number.isFinite(r.serverNow)) {
      const clockOffset = r.serverNow - Date.now();
      setServerClockOffset(clockOffset);
      this.slimClock = { clockOffset, serverNow: r.serverNow };
    }
    if (this.view.link !== LINK_OK) this.update({ link: LINK_OK });
  }
  /** World command over the village socket; undefined when it is not open (use HTTP). */
  private async viaSocket(command: CloudCommand, timeoutMs: number): Promise<Response | undefined> {
    const socket = this.socket;
    if (!socket?.live) return undefined;
    let reply;
    try {
      reply = await socket.request(command, timeoutMs);
    } catch (e) {
      if (e instanceof SocketDown) return undefined;
      throw e;
    }
    const outage = ServerFallback.isOutage({ status: reply.status, json: true });
    noteCfOutage(outage);
    if (outage) return undefined;
    // The socket's token is the one the server last accepted, which may be
    // older than mine: let HTTP (my current token) decide a 401, never a logout from here.
    if (reply.status === 401) {
      socket.refreshToken(true);
      return undefined;
    }
    return apiReply<Response>('hohyeon-api', reply.status, (reply.data ?? {}) as { error?: string }, this.token ?? undefined);
  }
  /**
   * `background` polls try once with a short timeout: a failure is reported
   * to the link right away (retried on the fast backoff) instead of three
   * silent 25s attempts that kept the header on "접속 3명" after a drop.
   */
  /** Hash of the life view in `view.life` (sent so an unchanged one is skipped). */
  private lifeHash = '';
  /** Same for `view.stocks`. */
  private stocksHash = '';
  private hashes() {
    return {
      ...(this.view.life && this.lifeHash ? { lifeHash: this.lifeHash } : {}),
      ...(this.view.stocks && this.stocksHash ? { stocksHash: this.stocksHash } : {}),
    };
  }
  private async send(command: CloudCommand, generation: number, background = false, moveVersion?: number) {
    let result: Response | undefined;
    const endpoint = cfServer();
    const epoch = this.moveEpoch;
    const obsolete = () => this.stopped || generation !== this.generation ||
      (command.action?.kind === 'move' && epoch !== this.moveEpoch);
    // Use the state at dispatch, after any preceding action has applied.
    // Reuse this exact body for every socket/HTTP attempt and receipt.
    command = { ...command, ...this.hashes() };
    const attempts = background ? 1 : 2;
    let viaHttp = false;
    for (let attempt = 0; attempt < attempts; attempt++) {
      try {
        // Over the socket when it is open; a drop or timeout falls through to
        // HTTP with the same body (same request id: the receipt answers it).
        result = await this.viaSocket(command, background ? READ_TIMEOUT_MS : ACTION_TIMEOUT_MS);
        viaHttp = !result;
        if (!result) {
          if (obsolete()) throw new Error('이미 지나간 이동 요청입니다.');
          result = await cloudCall<Response>(
            'hohyeon-api',
            { op: 'world', command },
            true,
            this.account.id,
            background ? READ_TIMEOUT_MS : ACTION_TIMEOUT_MS,
          );
        }
        break;
      } catch (e) {
        if (
          obsolete() || !(e instanceof AccountError) ||
          e.status < 500 ||
          attempt === attempts - 1 ||
          (typeof navigator !== 'undefined' && navigator.onLine === false)
        )
          throw e;
      }
    }
    if (!result) throw new Error('서버 응답이 없습니다.');
    // An arrival or area change superseded this old walking sample in transit.
    if (obsolete()) return result;
    if (endpoint !== cfServer() && !Number.isInteger(result.revision)) {
      // A delayed Worker response cannot advance the fallback's revision.
      this.schedule(250);
      return result;
    }
    if (!result.slim && endpoint === cfServer())
      this.arrivalServer = result.arrivalV1 ? endpoint : null;
    if (result.slim) this.applySlim(result, generation, moveVersion);
    else this.apply(result, generation, command, moveVersion);
    // The socket may have opened mid-join. Its earlier wallet read did not
    // attach it to this room, so subscribe now instead of waiting for a poll.
    if (viaHttp && this.socket?.live && result.ok && (command.op === 'open' || command.op === 'join'))
      this.hint(Infinity);
    return result;
  }
  /** "다시 연결" in the header: try right away instead of waiting for the countdown. */
  reconnect() {
    if (this.stopped) return;
    if (this.view.link.state !== 'ok')
      this.update({ link: { ...this.view.link, retryAt: Date.now() } });
    void this.refresh();
  }
  async refresh(hintRevision?: number) {
    if (this.stopped || this.reading) return;
    this.reading = true;
    const g = this.generation;
    try {
      await this.send(
        {
          op: this.view.status === 'connected' ? 'read' : 'wallet',
          ...(cfServer() && this.view.status === 'connected' && Number.isSafeInteger(hintRevision)
            ? { hintRevision } : {}),
          code: this.view.code,
          connection: this.connection,
        },
        g,
        true,
      );
    } catch (e) {
      if (this.stopped || g !== this.generation) return;
      if (isNetworkFailure(e)) {
        // Background polls stay quiet: the header shows 연결 끊김 and the
        // countdown to the next try instead of a toast every few seconds.
        const link = nextLink(this.view.link, { kind: 'fail', now: Date.now() });
        this.update({ link });
        this.schedule(retryDelay(link.failures));
      } else {
        this.fail(e, '연결을 확인해 주세요.');
        this.schedule();
      }
    } finally {
      this.reading = false;
    }
  }
  /**
   * `lane` (lounge-move-lanes.ts): 'action' waits only for earlier actions,
   * 'position' also for the moves queued before it (the server checks where I
   * stand), 'move' for the action on the wire. The sequence is taken when the
   * request leaves, so an action always outnumbers every move in flight.
   */
  private enqueue(
    command: Omit<CloudCommand, 'requestId' | 'sequence' | 'connection'>,
    onSend?: (at: number) => void,
    prepare?: (body: CloudCommand) => number | false | void,
    lane: 'action' | 'position' | 'move' = 'action',
  ) {
    const g = this.generation,
      body: CloudCommand = {
        ...command,
        requestId: crypto.randomUUID(),
        connection: this.connection,
      };
    if (lane !== 'move') this.update({ pending: this.view.pending + 1 });
    const run = async () => {
      if (this.stopped || g !== this.generation) return false;
      if (lane === 'position') await this.moveQueue;
      while (lane === 'move' && this.flying) await this.flying;
      // Nothing is awaited from here to the send: the sequence goes out in the order taken.
      if (this.stopped || g !== this.generation) return false;
      const moveVersion = prepare?.(body);
      if (moveVersion === false) return false;
      const epoch = this.moveEpoch;
      body.sequence = ++this.sequence;
      onSend?.(performance.now());
      const sending = this.send(body, g, false, typeof moveVersion === 'number' ? moveVersion : undefined);
      if (lane !== 'move') {
        const flying = sending.catch(() => {});
        this.flying = flying;
        void flying.then(() => { if (this.flying === flying) this.flying = null; });
      }
      try {
        return (await sending).ok;
      } catch (e) {
        if (g !== this.generation || (lane === 'move' && epoch !== this.moveEpoch)) return false;
        if (lane === 'move' && e instanceof AccountError && e.status === 409) {
          // A newer write (usually my own action) got there first, or the
          // server gave the move up under contention: drop it quietly.
          this.moveDropped = true;
          return false;
        }
        if (isNetworkFailure(e)) {
          if (typeof moveVersion === 'number' && this.predictedMove?.version === moveVersion &&
            epoch === this.moveEpoch) {
            // The write or only its acknowledgement may have been lost. The
            // next successful room read distinguishes the two without replaying
            // a purchase, gift, teleport or other non-repeatable interaction.
            this.recoverVersion = moveVersion;
            this.lastSentMove = null;
          }
          const link = nextLink(this.view.link, { kind: 'fail', now: Date.now() });
          this.update({
            link,
            error:
              link.state === 'offline'
                ? '연결이 끊겨 있어요. 다시 연결되면 해 주세요.'
                : friendlyError(e),
          });
          this.schedule(retryDelay(link.failures));
        } else this.fail(e);
        return false;
      }
    };
    const task = lane === 'move' ? this.moveQueue.then(run) : this.queue.then(run);
    if (lane === 'move') this.moveQueue = task;
    else this.queue = task;
    if (lane !== 'move') void task.finally(() =>
      this.update({ pending: Math.max(0, this.view.pending - 1) }),
    );
    return task;
  }
  private clearInviteHash() {
    try {
      if (/(^#|&)lounge=/.test(location.hash))
        history.replaceState(
          history.state,
          '',
          location.pathname + location.search,
        );
    } catch {}
  }
  /**
   * role 'host' opens (join-or-create) `input` or a fresh random room when empty;
   * role 'guest' joins an existing room from a code or invite link.
   */
  async start(role: 'host' | 'guest', input: string, look: Look) {
    if (this.view.status === 'connecting') return false;
    this.look = look;
    const generation = this.generation;
    let code = '';
    if (input) {
      try {
        code =
          roomCode(input) ||
          roomCode(new URL(input).hash.replace(/^#lounge=/, '')) ||
          '';
      } catch {
        code = roomCode(input) || '';
      }
      if (!code && role === 'guest') {
        this.update({ error: '10자리 초대 코드나 초대 링크를 입력해 주세요.' });
        return false;
      }
    }
    this.update({ status: 'connecting', error: '', lost: false });
    try {
      await this.send({ op: 'wallet' }, this.generation);
      if (generation !== this.generation || this.stopped) return false;
    } catch (e) {
      this.update({ status: 'error' });
      this.fail(e, '연결하지 못했어요.');
      return false;
    }
    const ok = await this.enqueue({
      op: role === 'host' ? 'open' : 'join',
      code,
      look,
      epoch: this.epoch,
    });
    if (ok) this.clearInviteHash();
    else if (this.view.status !== 'connected') this.update({ status: 'error' });
    return ok;
  }
  /** The room dropped me because my lease ran out (not another window taking over). */
  private expired = false;
  private recovering = false;
  /**
   * After an expired lease: rejoin the last room once the tab is visible
   * (a hidden tab would only expire again). True when a rejoin started.
   */
  private recover() {
    const visible = typeof document === 'undefined' || document.visibilityState !== 'hidden';
    if (!shouldRecover({ lost: this.view.lost, expired: this.expired, stopped: this.stopped, recovering: this.recovering, visible, look: !!this.look }))
      return false;
    this.recovering = true;
    this.expired = false;
    void this.rejoin()
      .then((ok) => {
        if (!ok && !this.stopped && this.view.status !== 'connected')
          this.update({ error: '연결이 오래 끊겨 마을에서 나왔어요. 다시 들어가기를 눌러 주세요.' });
      })
      .finally(() => {
        this.recovering = false;
      });
    return true;
  }
  /** Joins (or rejoins) the always-on village room. */
  joinVillage(look?: Look) {
    const l = look ?? this.look;
    if (!l) return Promise.resolve(false);
    return this.start('host', VILLAGE_CODE, l);
  }
  /** Returns to the last room this account used (after a background drop). */
  rejoin(look?: Look) {
    const l = look ?? this.look;
    if (!l) return Promise.resolve(false);
    const code = this.view.lastRoom;
    return code && code !== VILLAGE_CODE
      ? this.start('guest', code, l)
      : this.joinVillage(l);
  }
  /** Leaves the current room and joins another one (advanced code/link option). */
  async switchTo(input: string, look?: Look) {
    const l = look ?? this.look;
    if (!l) return false;
    if (this.view.status === 'connected' && !(await this.leave())) return false;
    return this.start('guest', input, l);
  }
  claim(_actor: number, look: Look) {
    return this.start('guest', this.view.code, look);
  }
  /** Contract #1: tell the server which area I am in (and my village position). */
  area(area: Area, x?: number, y?: number, home?: number) {
    // A move still waiting for its (debounced) send belongs to the place I am
    // leaving: sent after this, it would put me at village coordinates inside.
    this.cancelMovement();
    const action = {
      kind: 'area',
      area,
      // 'home' + owner: whose room I walk into (my own when omitted).
      ...(area === 'home' && Number.isInteger(home) ? { home } : {}),
      ...(Number.isFinite(x) && Number.isFinite(y)
        ? {
            x: Math.max(0, Math.min(100, x!)),
            y: Math.max(0, Math.min(100, y!)),
          }
        : {}),
    } as unknown as LoungeAction;
    return this.action(action);
  }
  /** Contract #5: claim the daily grant (works inside or outside a room). */
  daily() {
    const action = { kind: 'daily' } as unknown as LoungeAction;
    if (this.view.status === 'connected') return this.action(action);
    return this.enqueue({ op: 'action', action });
  }
  /**
   * "범타듀의 하루" actions (plant, water, harvest, pick, sell, buy, guestbook,
   * mail, readMail, status). Work inside or outside a room, like daily().
   * `onSend` gets the performance.now() at which the request actually leaves,
   * after any earlier queued action has been answered.
   */
  life(action: LifeAction, onSend?: (at: number) => void) {
    const a = action as unknown as LoungeAction;
    if (this.view.status === 'connected') return this.action(a, onSend);
    return this.enqueue({ op: 'action', action: a }, onSend);
  }
  /** 시간 체계 P1: 하루 마감 at my bed (op 'endDay'; the server checks the room, the night and the count). */
  endDay() {
    if (this.view.status !== 'connected') return Promise.resolve(false);
    return this.enqueue({ op: 'endDay', code: this.view.code });
  }
  /** Sends an action; resolves when the server answered (true = accepted). */
  action(action: LoungeAction, onSend?: (at: number) => void): Promise<boolean> {
    if (this.view.status !== 'connected') return Promise.resolve(false);
    if (action.kind === 'move') {
      if (this.portalPending) return Promise.resolve(false);
      // Standing still sends nothing (the last sample already told the server).
      const last = this.lastSentMove;
      if (!this.movement && last && last.epoch === this.moveEpoch && last.x === action.x && last.y === action.y) return Promise.resolve(true);
      this.recoverVersion = null;
      this.movement = action;
      const self = this.view.players.find((p) => p.id === this.account.id);
      if (self) this.predictedMove = { version: ++this.moveVersion, area: self.area ?? 'village',
        ...((self.area ?? 'village') === 'home' ? { home: self.home ?? self.actor } : {}),
        ...moveClamp(self.area, action.x, action.y) };
      this.update({
        players: this.view.players.map((p) =>
          p.id === this.account.id ? { ...p, ...moveClamp(p.area, action.x, action.y) } : p,
        ),
      });
      this.scheduleMovement();
      return Promise.resolve(true);
    }
    if (action.kind === 'portal') {
      if (this.portalPending) return Promise.resolve(false);
      this.portalPending = true;
      return this.atPosition(action, onSend).finally(() => { this.portalPending = false; });
    }
    if (action.kind === 'area') this.cancelMovement();
    if (needsPosition(action)) return this.atPosition(action, onSend);
    return this.enqueue({ op: 'action', code: this.view.code, action }, onSend);
  }
  private atPosition(action: LoungeAction, onSend?: (at: number) => void) {
    const command = { op: 'action' as const, code: this.view.code, action };
    if (this.arrivalServer !== cfServer()) {
      // An older server cannot use a bundled location. Flush first as before.
      if (this.movement) void this.queueMovement();
      return this.enqueue(command, onSend, undefined, 'position');
    }
    return this.enqueue(command, onSend, (body) => {
      // Freeze only when dispatched, after earlier actions. A lower-sequence
      // move already in flight may finish in either order without a rewind.
      const point = this.predictedMove;
      if (!point) return;
      const { version, ...arrival } = point;
      body.arrival = arrival;
      this.cancelMovement();
      this.predictedMove = point;
      this.lastSentMove = { x: point.x, y: point.y, epoch: this.moveEpoch };
      return version;
    });
  }
  private reconcilePosition(packet: LoungeWorld, code: string) {
    const point = this.predictedMove;
    const version = this.recoverVersion;
    this.recoverVersion = null;
    if (!point || point.version !== version || this.movement) return;
    const self = packet.players.find((p) => p.id === this.account.id);
    if (!self || code !== this.view.code || (self.area ?? 'village') !== point.area ||
        (point.area === 'home' && (self.home ?? self.actor) !== point.home)) {
      // A portal or an area change took effect before the connection dropped.
      this.cancelMovement();
      return;
    }
    if (self.x === point.x && self.y === point.y) {
      this.predictedMove = null;
      this.lastSentMove = { x: point.x, y: point.y, epoch: this.moveEpoch };
      return;
    }
    this.movement = { kind: 'move', x: point.x, y: point.y };
    void this.queueMovement();
  }
  private cancelMovement() {
    this.movement = null;
    this.predictedMove = null;
    this.recoverVersion = null;
    this.lastSentMove = null;
    this.moveEpoch++;
    if (this.moveTimer) clearTimeout(this.moveTimer);
    this.moveTimer = null;
  }
  private scheduleMovement() {
    if (this.moveTimer || this.moveTasks || !this.movement || this.stopped || this.view.status !== 'connected') return;
    const wait = moveWaitMs(!!this.socket?.live, this.lastMoveAt, Date.now());
    this.moveTimer = setTimeout(() => { this.moveTimer = null; void this.queueMovement(); }, wait);
  }
  private queueMovement() {
    if (this.moveTimer) clearTimeout(this.moveTimer);
    this.moveTimer = null;
    const epoch = this.moveEpoch;
    this.moveTasks++;
    let sent: LoungeAction | null = null;
    const task = this.enqueue({ op: 'action', code: this.view.code }, undefined, (body) => {
      // A slow action on the wire may have held this slot for seconds.
      // Choose the latest sample now, before the first send/hash, then freeze
      // that body for any retry. Area/portal changes invalidate old slots.
      if (epoch !== this.moveEpoch || !this.movement || this.view.status !== 'connected') return false;
      body.action = sent = this.movement;
      this.movement = null;
      this.recoverVersion = null;
      this.lastMoveAt = Date.now();
      const a = sent as unknown as { x: number; y: number };
      this.lastSentMove = { x: a.x, y: a.y, epoch };
      return this.predictedMove?.version ?? 0;
    }, 'move');
    void task.finally(() => {
      // Turned away, not refused: unless I walked on (or changed area), the
      // same sample goes once more so the server learns where I stopped.
      const dropped = this.moveDropped;
      this.moveDropped = false;
      if (dropped && sent && !this.resent.has(sent) && epoch === this.moveEpoch && !this.movement) {
        this.movement = { ...sent };
        this.resent.add(this.movement);
      }
      this.moveTasks--;
      if (!this.moveTasks) this.scheduleMovement();
    });
    return task;
  }
  async leave() {
    this.cancelMovement();
    // Keep a pending join in the same queue, then leave its acknowledged room.
    await this.queue;
    await this.moveQueue;
    if (this.view.code && this.view.status === 'connected') {
      if (!(await this.enqueue({ op: 'leave', code: this.view.code })))
        return false;
    }
    this.generation++;
    this.dropChannel();
    this.view = this.base();
    this.update({});
    this.schedule();
    return true;
  }
}
