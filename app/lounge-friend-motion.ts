// Friends' motion (server M2.1): snapshot interpolation instead of "walk to the
// last point at a fixed speed".
//
// Two parts, both pure (clock injectable, no DOM), so tests drive them:
//
// - FriendMotion (one per page, `friendMotion`): the room notes every position
//   it learns, at once (no batching). A socket push carries the sender's own
//   monotonic time (`at`) and whether that sample is where they stopped
//   (`still`). Sender times are mapped to this page's clock with the lowest
//   seen offset (arrival − at), so network jitter does not move the samples:
//   they keep the spacing they were taken with. Untimed samples (HTTP, old
//   server, reads) use their arrival time.
// - FriendTrack (one per figure, per scene, in that scene's units): plays the
//   samples back `delay` ms behind now, interpolating between the two around
//   that moment. The delay follows the sample interval and the measured
//   lateness. With an empty buffer it extrapolates at most EXTRAPOLATE_MS,
//   then eases to a stop. A jump over `snap` units moves the figure at once.
//   When samples come too far apart (HTTP hints, 8 s reads) it falls back to
//   following the latest point like before.

export type FriendSample = {
  /** Order in the registry (scenes read what is new since the last one they took). */
  seq: number;
  /** When it was taken, on this page's clock (ms, performance.now()). */
  t: number;
  /** How much later than its slot it arrived (ms, ≥ 0; 0 when untimed). */
  late: number;
  /** t came from the sender's clock (socket push) rather than arrival. */
  timed: boolean;
  /** The sender stopped here (no extrapolation past it). */
  still: boolean;
  x: number;
  y: number;
  area: string;
  home?: number;
};

export type MotionMeta = { at?: number; still?: boolean };
type Place = { x: number; y: number; area?: string; home?: number };

const KEEP = 24;
/** Reads are ignored while a timed push for that friend is this fresh (the push is newer or equal). */
const READ_SHADOW_MS = 3000;
/** A friend's clock offset may rise this fraction of the gap per sample (route change, drift). */
const OFFSET_RISE = 0.02;

type Clock = { offset: number; lastAt: number };
type Entry = { samples: FriendSample[]; clock: Clock | null };

const samePlace = (a: { area: string; home?: number }, b: { area: string; home?: number }) =>
  a.area === b.area && (a.area !== 'home' || a.home === b.home);

export class FriendMotion {
  private byId = new Map<string, Entry>();
  private seq = 0;
  /** Arrival times of pushed samples (all friends), for the debug rate. */
  private arrivals: number[] = [];
  private now: () => number;
  constructor(now: () => number = () => (typeof performance !== 'undefined' ? performance.now() : Date.now())) {
    this.now = now;
  }

  /** A position from a push (meta from the sender) or anywhere else (no meta: arrival time). */
  note(id: string, p: Place, meta?: MotionMeta, arrival = this.now()): FriendSample | null {
    if (!Number.isFinite(p.x) || !Number.isFinite(p.y)) return null;
    let e = this.byId.get(id);
    if (!e) this.byId.set(id, (e = { samples: [], clock: null }));
    const area = p.area ?? 'village';
    const last = e.samples.at(-1);
    let t = arrival,
      late = 0,
      timed = false;
    if (meta && Number.isFinite(meta.at)) {
      const at = meta.at as number;
      // A restarted sender (reload) or a long sleep: start the mapping over.
      if (e.clock && (at < e.clock.lastAt - 5000 || arrival - at < e.clock.offset - 60_000)) e.clock = null;
      if (e.clock && at <= e.clock.lastAt) return null; // older or repeated
      const offset = arrival - at;
      if (!e.clock) e.clock = { offset, lastAt: at };
      else {
        const gap = Math.min(1000, at - e.clock.lastAt);
        e.clock.offset = offset < e.clock.offset ? offset : Math.min(offset, e.clock.offset + gap * OFFSET_RISE);
        e.clock.lastAt = at;
      }
      t = at + e.clock.offset;
      late = Math.max(0, arrival - t);
      timed = true;
      this.arrivals.push(arrival);
      if (this.arrivals.length > 400) this.arrivals.splice(0, 200);
    }
    if (last && t <= last.t) t = last.t + 1;
    const s: FriendSample = { seq: ++this.seq, t, late, timed, still: !!meta?.still, x: p.x, y: p.y, area, ...(p.home !== undefined ? { home: p.home } : {}) };
    // Same spot and same stop state: nothing new to play.
    if (last && samePlace(last, s) && last.x === s.x && last.y === s.y && (last.still === s.still || !timed)) return null;
    e.samples.push(s);
    if (e.samples.length > KEEP) e.samples.splice(0, e.samples.length - KEEP);
    return s;
  }

  /**
   * A position from a read or a pushed view. While pushes for this friend are
   * fresh (socket open), those are newer: a read only adds a new place
   * (area change) or a friend we have nothing for.
   */
  noteRead(id: string, p: Place, live: boolean, arrival = this.now()) {
    const last = this.byId.get(id)?.samples.at(-1);
    if (live && last?.timed && arrival - (last.t + last.late) < READ_SHADOW_MS && samePlace(last, { area: p.area ?? 'village', home: p.home })) return null;
    return this.note(id, p, undefined, arrival);
  }

  /** Samples newer than `seq`, oldest first. */
  since(id: string, seq: number): FriendSample[] {
    const s = this.byId.get(id)?.samples;
    if (!s?.length || s[s.length - 1].seq <= seq) return [];
    let i = s.length;
    while (i > 0 && s[i - 1].seq > seq) i--;
    return s.slice(i);
  }

  latest(id: string) {
    return this.byId.get(id)?.samples.at(-1);
  }

  /** Pushed samples per second over the last `windowMs` (all friends). */
  rate(windowMs = 3000, now = this.now()) {
    let n = 0;
    for (let i = this.arrivals.length - 1; i >= 0 && this.arrivals[i] > now - windowMs; i--) n++;
    return (n * 1000) / windowMs;
  }

  clear() {
    this.byId.clear();
    this.arrivals = [];
  }
}

/** The page's registry: the room writes, the scenes read. */
export const friendMotion = new FriendMotion();

/** Interpolation delays the scenes are using now (for the hidden net overlay). */
export const motionDebug = {
  /** Per friend: delay in ms (−1: following), and when a scene last played them. */
  delays: new Map<string, { ms: number; at: number }>(),
};

// ---------- playback ----------

export type TrackPoint = { x: number; z: number };
export type TrackOptions = {
  /** A jump longer than this (scene units) moves the figure at once. */
  snap: number;
  /** Walking speed (scene units / s), for the follow fallback. */
  walkSpeed: number;
};
export type TrackFrame = TrackPoint & {
  /** Velocity of the played segment (scene units / s): drives the stride and facing. */
  vx: number;
  vz: number;
  speed: number;
  /** Moved at once this frame (teleport, first sample). */
  snapped: boolean;
};

type Point = { t: number; x: number; z: number; still: boolean };

/** Extrapolate this long on an empty buffer, then ease to a stop over the same. */
export const EXTRAPOLATE_MS = 200;
const EASE_MS = 200;
/** After extrapolating, glide back to the last real sample if nothing came. */
const SETTLE_AFTER_MS = 600;
const SETTLE_MS = 400;
export const MIN_DELAY_MS = 120;
export const MAX_DELAY_MS = 1100;
/** Samples further apart than this (ms, on average) are followed instead of interpolated. */
export const FOLLOW_INTERVAL_MS = 1000;
const ERR_TAU_MS = 150;
/** Share of the sample interval an untimed track plays behind (see targetDelay). */
export const UNTIMED_SHARE = 0.6;
/** The delay may grow this many ms per ms (playback slows to 0.7×) and shrink this many (1.1×). */
const DELAY_UP = 0.3;
const DELAY_DOWN = 0.1;

export class FriendTrack {
  private pts: Point[] = [];
  private opt: TrackOptions;
  interval = 200;
  private gapDev = 40;
  private lateMean = 50;
  private lateDev = 25;
  private timed = false;
  delay = 300;
  private renderAt = -Infinity;
  private err = { x: 0, z: 0 };
  private shown: TrackPoint | null = null;
  private lastNow = -Infinity;
  private jumped = false;

  constructor(opt: TrackOptions) {
    this.opt = opt;
  }

  /** Whether playback is the follow fallback (samples too far apart). */
  get following() {
    return !this.timed && this.interval > FOLLOW_INTERVAL_MS;
  }

  /** The delay this track aims for now (ms). */
  targetDelay() {
    if (!this.timed) {
      // Untimed (HTTP, ~every 500 ms + RTT): a full interval behind would lag
      // more than the old "walk to the latest point". Play UNTIMED_SHARE of
      // an interval behind and let the short extrapolation cover the rest.
      return Math.max(MIN_DELAY_MS, Math.min(MAX_DELAY_MS, this.interval * UNTIMED_SHARE + this.gapDev + 30));
    }
    return Math.max(MIN_DELAY_MS, Math.min(MAX_DELAY_MS, this.interval + this.lateMean + 2 * this.lateDev + 30));
  }

  push(p: TrackPoint, s: { t: number; late?: number; timed?: boolean; still?: boolean }) {
    const last = this.pts.at(-1);
    const point: Point = { t: s.t, x: p.x, z: p.z, still: !!s.still };
    if (!last || Math.hypot(p.x - last.x, p.z - last.z) > this.opt.snap) {
      this.pts = [point];
      this.err = { x: 0, z: 0 };
      this.shown = null;
      this.jumped = true;
      this.timed = !!s.timed;
      return;
    }
    if (s.t <= last.t) {
      // An older timed sample (reordered): nothing to add. Untimed: same instant.
      if (s.timed) return;
      point.t = last.t + 1;
    }
    const gap = point.t - last.t;
    const timed = !!s.timed;
    if (timed !== this.timed) {
      // Switching clocks (socket ↔ HTTP): restart the statistics gently.
      this.timed = timed;
      this.lateMean = 50;
      this.lateDev = 25;
    }
    // Walking cadence: gaps between moving samples only (not a pause, not a stop).
    if (!last.still && gap < 1500) {
      this.interval += (gap - this.interval) * 0.15;
      this.gapDev += (Math.abs(gap - this.interval) - this.gapDev) * 0.15;
    } else if (!timed && gap >= 1500) {
      // HTTP friend: hints every 2 s or reads every 8 s.
      this.interval += (Math.min(gap, 8000) - this.interval) * 0.3;
    }
    if (timed) {
      const late = Math.max(0, s.late ?? 0);
      this.lateMean += (late - this.lateMean) * 0.1;
      this.lateDev += (Math.abs(late - this.lateMean) - this.lateDev) * 0.1;
    }
    const before = Number.isFinite(this.renderAt) ? this.at(this.renderAt) : null;
    // After standing (or a long silence) the new leg starts one interval before
    // its first sample instead of crawling over the whole pause.
    const pause = Math.max(2.5 * this.interval, 600);
    if (last.still || gap > pause) {
      const start = point.t - Math.min(gap - 1, Math.max(this.interval, 120));
      if (start > last.t) this.pts.push({ t: start, x: last.x, z: last.z, still: false });
    }
    this.pts.push(point);
    if (this.pts.length > 32) this.pts.splice(0, this.pts.length - 32);
    if (before) {
      // New data changed what this moment looks like: blend the difference out.
      const after = this.at(this.renderAt);
      this.err.x += before.x - after.x;
      this.err.z += before.z - after.z;
    }
  }

  /** The newest sample (scene units). */
  tail(): TrackPoint | undefined {
    return this.pts.at(-1);
  }

  /** Position and velocity at time r (no blending). */
  at(r: number): TrackPoint & { vx: number; vz: number } {
    const pts = this.pts;
    const n = pts.length;
    if (!n) return { x: 0, z: 0, vx: 0, vz: 0 };
    if (r <= pts[0].t || n === 1) return { x: pts[0].x, z: pts[0].z, vx: 0, vz: 0 };
    const last = pts[n - 1];
    if (r < last.t) {
      let i = n - 2;
      while (i > 0 && pts[i].t > r) i--;
      const a = pts[i],
        b = pts[i + 1],
        span = b.t - a.t,
        k = (r - a.t) / span;
      return { x: a.x + (b.x - a.x) * k, z: a.z + (b.z - a.z) * k, vx: ((b.x - a.x) / span) * 1000, vz: ((b.z - a.z) / span) * 1000 };
    }
    if (last.still) return { x: last.x, z: last.z, vx: 0, vz: 0 };
    // Buffer ran dry: keep going a little, then ease to a stop.
    const prev = pts[n - 2],
      span = last.t - prev.t,
      vx = (last.x - prev.x) / span,
      vz = (last.z - prev.z) / span,
      tau = r - last.t;
    let d: number, k: number;
    if (tau <= EXTRAPOLATE_MS) {
      d = tau;
      k = 1;
    } else {
      const e = Math.min(tau - EXTRAPOLATE_MS, EASE_MS);
      d = EXTRAPOLATE_MS + e - (e * e) / (2 * EASE_MS);
      k = 1 - e / EASE_MS;
    }
    if (tau > SETTLE_AFTER_MS) {
      // Nothing came: it was a stop after all. Glide back onto the last sample.
      const s = Math.min(1, (tau - SETTLE_AFTER_MS) / SETTLE_MS),
        smooth = s * s * (3 - 2 * s),
        ds = (6 * s * (1 - s)) / SETTLE_MS;
      return { x: last.x + vx * d * (1 - smooth), z: last.z + vz * d * (1 - smooth), vx: -vx * d * ds * 1000, vz: -vz * d * ds * 1000 };
    }
    return { x: last.x + vx * d, z: last.z + vz * d, vx: vx * k * 1000, vz: vz * k * 1000 };
  }

  /** Where to draw the figure at `now` (ms, same clock as the samples). */
  step(now: number): TrackFrame {
    const dt = Number.isFinite(this.lastNow) ? Math.max(0, Math.min(250, now - this.lastNow)) : 16;
    this.lastNow = now;
    const last = this.pts.at(-1);
    if (!last) return { x: 0, z: 0, vx: 0, vz: 0, speed: 0, snapped: false };
    const snapped = this.jumped;
    this.jumped = false;
    if (snapped || !this.shown) {
      this.shown = { x: last.x, z: last.z };
      this.renderAt = now - this.delay;
      if (snapped) return { ...this.shown, vx: 0, vz: 0, speed: 0, snapped: true };
    }
    if (this.following) {
      // Old behaviour for sparse samples: walk to the latest point.
      const gx = last.x - this.shown.x,
        gz = last.z - this.shown.z,
        gd = Math.hypot(gx, gz);
      this.renderAt = now - this.delay;
      if (gd <= 0.02) return { ...this.shown, vx: 0, vz: 0, speed: 0, snapped: false };
      const speed = this.opt.walkSpeed * (gd > 1.2 ? 1.9 : 1.1);
      const stepped = Math.min(gd, (speed * dt) / 1000);
      this.shown = { x: this.shown.x + (gx / gd) * stepped, z: this.shown.z + (gz / gd) * stepped };
      return { ...this.shown, vx: (gx / gd) * speed, vz: (gz / gd) * speed, speed, snapped: false };
    }
    const target = this.targetDelay();
    const change = target - this.delay;
    this.delay += change > 0 ? Math.min(change, DELAY_UP * dt) : Math.max(change, -DELAY_DOWN * dt);
    // Never play backwards.
    this.renderAt = Math.max(this.renderAt, now - this.delay);
    const raw = this.at(this.renderAt);
    const decay = Math.exp(-dt / ERR_TAU_MS);
    this.err.x *= decay;
    this.err.z *= decay;
    if (Math.abs(this.err.x) < 1e-4) this.err.x = 0;
    if (Math.abs(this.err.z) < 1e-4) this.err.z = 0;
    this.shown = { x: raw.x + this.err.x, z: raw.z + this.err.z };
    return { ...this.shown, vx: raw.vx, vz: raw.vz, speed: Math.hypot(raw.vx, raw.vz), snapped: false };
  }
}

/**
 * Feeds a track from the registry (scene units via `convert`), falling back
 * to the scene's own player list when the registry has nothing for this
 * friend. Returns the sequence taken so far.
 */
export function feedTrack(
  track: FriendTrack,
  id: string,
  taken: number,
  place: { area: string; home?: number },
  convert: (p: { x: number; y: number }) => TrackPoint,
  fallback: { x: number; y: number },
  registry: FriendMotion = friendMotion,
  now?: number,
): number {
  let fresh = registry.since(id, taken);
  if (!taken && fresh.length > 1) {
    // A new figure: only the recent past matters (and always the latest spot).
    const from = (now ?? fresh[fresh.length - 1].t) - 2000;
    const recent = fresh.filter((s) => s.t >= from);
    fresh = recent.length ? recent : fresh.slice(-1);
  }
  for (const s of fresh) {
    if (!samePlace(s, place)) continue;
    track.push(convert(s), s);
  }
  if (fresh.length) return fresh[fresh.length - 1].seq;
  if (!registry.latest(id)) {
    // Nothing from the room (tests, offline scenes): play the list itself.
    const p = convert(fallback);
    const tail = track.tail();
    if (!tail || tail.x !== p.x || tail.z !== p.z) track.push(p, { t: now ?? (typeof performance !== 'undefined' ? performance.now() : Date.now()) });
  }
  return taken;
}

/** Walk / run / idle from the played speed, with hysteresis (no flicker at the edges). */
export function motionOf(speed: number, prev: 'idle' | 'walk' | 'run', walkSpeed: number): 'idle' | 'walk' | 'run' {
  if (speed < (prev === 'idle' ? 0.12 : 0.06) * walkSpeed) return 'idle';
  const run = prev === 'run' ? speed > walkSpeed * 1.18 : speed > walkSpeed * 1.32;
  return run ? 'run' : 'walk';
}

/** Per-figure playback state a scene keeps. */
export type FriendPlay = { track: FriendTrack; taken: number };
export const newFriendPlay = (opt: TrackOptions): FriendPlay => ({ track: new FriendTrack(opt), taken: 0 });

/**
 * One frame of a friend in a scene: feeds new samples, steps the track and
 * notes the delay for the debug overlay.
 */
export function playFriend(
  play: FriendPlay,
  id: string,
  place: { area: string; home?: number },
  convert: (p: { x: number; y: number }) => TrackPoint,
  fallback: { x: number; y: number },
  now: number,
): TrackFrame {
  play.taken = feedTrack(play.track, id, play.taken, place, convert, fallback, friendMotion, now);
  const f = play.track.step(now);
  motionDebug.delays.set(id, { ms: play.track.following ? -1 : Math.round(play.track.delay), at: now });
  return f;
}
